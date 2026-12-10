import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/terra_motion.dart';
import '../../../core/theme/terra_palette.dart';
import '../../about/presentation/about_screen.dart';
import '../../ai_agent/domain/geo_actions.dart';
import '../../ai_agent/presentation/ai_agent_screen.dart';
import '../../ai_agent/presentation/widgets/geo_annotation_overlay.dart';
import '../../ai_agent/presentation/widgets/geo_living_mascot.dart';
import '../../ai_agent/presentation/widgets/geo_mascot_avatar.dart';
import '../../ai_agent/providers/geo_companion_providers.dart';
import '../../auth/domain/app_user.dart';
import '../../dashboard/domain/dashboard_condition.dart';
import '../../dashboard/domain/terra_status.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../history/presentation/history_screen.dart';
import '../../notifications/domain/alarm_sound_gateway.dart';
import '../../notifications/domain/background_monitor_gateway.dart';
import '../../notifications/domain/local_notification_gateway.dart';
import '../../notifications/domain/status_alert_tracker.dart';
import '../../notifications/presentation/background_readiness_widgets.dart';
import '../../notifications/presentation/status_alarm_dialog.dart';
import '../../notifications/providers/notification_providers.dart';
import '../../notifications/providers/warning_sound_provider.dart';
import '../../updater/presentation/app_update_dialog.dart';
import '../../updater/providers/app_update_providers.dart';
import 'widgets/terra_bottom_nav.dart';

/// Kerangka navigasi utama setelah pengguna masuk.
///
/// [TerraTabViewport] menjaga Dashboard dan pemantauan notifikasi tetap hidup
/// saat berpindah tab sambil memberi transisi halus antar halaman.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.user});

  final AppUser user;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  int _index = 0;
  final Set<int> _visitedTabs = <int>{0};
  final GlobalKey _dockLayerKey = GlobalKey();
  bool _alarmDialogOpen = false;
  bool _updateDialogOpen = false;
  bool _setupSheetOpen = false;
  RawDialogRoute<void>? _alarmRoute;
  RawDialogRoute<void>? _updateRoute;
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
    _appResumed = lifecycle == null || lifecycle == AppLifecycleState.resumed;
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
      unawaited(
        ref
            .read(appUpdateControllerProvider.notifier)
            .checkForUpdate(silent: true),
      );
      if (!Platform.environment.containsKey('FLUTTER_TEST')) {
        unawaited(_precacheGeoAssets());
      }
    });
  }

  Future<void> _precacheGeoAssets() async {
    if (!mounted) {
      return;
    }
    const conditions = [
      DashboardCondition.menungguData,
      DashboardCondition.aman,
      DashboardCondition.waspada,
      DashboardCondition.bahaya,
    ];
    for (final c in conditions) {
      if (!mounted) {
        return;
      }
      final path = GeoMascotAvatar.animatedAssetFor(c);
      try {
        await precacheImage(AssetImage(path), context);
      } on Object {
        // Fallback aman bila aset belum tersedia saat pratinjau.
      }
    }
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
    if (status.isSupported && status.monitorEnabled && !status.isRunning) {
      await bgGateway.startMonitoring();
      if (mounted) {
        await ref.read(backgroundMonitorStatusProvider.notifier).refresh();
      }
    }
    if (!mounted) {
      return;
    }

    final latestStatus = ref.read(backgroundMonitorStatusProvider);
    final needsSetup =
        latestStatus.isSupported &&
        latestStatus.monitorEnabled &&
        (!latestStatus.overlayEnabled ||
            !latestStatus.ignoringBatteryOptimizations ||
            latestStatus.needsFullScreenIntentPermission ||
            !latestStatus.hasAllMiuiPermissions);
    final promptStorage = ref.read(backgroundSetupPromptStorageProvider);
    if (needsSetup &&
        !promptStorage.readHasPrompted() &&
        !_alarmDialogOpen &&
        !_updateDialogOpen &&
        ref.read(activeAlarmAlertProvider) == null) {
      await promptStorage.markPrompted();
      if (mounted) {
        _scheduleOpenSetupSheet();
      }
    }
  }

  void _scheduleOpenSetupSheet() {
    if (_setupSheetOpen || _alarmDialogOpen || _updateDialogOpen || !mounted) {
      return;
    }
    _setupSheetOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted ||
          _alarmDialogOpen ||
          _updateDialogOpen ||
          ref.read(activeAlarmAlertProvider) != null) {
        _setupSheetOpen = false;
        return;
      }
      try {
        await showBackgroundPermissionSetupSheet(context);
      } finally {
        _setupSheetOpen = false;
      }
    });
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

  void _selectTab(int index) {
    if (mounted && index != _index) {
      setState(() {
        _index = index;
        _visitedTabs.add(index);
      });
    }
  }

  void _openGeoChat() {
    if (!mounted || ref.read(activeAlarmAlertProvider) != null) {
      return;
    }
    Offset? originCenter;
    final box = _dockLayerKey.currentContext?.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      final center = geoDockCenter(
        box.size,
        ref.read(geoCompanionControllerProvider).placement,
        topInset: MediaQuery.paddingOf(context).top,
      );
      originCenter = box.localToGlobal(center);
    }
    unawaited(
      showGeoChatSheet(
        context,
        user: widget.user,
        originCenter: originCenter,
        onActionSelected: _onGeoAction,
      ),
    );
  }

  void _onGeoAction(GeoAction action) {
    final steps = action.customSteps.isNotEmpty
        ? action.customSteps
        : (action.isTour ? terraQuickTourSteps : <GeoAction>[action]);
    ref.read(geoCompanionControllerProvider.notifier).startGuide(steps);
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    ref.watch(statusAlertCoordinatorProvider);
    final updateState = ref.watch(appUpdateControllerProvider);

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

    ref.listen<AppUpdateState>(appUpdateControllerProvider, (previous, next) {
      final hasAlarm = ref.read(activeAlarmAlertProvider) != null;
      if (!next.shouldPresentPrompt || hasAlarm || _alarmDialogOpen) {
        if (!next.shouldPresentPrompt) {
          _closeActiveUpdateRoute();
        }
        return;
      }

      if (!_updateDialogOpen && mounted) {
        _scheduleOpenUpdateDialog();
      }
    });

    ref.listen<GeoGuideSession?>(
      geoCompanionControllerProvider.select((s) => s.guide),
      (previous, next) {
        if (next != null) {
          _selectTab(next.current.target.tabIndex);
          final subTab = next.current.target.subTabIndex;
          if (subTab != null) {
            ref.read(aboutTabProvider.notifier).select(subTab);
          }
        }
      },
    );

    final geoGuideActive = ref.watch(
      geoCompanionControllerProvider.select((s) => s.guide != null),
    );
    final geoMenuOpen = ref.watch(
      geoCompanionControllerProvider.select((s) => s.isMenuOpen),
    );
    final geoChatOpen = ref.watch(
      geoCompanionControllerProvider.select((s) => s.isChatOpen),
    );
    final alarmActive = ref.watch(activeAlarmAlertProvider) != null;
    final topInset = MediaQuery.paddingOf(context).top;

    final isDark = palette.brightness == Brightness.dark;
    final overlayStyle =
        (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: palette.dashboard.navSurface,
              systemNavigationBarDividerColor: palette.dashboard.navBorder,
              systemNavigationBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
            );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: PopScope(
        canPop: _index == 0 && !geoGuideActive && !geoMenuOpen,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) {
            return;
          }
          final geo = ref.read(geoCompanionControllerProvider.notifier);
          if (geoGuideActive) {
            geo.dismissGuide();
          } else if (geoMenuOpen) {
            geo.setMenuOpen(false);
          } else if (_index != 0) {
            _selectTab(0);
          }
        },
        child: Scaffold(
          backgroundColor: palette.background,
          body: Stack(
            fit: StackFit.expand,
            children: [
              TerraTabViewport(
                index: _index,
                children: [
                  DashboardScreen(
                    user: widget.user,
                    onOpenAbout: () => _selectTab(2),
                  ),
                  _visitedTabs.contains(1)
                      ? HistoryScreen(
                          user: widget.user,
                          onOpenAbout: () => _selectTab(2),
                        )
                      : const SizedBox.shrink(),
                  _visitedTabs.contains(2)
                      ? AboutScreen(user: widget.user)
                      : const SizedBox.shrink(),
                ],
              ),
              Positioned.fill(
                key: _dockLayerKey,
                child: GeoFloatingDock(
                  hidden: alarmActive ||
                      geoGuideActive ||
                      geoChatOpen ||
                      updateState.shouldPresentPrompt,
                  topInset: topInset,
                  onOpenChat: _openGeoChat,
                ),
              ),
              Positioned.fill(
                child: GeoAnnotationOverlay(
                  topInset: topInset,
                  onAskGeo: _openGeoChat,
                ),
              ),
            ],
          ),
          bottomNavigationBar: TerraBottomNavigationBar(
            index: _index,
            showAboutBadge: updateState.hasAvailableUpdate,
            onChanged: _selectTab,
          ),
        ),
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

  void _scheduleOpenUpdateDialog() {
    if (_updateDialogOpen || _alarmDialogOpen || !mounted) {
      return;
    }
    _updateDialogOpen = true;

    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            _alarmDialogOpen ||
            ref.read(activeAlarmAlertProvider) != null ||
            !ref.read(appUpdateControllerProvider).shouldPresentPrompt) {
          _updateDialogOpen = false;
          return;
        }
        unawaited(_showUpdateDialog());
      });
    } else {
      unawaited(_showUpdateDialog());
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

  void _closeActiveUpdateRoute() {
    final route = _updateRoute;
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
    final route = TerraMotion.buildModalRoute<void>(
      context,
      barrierDismissible: false,
      barrierLabel: 'Peringatan status',
      barrierAlpha: 0.72,
      builder: (_) => StatusAlarmDialog(
        isOnDashboard: _index == 0,
        onOpenDashboard: () {
          if (mounted && _index != 0) {
            setState(() => _index = 0);
          }
        },
      ),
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

  Future<void> _showUpdateDialog() async {
    final route = TerraMotion.buildModalRoute<void>(
      context,
      barrierDismissible: false,
      barrierLabel: 'Pembaruan aplikasi',
      barrierAlpha: 0.64,
      builder: (_) => const AppUpdateDialog(),
    );
    _updateRoute = route;
    try {
      await Navigator.of(context, rootNavigator: true).push(route);
    } finally {
      _updateDialogOpen = false;
      if (identical(_updateRoute, route)) {
        _updateRoute = null;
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

    // Alarm darurat selalu memprioritaskan pop-up keselamatan di atas modal lain.
    _closeActiveUpdateRoute();
    ref.read(geoCompanionControllerProvider.notifier).dismissAllForEmergency();
    if (ref.read(geoCompanionControllerProvider).isChatOpen && mounted) {
      Navigator.of(context, rootNavigator: true).maybePop();
    }
    if (_setupSheetOpen && mounted) {
      _setupSheetOpen = false;
      Navigator.of(context, rootNavigator: true).maybePop();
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
