import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../dashboard/domain/dashboard_view_state.dart';
import '../../dashboard/domain/terra_status.dart';
import '../../dashboard/providers/dashboard_providers.dart';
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
    state = alert;
  }

  void dismiss() {
    state = null;
  }
}

/// Gateway notifikasi lokal aktif. Di-override pada `main.dart` atau test.
final localNotificationGatewayProvider = Provider<LocalNotificationGateway>(
  (ref) => const NoopLocalNotificationGateway(),
);

/// Mengamati perubahan status Dashboard dan memicu notifikasi lokal serta
/// pop-up alarm ketika status berubah menjadi WASPADA atau BAHAYA.
final statusAlertCoordinatorProvider =
    Provider.autoDispose<StatusAlertTracker>((ref) {
      final gateway = ref.watch(localNotificationGatewayProvider);
      final activeAlarm = ref.watch(activeAlarmAlertProvider.notifier);
      final tracker = StatusAlertTracker();

      unawaited(_requestPermissionSafely(gateway));

      // Jadikan pembacaan awal sebagai baseline agar pembukaan awal app tidak
      // pernah langsung memicu notifikasi atau pop-up alarm.
      tracker.evaluate(ref.read(dashboardViewModelProvider));

      ref.listen<DashboardViewState>(dashboardViewModelProvider, (_, next) {
        final alert = tracker.evaluate(next);
        if (alert != null) {
          activeAlarm.show(alert);
          unawaited(_showAlertSafely(gateway, alert));
        }
      });

      ref.onDispose(tracker.reset);
      return tracker;
    });

Future<void> _defaultAlarmHaptic(TerraStatus status) async {
  try {
    if (status == TerraStatus.bahaya) {
      await HapticFeedback.heavyImpact();
    } else if (status == TerraStatus.waspada) {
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
