import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/terra_palette.dart';
import '../../about/presentation/about_screen.dart';
import '../../auth/domain/app_user.dart';
import '../../dashboard/domain/terra_status.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../history/presentation/history_screen.dart';
import '../../notifications/domain/alarm_sound_gateway.dart';
import '../../notifications/domain/background_monitor_gateway.dart';
import '../../notifications/domain/status_alert_tracker.dart';
import '../../notifications/presentation/status_alarm_dialog.dart';
import '../../notifications/providers/notification_providers.dart';
import '../../notifications/providers/warning_sound_provider.dart';
import 'widgets/terra_bottom_nav.dart';

/// Kerangka navigasi utama setelah pengguna masuk.
///
/// [IndexedStack] menjaga Dashboard dan pemantauan notifikasi tetap hidup saat
/// berpindah tab, sehingga timer kesegaran data, grafik tren, dan peringatan
/// status tetap aktif lintas tab.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.user});

  final AppUser user;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  int _index = 0;
  bool _alarmDialogOpen = false;
  RawDialogRoute<void>? _alarmRoute;
  StreamSubscription<String?>? _notifTapSub;
  StreamSubscription<Map<String, Object?>>? _nativeAlarmSub;
  late final AlarmSoundGateway _soundGateway;

  /// Status terakhir yang suaranya sudah diputar. Mencegah refresh telemetri
  /// pada status yang sama memicu ulang atau menumpuk suara.
  TerraStatus? _lastSoundStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _soundGateway = ref.read(alarmSoundGatewayProvider);
    _notifTapSub = ref
        .read(localNotificationGatewayProvider)
        .onNotificationTap
        .listen((_) {
          if (mounted && _index != 0) {
            setState(() => _index = 0);
          }
        });

    final bgGateway = ref.read(backgroundMonitorGatewayProvider);
    _nativeAlarmSub = bgGateway.onEmergencyAlarm.listen(_handleNativeAlarm);
    unawaited(_initBackgroundMonitor(bgGateway));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final pending = ref.read(activeAlarmAlertProvider);
      if (pending != null && !_alarmDialogOpen) {
        unawaited(_triggerHapticSafely(pending.currentStatus));
        unawaited(_startSoundForStatus(pending.currentStatus));
        _scheduleOpenAlarmDialog();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_stopAlarmSound());
    unawaited(_notifTapSub?.cancel());
    unawaited(_nativeAlarmSub?.cancel());
    super.dispose();
  }

  Future<void> _initBackgroundMonitor(
    BackgroundMonitorGateway bgGateway,
  ) async {
    final pending = await bgGateway.consumePendingEmergencyAlarm();
    if (!mounted) {
      return;
    }
    if (pending != null) {
      _handleNativeAlarm(pending);
    }

    await ref.read(backgroundMonitorStatusProvider.notifier).refresh();
    if (!mounted) {
      return;
    }
    final status = ref.read(backgroundMonitorStatusProvider);
    if (status.isSupported && status.monitorEnabled) {
      await bgGateway.startMonitoring();
      if (mounted) {
        await ref.read(backgroundMonitorStatusProvider.notifier).refresh();
      }
    }
  }

  void _handleNativeAlarm(Map<String, Object?> payload) {
    final alert = StatusAlertNotification.fromNativeEmergencyPayload(payload);
    if (alert == null || !mounted) {
      return;
    }
    if (_index != 0) {
      setState(() => _index = 0);
    }
    ref.read(activeAlarmAlertProvider.notifier).show(alert);
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    ref.watch(statusAlertCoordinatorProvider);

    ref.listen<StatusAlertNotification?>(activeAlarmAlertProvider, (
      previous,
      next,
    ) {
      if (next == null) {
        _lastSoundStatus = null;
        unawaited(_stopAlarmSound());
        _closeActiveAlarmRoute();
        return;
      }

      if (!_alarmDialogOpen || previous?.currentStatus != next.currentStatus) {
        unawaited(_triggerHapticSafely(next.currentStatus));
      }
      unawaited(_startSoundForStatus(next.currentStatus));

      if (!_alarmDialogOpen && mounted) {
        _scheduleOpenAlarmDialog();
      }
    });

    // Toggle "Suara Peringatan" hanya memengaruhi pemutar in-app. Saat
    // dimatikan di tengah loop BAHAYA, suara dihentikan lewat stop() ini.
    ref.listen<bool>(warningSoundEnabledProvider, (previous, next) {
      if (!next) {
        _lastSoundStatus = null;
        unawaited(_stopAlarmSound());
        return;
      }
      final alert = ref.read(activeAlarmAlertProvider);
      if (alert != null) {
        unawaited(_startSoundForStatus(alert.currentStatus));
      }
    });

    return Scaffold(
      backgroundColor: palette.background,
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(user: widget.user),
          HistoryScreen(user: widget.user),
          AboutScreen(user: widget.user),
        ],
      ),
      bottomNavigationBar: TerraBottomNavigationBar(
        index: _index,
        onChanged: (index) {
          if (index != _index) {
            setState(() => _index = index);
          }
        },
      ),
    );
  }

  void _scheduleOpenAlarmDialog() {
    if (_alarmDialogOpen || !mounted) {
      return;
    }
    _alarmDialogOpen = true;

    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || ref.read(activeAlarmAlertProvider) == null) {
          _alarmDialogOpen = false;
          return;
        }
        unawaited(_showAlarmDialog());
      });
    } else {
      unawaited(_showAlarmDialog());
    }
  }

  void _closeActiveAlarmRoute() {
    final route = _alarmRoute;
    if (route == null || !mounted || !route.isActive) {
      return;
    }

    final navigator = Navigator.of(context, rootNavigator: true);
    if (route.isCurrent) {
      navigator.pop();
    } else {
      navigator.removeRoute(route);
    }
  }

  Future<void> _showAlarmDialog() async {
    final route = RawDialogRoute<void>(
      barrierDismissible: false,
      barrierLabel: 'Peringatan status',
      barrierColor: Colors.black.withValues(alpha: 0.72),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (dialogContext, _, _) => StatusAlarmDialog(
        isOnDashboard: _index == 0,
        onOpenDashboard: () {
          if (mounted && _index != 0) {
            setState(() => _index = 0);
          }
        },
      ),
      transitionBuilder: (dialogContext, animation, _, child) {
        final reduceMotion = MediaQuery.disableAnimationsOf(dialogContext);
        return AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (_, builtChild) {
            final isReverse =
                animation.status == AnimationStatus.reverse ||
                animation.status == AnimationStatus.dismissed;
            final curve = isReverse ? Curves.easeInCubic : Curves.easeOutCubic;
            final t = curve.transform(animation.value).clamp(0.0, 1.0);
            final faded = FadeTransition(
              opacity: AlwaysStoppedAnimation<double>(t),
              child: builtChild,
            );
            if (reduceMotion) {
              return faded;
            }
            final minScale = isReverse ? 0.99 : 0.98;
            return Transform.scale(
              scale: minScale + (1.0 - minScale) * t,
              child: faded,
            );
          },
        );
      },
    );
    _alarmRoute = route;
    final bgGateway = ref.read(backgroundMonitorGatewayProvider);

    try {
      await Navigator.of(context, rootNavigator: true).push(route);
    } finally {
      _alarmDialogOpen = false;
      if (identical(_alarmRoute, route)) {
        _alarmRoute = null;
      }
      unawaited(bgGateway.clearLockScreenFlags());
      if (mounted && ref.read(activeAlarmAlertProvider) != null) {
        ref.read(activeAlarmAlertProvider.notifier).dismiss();
      }
    }
  }

  Future<void> _triggerHapticSafely(TerraStatus status) async {
    try {
      await ref.read(alarmHapticProvider)(status);
    } on Object catch (error) {
      debugPrint('TERRA: error memicu getaran alarm: $error');
    }
  }

  /// Memutar suara in-app sesuai status, dengan anti-duplikasi per status.
  Future<void> _startSoundForStatus(TerraStatus status) async {
    if (!ref.read(warningSoundEnabledProvider)) {
      return;
    }
    if (_lastSoundStatus == status) {
      return;
    }
    _lastSoundStatus = status;
    try {
      if (status == TerraStatus.bahaya) {
        await _soundGateway.startBahayaLoop();
      } else if (status == TerraStatus.waspada) {
        await _soundGateway.playWaspada();
      } else {
        await _soundGateway.stop();
      }
    } on Object catch (error) {
      debugPrint('TERRA: error memutar suara peringatan: $error');
    }
  }

  Future<void> _stopAlarmSound() async {
    try {
      await _soundGateway.stop();
    } on Object catch (error) {
      debugPrint('TERRA: error menghentikan suara peringatan: $error');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      unawaited(_handleAppResumed());
    } else {
      unawaited(_handleAppBackgrounded());
    }
  }

  Future<void> _handleAppResumed() async {
    final alert = ref.read(activeAlarmAlertProvider);
    if (alert == null) {
      return;
    }
    // Tahap 6: batalkan notifikasi tray lebih dulu (cancel) sebelum pemutar
    // in-app mulai, agar tidak ada dua suara berbunyi bersamaan.
    await _startSoundForStatus(alert.currentStatus);
  }

  Future<void> _handleAppBackgrounded() async {
    // Hentikan pemutar in-app agar tidak tumpang tindih dengan suara layanan
    // latar (Tahap 6). Reset status agar suara diputar lagi saat foreground.
    _lastSoundStatus = null;
    await _stopAlarmSound();
  }
}
