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
import '../../notifications/domain/local_notification_gateway.dart';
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
  late final LocalNotificationGateway _notificationGateway;

  /// Status terakhir yang suaranya sudah diputar. Mencegah refresh telemetri
  /// pada status yang sama memicu ulang atau menumpuk suara.
  TerraStatus? _lastSoundStatus;

  /// Apakah aplikasi sedang di depan. Dipakai agar suara in-app hanya diputar
  /// saat foreground; saat latar, notifikasi layanan yang mengambil alih.
  bool _appResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _appResumed =
        lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _soundGateway = ref.read(alarmSoundGatewayProvider);
    _notificationGateway = ref.read(localNotificationGatewayProvider);
    _notifTapSub = _notificationGateway.onNotificationTap.listen((_) {
      if (mounted && _index != 0) {
        setState(() => _index = 0);
      }
      final alert = ref.read(activeAlarmAlertProvider);
      if (alert != null) {
        unawaited(_cancelStatusAlerts());
        if (!_alarmDialogOpen) {
          _scheduleOpenAlarmDialog();
        }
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
        if (_appResumed) {
          unawaited(_takeOverForegroundAlert(pending.currentStatus));
        }
        _scheduleOpenAlarmDialog();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notificationGateway.setInAppAlarmVisible(false);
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
      unawaited(_handleActiveAlertChange(previous, next));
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
      if (alert != null && _appResumed) {
        unawaited(_takeOverForegroundAlert(alert.currentStatus));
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
    // Tandai pop-up segera (sebelum frame berikutnya) agar notifikasi tray
    // yang dipicu bersamaan tidak sempat berbunyi ganda saat app di depan.
    _notificationGateway.setInAppAlarmVisible(true);

    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || ref.read(activeAlarmAlertProvider) == null) {
          _alarmDialogOpen = false;
          _notificationGateway.setInAppAlarmVisible(false);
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
    _notificationGateway.setInAppAlarmVisible(true);

    try {
      await Navigator.of(context, rootNavigator: true).push(route);
    } finally {
      _alarmDialogOpen = false;
      _notificationGateway.setInAppAlarmVisible(false);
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

  Future<void> _handleActiveAlertChange(
    StatusAlertNotification? previous,
    StatusAlertNotification? next,
  ) async {
    if (next == null) {
      // Ditanggapi pengguna atau status kembali AMAN: hentikan suara dan
      // bersihkan notifikasi tray yang mungkin masih tampil.
      _lastSoundStatus = null;
      await _stopAlarmSound();
      await _cancelStatusAlerts();
      _closeActiveAlarmRoute();
      return;
    }

    if (!_alarmDialogOpen || previous?.currentStatus != next.currentStatus) {
      unawaited(_triggerHapticSafely(next.currentStatus));
    }

    // Jadwalkan pop-up lebih dulu agar flag visibilitas langsung aktif dan
    // notifikasi tray dari coordinator dapat ditekan saat app di depan.
    if (!_alarmDialogOpen && mounted) {
      _scheduleOpenAlarmDialog();
    }

    if (_appResumed) {
      // Ambil alih dari notifikasi tray: cancel dulu, baru putar suara in-app
      // agar tidak ada dua sumber suara berbunyi bersamaan.
      await _takeOverForegroundAlert(next.currentStatus);
    }
  }

  Future<void> _takeOverForegroundAlert(TerraStatus status) async {
    await _cancelStatusAlerts();
    await _startSoundForStatus(status);
  }

  Future<void> _cancelStatusAlerts() async {
    try {
      await _notificationGateway.cancelStatusAlerts();
    } on Object catch (error) {
      debugPrint('TERRA: gagal membatalkan notifikasi status: $error');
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
      if (!_appResumed) {
        _appResumed = true;
        unawaited(_handleAppResumed());
      }
      return;
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      if (_appResumed) {
        _appResumed = false;
        unawaited(_handleAppBackgrounded());
      }
    }
  }

  Future<void> _handleAppResumed() async {
    // Aplikasi kembali ke depan: cancel notifikasi tray lebih dulu, lalu ambil
    // alih suara in-app bila masih ada peringatan aktif.
    await _cancelStatusAlerts();
    final alert = ref.read(activeAlarmAlertProvider);
    if (alert == null || !mounted) {
      return;
    }
    await _startSoundForStatus(alert.currentStatus);
  }

  Future<void> _handleAppBackgrounded() async {
    // Hentikan pemutar in-app lebih dulu, baru minta layanan latar memposting
    // notifikasi status saat ini. Urutan ini mencegah suara ganda.
    _lastSoundStatus = null;
    await _stopAlarmSound();

    if (!mounted || ref.read(activeAlarmAlertProvider) == null) {
      return;
    }
    try {
      await ref.read(backgroundMonitorGatewayProvider).repostCurrentAlert();
    } on Object catch (error) {
      debugPrint('TERRA: gagal memposting ulang alarm latar: $error');
    }
  }
}
