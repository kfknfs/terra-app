import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/terra_motion.dart';
import '../../../core/theme/terra_palette.dart';
import '../../about/presentation/about_screen.dart';
import '../../ai_agent/presentation/ai_agent_screen.dart';
import '../../auth/domain/app_user.dart';
import '../../dashboard/domain/terra_status.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../history/presentation/history_screen.dart';
import '../../notifications/domain/background_monitor_gateway.dart';
import '../../notifications/domain/status_alert_tracker.dart';
import '../../notifications/presentation/background_readiness_widgets.dart';
import '../../notifications/presentation/status_alarm_dialog.dart';
import '../../notifications/providers/notification_providers.dart';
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

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;
  final Set<int> _visitedTabs = <int>{0};
  bool _alarmDialogOpen = false;
  bool _updateDialogOpen = false;
  bool _setupSheetOpen = false;
  RawDialogRoute<void>? _alarmRoute;
  RawDialogRoute<void>? _updateRoute;
  StreamSubscription<String?>? _notifTapSub;
  StreamSubscription<Map<String, Object?>>? _nativeAlarmSub;

  @override
  void initState() {
    super.initState();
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
        _scheduleOpenAlarmDialog();
      }
      unawaited(
        ref.read(appUpdateControllerProvider.notifier).checkForUpdate(
              silent: true,
            ),
      );
    });
  }

  @override
  void dispose() {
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
            latestStatus.needsFullScreenIntentPermission);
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

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    ref.watch(statusAlertCoordinatorProvider);
    final updateState = ref.watch(appUpdateControllerProvider);

    ref.listen<StatusAlertNotification?>(activeAlarmAlertProvider, (
      previous,
      next,
    ) {
      if (next == null) {
        _closeActiveAlarmRoute();
        return;
      }

      // Alarm darurat selalu memprioritaskan pop-up keselamatan di atas modal lain.
      _closeActiveUpdateRoute();
      if (_setupSheetOpen && mounted) {
        _setupSheetOpen = false;
        Navigator.of(context, rootNavigator: true).maybePop();
      }

      if (!_alarmDialogOpen || previous?.currentStatus != next.currentStatus) {
        unawaited(_triggerHapticSafely(next.currentStatus));
      }

      if (!_alarmDialogOpen && mounted) {
        _scheduleOpenAlarmDialog();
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
        canPop: _index == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _index != 0) {
            _selectTab(0);
          }
        },
        child: Scaffold(
          backgroundColor: palette.background,
          body: TerraTabViewport(
            index: _index,
            children: [
              DashboardScreen(
                user: widget.user,
                onOpenAbout: () => _selectTab(3),
              ),
              _visitedTabs.contains(1)
                  ? HistoryScreen(
                      user: widget.user,
                      onOpenAbout: () => _selectTab(3),
                    )
                  : const SizedBox.shrink(),
              _visitedTabs.contains(2)
                  ? AiAgentScreen(
                      user: widget.user,
                      onOpenAbout: () => _selectTab(3),
                    )
                  : const SizedBox.shrink(),
              _visitedTabs.contains(3)
                  ? AboutScreen(user: widget.user)
                  : const SizedBox.shrink(),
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
}
