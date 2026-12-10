import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../dashboard/domain/dashboard_view_state.dart';
import '../../dashboard/domain/terra_status.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../data/audio_player_alarm_sound_gateway.dart';
import '../domain/alarm_sound_gateway.dart';
import '../domain/background_monitor_gateway.dart';
import '../domain/local_notification_gateway.dart';
import '../domain/status_alert_tracker.dart';

/// Fungsi pemicu getaran saat pop-up peringatan darurat muncul.
typedef AlarmHapticTrigger = Future<void> Function(TerraStatus status);

/// Pemicu getaran default. Dapat di-override saat pengujian.
final alarmHapticProvider = Provider<AlarmHapticTrigger>(
  (ref) => _defaultAlarmHaptic,
);

/// Menyimpan peringatan status aktif untuk pop-up alarm di dalam aplikasi.
final activeAlarmAlertProvider =
    NotifierProvider.autoDispose<
      ActiveAlarmAlertNotifier,
      StatusAlertNotification?
    >(ActiveAlarmAlertNotifier.new);

class ActiveAlarmAlertNotifier extends Notifier<StatusAlertNotification?> {
  @override
  StatusAlertNotification? build() => null;

  void show(StatusAlertNotification alert) {
    final current = state;
    if (current != null &&
        current.currentStatus == alert.currentStatus &&
        alert.previousStatus == null &&
        current.previousStatus != null) {
      state = StatusAlertNotification(
        id: alert.id,
        previousStatus: current.previousStatus,
        currentStatus: alert.currentStatus,
        title: alert.title,
        body: alert.body,
        payload: alert.payload,
        effectiveTiltText: alert.effectiveTiltText,
        moistureText: alert.moistureText,
        vibrationText: alert.vibrationText,
        ledLabel: alert.ledLabel,
        ledState: alert.ledState,
        buzzerLabel: alert.buzzerLabel,
        buzzerActive: alert.buzzerActive,
        triggeredAt: alert.triggeredAt ?? current.triggeredAt,
      );
      return;
    }
    state = alert;
  }

  /// Menyegarkan angka sensor dan status aktuator di dialog yang terbuka.
  void refreshTelemetry(DashboardViewState viewState) {
    final current = state;
    if (current == null ||
        !viewState.condition.isLive ||
        viewState.condition.status != current.currentStatus) {
      return;
    }
    state = current.copyWithTelemetry(viewState);
  }

  void dismiss() {
    state = null;
  }
}

/// Gateway notifikasi lokal aktif. Di-override pada `main.dart` atau test.
final localNotificationGatewayProvider = Provider<LocalNotificationGateway>(
  (ref) => const NoopLocalNotificationGateway(),
);

/// Gateway suara peringatan in-app (WASPADA/BAHAYA).
///
/// Default memakai implementasi `audioplayers`. Pada unit/widget test maupun
/// pratinjau UI, provider ini sebaiknya di-override dengan
/// [NoopAlarmSoundGateway] agar tidak menyentuh plugin native.
final alarmSoundGatewayProvider = Provider<AlarmSoundGateway>((ref) {
  final gateway = AudioPlayerAlarmSoundGateway();
  ref.onDispose(() {
    // Dispose asinkron; provider tidak menunggu agar pembuangan tetap ringan.
    unawaited(gateway.dispose());
  });
  return gateway;
});

/// Gateway pemantauan latar native Android. Di-override pada `main.dart`.
final backgroundMonitorGatewayProvider = Provider<BackgroundMonitorGateway>(
  (ref) => const NoopBackgroundMonitorGateway(),
);

/// Kunci penyimpanan status apakah panduan izin latar sudah pernah tampil.
const String backgroundSetupPromptPreferenceKey = 'terra.bg_setup_prompted';

/// Kontrak penyimpanan tanda bahwa panduan izin latar sudah pernah ditampilkan.
abstract interface class BackgroundSetupPromptStorage {
  bool readHasPrompted();
  Future<void> markPrompted();
}

/// Implementasi memori untuk pengujian unit/widget dan fallback startup.
class InMemoryBackgroundSetupPromptStorage
    implements BackgroundSetupPromptStorage {
  InMemoryBackgroundSetupPromptStorage([this._prompted = false]);

  bool _prompted;

  @override
  bool readHasPrompted() => _prompted;

  @override
  Future<void> markPrompted() async {
    _prompted = true;
  }
}

/// Implementasi persisten [BackgroundSetupPromptStorage] via [SharedPreferences].
class SharedPreferencesBackgroundSetupPromptStorage
    implements BackgroundSetupPromptStorage {
  SharedPreferencesBackgroundSetupPromptStorage(this._preferences);

  final SharedPreferences _preferences;

  @override
  bool readHasPrompted() =>
      _preferences.getBool(backgroundSetupPromptPreferenceKey) ?? false;

  @override
  Future<void> markPrompted() =>
      _preferences.setBool(backgroundSetupPromptPreferenceKey, true);
}

/// Provider penyimpan tanda panduan izin latar. `main()` menggantinya dengan
/// [SharedPreferencesBackgroundSetupPromptStorage].
final backgroundSetupPromptStorageProvider =
    Provider<BackgroundSetupPromptStorage>(
      (ref) => InMemoryBackgroundSetupPromptStorage(),
    );

/// Status layanan latar & izin Android untuk ditampilkan di halaman Tentang.
final backgroundMonitorStatusProvider =
    NotifierProvider<
      BackgroundMonitorStatusController,
      BackgroundMonitorStatus
    >(BackgroundMonitorStatusController.new);

class BackgroundMonitorStatusController
    extends Notifier<BackgroundMonitorStatus> {
  bool _disposed = false;
  bool _isToggling = false;
  bool? _queuedEnabled;
  int _seq = 0;

  @override
  BackgroundMonitorStatus build() {
    _disposed = false;
    _isToggling = false;
    _queuedEnabled = null;
    _seq = 0;
    ref.onDispose(() => _disposed = true);
    return ref.read(backgroundMonitorGatewayProvider).initialStatus;
  }

  Future<void> refresh() async {
    if (_isToggling || _queuedEnabled != null) {
      return;
    }
    final seqAtStart = _seq;
    final gateway = ref.read(backgroundMonitorGatewayProvider);
    final next = await gateway.getStatus();
    if (_disposed ||
        _isToggling ||
        _queuedEnabled != null ||
        seqAtStart != _seq) {
      return;
    }
    state = next;
  }

  /// Menyerikan toggle cepat secara berurutan agar hasil polling lama tidak
  /// menimpa pilihan terbaru pengguna (anti snap-back).
  Future<void> setEnabled(bool enabled) async {
    _seq++;
    _queuedEnabled = enabled;
    state = state.copyWith(monitorEnabled: enabled);
    if (_isToggling) {
      return;
    }
    _isToggling = true;
    try {
      final gateway = ref.read(backgroundMonitorGatewayProvider);
      while (_queuedEnabled != null && !_disposed) {
        final target = _queuedEnabled!;
        _queuedEnabled = null;
        if (target) {
          await gateway.startMonitoring(enable: true);
        } else {
          await gateway.stopMonitoring(persistDisable: true);
        }
        if (_disposed) {
          break;
        }
        final actual = await gateway.getStatus();
        if (!_disposed && _queuedEnabled == null) {
          state = actual;
        }
      }
    } finally {
      _isToggling = false;
    }
  }

  /// Fallback konfirmasi izin MIUI bila ROM tidak mengekspos status AppOps.
  Future<void> setMiuiPermissionConfirmed({
    required String key,
    required bool confirmed,
  }) async {
    final gateway = ref.read(backgroundMonitorGatewayProvider);
    await gateway.setMiuiPermissionConfirmed(key: key, confirmed: confirmed);
    if (_disposed) {
      return;
    }
    if (key == 'autostart') {
      state = state.copyWith(miuiAutostartGranted: confirmed);
    } else if (key == 'popup') {
      state = state.copyWith(miuiPopupPermissionGranted: confirmed);
    }
    await refresh();
  }
}

/// Mengamati perubahan status Dashboard dan memicu notifikasi lokal serta
/// pop-up alarm ketika status berubah menjadi WASPADA atau BAHAYA.
final statusAlertCoordinatorProvider =
    Provider.autoDispose<StatusAlertTracker>((ref) {
      final gateway = ref.watch(localNotificationGatewayProvider);
      final activeAlarm = ref.watch(activeAlarmAlertProvider.notifier);
      final tracker = StatusAlertTracker();
      var disposed = false;

      unawaited(_requestPermissionSafely(gateway));

      // Evaluasi kondisi awal: notifikasi tray tidak pernah dikirim saat app
      // baru dibuka, tetapi pop-up alarm tetap muncul bila status aktif sudah
      // WASPADA atau BAHAYA.
      final initial = tracker.evaluateDetailed(
        ref.read(dashboardViewModelProvider),
      );
      if (initial.popupAlert != null) {
        Future<void>.microtask(() {
          if (!disposed) {
            activeAlarm.show(initial.popupAlert!);
          }
        });
      }

      ref.listen<DashboardViewState>(dashboardViewModelProvider, (_, next) {
        final evaluation = tracker.evaluateDetailed(next);
        if (next.condition.isLive && next.condition.status == TerraStatus.aman) {
          activeAlarm.dismiss();
        } else if (evaluation.popupAlert != null) {
          activeAlarm.show(evaluation.popupAlert!);
        } else if (next.condition.isLive &&
            ref.read(activeAlarmAlertProvider)?.currentStatus ==
                next.condition.status) {
          activeAlarm.refreshTelemetry(next);
        }

        final notification = evaluation.systemNotification;
        if (notification != null) {
          unawaited(_showAlertSafely(gateway, notification));
        }
      });

      ref.onDispose(() {
        disposed = true;
        tracker.reset();
      });
      return tracker;
    });

Future<void> _defaultAlarmHaptic(TerraStatus status) async {
  try {
    if (status == TerraStatus.bahaya) {
      await HapticFeedback.vibrate();
      await Future<void>.delayed(const Duration(milliseconds: 140));
      await HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 140));
      await HapticFeedback.vibrate();
    } else if (status == TerraStatus.waspada) {
      await HapticFeedback.mediumImpact();
      await Future<void>.delayed(const Duration(milliseconds: 120));
      await HapticFeedback.mediumImpact();
    }
  } on Object catch (error) {
    debugPrint('TERRA: error memicu getaran alarm: $error');
  }
}

Future<void> _requestPermissionSafely(LocalNotificationGateway gateway) async {
  try {
    await gateway.requestPermission();
  } on Object catch (error) {
    debugPrint('TERRA: error meminta izin notifikasi: $error');
  }
}

Future<void> _showAlertSafely(
  LocalNotificationGateway gateway,
  StatusAlertNotification alert,
) async {
  try {
    await gateway.showStatusAlert(alert);
  } on Object catch (error) {
    debugPrint('TERRA: error mengirim notifikasi status: $error');
  }
}
