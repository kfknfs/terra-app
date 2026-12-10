import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/history/providers/history_providers.dart';
import 'package:terra/features/notifications/domain/alarm_sound_gateway.dart';
import 'package:terra/features/notifications/domain/background_monitor_gateway.dart';
import 'package:terra/features/notifications/domain/local_notification_gateway.dart';
import 'package:terra/features/notifications/domain/status_alert_tracker.dart';
import 'package:terra/features/notifications/presentation/status_alarm_dialog.dart';
import 'package:terra/features/notifications/providers/notification_providers.dart';
import 'package:terra/features/notifications/providers/warning_sound_provider.dart';
import 'package:terra/features/shell/presentation/main_shell.dart';

import '../../../support/dashboard_fixtures.dart';
import '../../../support/fake_dashboard_repository.dart';
import '../../../support/fake_history_repository.dart';

class FakeLocalNotificationGateway implements LocalNotificationGateway {
  FakeLocalNotificationGateway({
    this.throwOnRequest = false,
    this.throwOnShow = false,
  });

  final bool throwOnRequest;
  final bool throwOnShow;

  final StreamController<String?> _tapController =
      StreamController<String?>.broadcast();

  int initializeCount = 0;
  int requestPermissionCount = 0;
  int cancelStatusAlertsCount = 0;
  bool inAppAlarmVisible = false;
  final List<StatusAlertNotification> alerts = [];

  @override
  Stream<String?> get onNotificationTap => _tapController.stream;

  @override
  void setInAppAlarmVisible(bool visible) {
    inAppAlarmVisible = visible;
  }

  @override
  Future<void> cancelStatusAlerts() async {
    cancelStatusAlertsCount++;
  }

  void emitTap(String? payload) {
    if (!_tapController.isClosed) {
      _tapController.add(payload);
    }
  }

  void dispose() {
    unawaited(_tapController.close());
  }

  @override
  Future<void> initialize() async {
    initializeCount++;
  }

  @override
  Future<bool?> requestPermission() async {
    requestPermissionCount++;
    if (throwOnRequest) {
      throw StateError('izin gagal');
    }
    return true;
  }

  @override
  Future<void> showStatusAlert(StatusAlertNotification alert) async {
    if (throwOnShow) {
      throw StateError('tampil notifikasi gagal');
    }
    alerts.add(alert);
  }
}

class FakeBackgroundMonitorGateway implements BackgroundMonitorGateway {
  FakeBackgroundMonitorGateway({
    this.initialStatus = const BackgroundMonitorStatus(
      isSupported: true,
      isRunning: false,
      monitorEnabled: true,
      notificationsEnabled: true,
      overlayEnabled: true,
      fullScreenIntentEnabled: true,
      ignoringBatteryOptimizations: true,
      androidSdkInt: 34,
    ),
    this.pendingEmergencyAlarm,
  });

  @override
  final BackgroundMonitorStatus initialStatus;

  final Map<String, Object?>? pendingEmergencyAlarm;
  final StreamController<Map<String, Object?>> _alarmController =
      StreamController<Map<String, Object?>>.broadcast();

  bool _pendingConsumed = false;
  int startCount = 0;
  int stopCount = 0;
  int clearLockScreenFlagsCount = 0;
  int acknowledgeActiveDangerCount = 0;
  int repostCurrentAlertCount = 0;
  late BackgroundMonitorStatus _currentStatus = initialStatus;

  @override
  bool get isMonitoringActiveSync => _currentStatus.isRunning;

  @override
  Stream<Map<String, Object?>> get onEmergencyAlarm => _alarmController.stream;

  void emitEmergencyAlarm(Map<String, Object?> payload) {
    if (!_alarmController.isClosed) {
      _alarmController.add(payload);
    }
  }

  void dispose() {
    unawaited(_alarmController.close());
  }

  @override
  Future<bool> startMonitoring({bool? enable}) async {
    startCount++;
    _currentStatus = _currentStatus.copyWith(
      isRunning: true,
      monitorEnabled: enable ?? _currentStatus.monitorEnabled,
    );
    return true;
  }

  @override
  Future<void> stopMonitoring({bool persistDisable = false}) async {
    stopCount++;
    _currentStatus = _currentStatus.copyWith(
      isRunning: false,
      monitorEnabled: persistDisable ? false : _currentStatus.monitorEnabled,
    );
  }

  @override
  Future<BackgroundMonitorStatus> getStatus() async => _currentStatus;

  @override
  Future<Map<String, Object?>?> consumePendingEmergencyAlarm() async {
    if (_pendingConsumed) {
      return null;
    }
    _pendingConsumed = true;
    return pendingEmergencyAlarm;
  }

  @override
  Future<void> repostCurrentAlert() async {
    repostCurrentAlertCount++;
  }

  @override
  Future<void> clearLockScreenFlags() async {
    clearLockScreenFlagsCount++;
  }

  @override
  Future<void> acknowledgeActiveDanger() async {
    acknowledgeActiveDangerCount++;
  }

  @override
  Future<void> acknowledgeActiveWarning() async {}

  @override
  Future<void> openOverlaySettings() async {}

  @override
  Future<void> openFullScreenIntentSettings() async {}

  @override
  Future<void> openBatteryOptimizationSettings() async {}

  @override
  Future<void> openNotificationSettings() async {}

  @override
  Future<void> openMiuiAutostartSettings() async {}

  @override
  Future<void> openMiuiPopupPermissionSettings() async {}

  @override
  Future<void> setMiuiPermissionConfirmed({
    required String key,
    required bool confirmed,
  }) async {}

  @override
  Future<bool> scheduleTestOverlayAlarm({
    int delaySeconds = 5,
    String status = 'BAHAYA',
  }) async => true;

  @override
  Future<void> dismissEmergencyOverlay() async {}
}

Future<void> _flush() async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('meminta izin sekali dan mengirim notifikasi tepat pada perubahan WASPADA dan BAHAYA', () async {
    final now = dashboardTestNow;
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman, at: now),
    );
    final gateway = FakeLocalNotificationGateway();

    final container = ProviderContainer(
      overrides: [
        dashboardRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => now),
        localNotificationGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(() {
      container.dispose();
      repository.dispose();
    });

    final subscription = container.listen(
      statusAlertCoordinatorProvider,
      (_, _) {},
      fireImmediately: true,
    );
    addTearDown(subscription.close);

    await _flush();
    expect(gateway.requestPermissionCount, 1);
    expect(gateway.alerts, isEmpty);

    repository.emitTelemetry(
      telemetryFor(TerraStatus.waspada, at: now),
    );
    await _flush();

    repository.emitTelemetry(
      telemetryFor(
        TerraStatus.waspada,
        at: now.add(const Duration(seconds: 1)),
      ),
    );
    await _flush();

    repository.emitTelemetry(
      telemetryFor(
        TerraStatus.bahaya,
        at: now.add(const Duration(seconds: 2)),
      ),
    );
    await _flush();

    repository.emitTelemetry(
      telemetryFor(
        TerraStatus.aman,
        at: now.add(const Duration(seconds: 3)),
      ),
    );
    await _flush();

    expect(gateway.requestPermissionCount, 1);
    expect(gateway.alerts, hasLength(2));
    expect(gateway.alerts[0].currentStatus, TerraStatus.waspada);
    expect(gateway.alerts[1].currentStatus, TerraStatus.bahaya);
  });

  test('error dari requestPermission dan showStatusAlert ditangani aman tanpa crash', () async {
    final now = dashboardTestNow;
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman, at: now),
    );
    final gateway = FakeLocalNotificationGateway(
      throwOnRequest: true,
      throwOnShow: true,
    );

    final container = ProviderContainer(
      overrides: [
        dashboardRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => now),
        localNotificationGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(() {
      container.dispose();
      repository.dispose();
    });

    final subscription = container.listen(
      statusAlertCoordinatorProvider,
      (_, _) {},
      fireImmediately: true,
    );
    addTearDown(subscription.close);

    await _flush();
    expect(gateway.requestPermissionCount, 1);

    repository.emitTelemetry(
      telemetryFor(TerraStatus.bahaya, at: now),
    );
    await _flush();

    expect(gateway.alerts, isEmpty);
  });

  testWidgets('tetap mengirim notifikasi saat pengguna membuka tab Riwayat', (tester) async {
    final now = dashboardTestNow;
    final dashboardRepo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman, at: now),
    );
    final historyRepo = FakeHistoryRepository(initialEntries: const []);
    final gateway = FakeLocalNotificationGateway();

    addTearDown(() {
      dashboardRepo.dispose();
      historyRepo.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(dashboardRepo),
          historyRepositoryProvider.overrideWithValue(historyRepo),
          clockProvider.overrideWithValue(() => now),
          localNotificationGatewayProvider.overrideWithValue(gateway),
          alarmSoundGatewayProvider.overrideWithValue(
            const NoopAlarmSoundGateway(),
          ),
          warningSoundStorageProvider.overrideWithValue(
            InMemoryWarningSoundStorage(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const MainShell(user: MockAuthRepository.mockUser),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));

    await tester.tap(find.text('Riwayat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));

    dashboardRepo.emitTelemetry(
      telemetryFor(TerraStatus.bahaya, at: now),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));

    expect(gateway.requestPermissionCount, 1);
    expect(gateway.alerts, hasLength(1));
    expect(gateway.alerts.single.previousStatus, TerraStatus.aman);
    expect(gateway.alerts.single.currentStatus, TerraStatus.bahaya);
  });

  test('activeAlarmAlertProvider melacak peringatan aktif dan bersih saat dismiss', () async {
    final now = dashboardTestNow;
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman, at: now),
    );
    final gateway = FakeLocalNotificationGateway();

    final container = ProviderContainer(
      overrides: [
        dashboardRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => now),
        localNotificationGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(() {
      container.dispose();
      repository.dispose();
    });

    final coordinatorSub = container.listen(
      statusAlertCoordinatorProvider,
      (_, _) {},
      fireImmediately: true,
    );
    final alarmSub = container.listen(
      activeAlarmAlertProvider,
      (_, _) {},
      fireImmediately: true,
    );
    addTearDown(() {
      alarmSub.close();
      coordinatorSub.close();
    });

    await _flush();
    expect(container.read(activeAlarmAlertProvider), isNull);

    repository.emitTelemetry(telemetryFor(TerraStatus.waspada, at: now));
    await _flush();
    expect(
      container.read(activeAlarmAlertProvider)?.currentStatus,
      TerraStatus.waspada,
    );

    repository.emitTelemetry(
      telemetryFor(
        TerraStatus.waspada,
        at: now.add(const Duration(seconds: 1)),
      ),
    );
    await _flush();
    expect(
      container.read(activeAlarmAlertProvider)?.currentStatus,
      TerraStatus.waspada,
    );

    repository.emitTelemetry(
      telemetryFor(
        TerraStatus.bahaya,
        at: now.add(const Duration(seconds: 2)),
      ),
    );
    await _flush();
    expect(
      container.read(activeAlarmAlertProvider)?.currentStatus,
      TerraStatus.bahaya,
    );

    container.read(activeAlarmAlertProvider.notifier).dismiss();
    expect(container.read(activeAlarmAlertProvider), isNull);

    repository.emitTelemetry(
      telemetryFor(
        TerraStatus.aman,
        at: now.add(const Duration(seconds: 3)),
      ),
    );
    await _flush();
    expect(container.read(activeAlarmAlertProvider), isNull);
  });

  test('pembacaan awal BAHAYA mengisi activeAlarmAlertProvider tanpa mengirim notifikasi OS', () async {
    final now = dashboardTestNow;
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.bahaya, at: now),
    );
    final gateway = FakeLocalNotificationGateway();

    final container = ProviderContainer(
      overrides: [
        dashboardRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => now),
        localNotificationGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(() {
      container.dispose();
      repository.dispose();
      gateway.dispose();
    });

    final coordinatorSub = container.listen(
      statusAlertCoordinatorProvider,
      (_, _) {},
      fireImmediately: true,
    );
    final alarmSub = container.listen(
      activeAlarmAlertProvider,
      (_, _) {},
      fireImmediately: true,
    );
    addTearDown(() {
      alarmSub.close();
      coordinatorSub.close();
    });

    await _flush();

    final active = container.read(activeAlarmAlertProvider);
    expect(gateway.alerts, isEmpty);
    expect(active, isNotNull);
    expect(active!.currentStatus, TerraStatus.bahaya);
    expect(active.previousStatus, isNull);
  });

  test('pembaruan telemetri saat status tetap WASPADA menyegarkan angka di activeAlarmAlertProvider', () async {
    final now = dashboardTestNow;
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman, at: now),
    );
    final gateway = FakeLocalNotificationGateway();

    final container = ProviderContainer(
      overrides: [
        dashboardRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => now),
        localNotificationGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(() {
      container.dispose();
      repository.dispose();
      gateway.dispose();
    });

    final coordinatorSub = container.listen(
      statusAlertCoordinatorProvider,
      (_, _) {},
      fireImmediately: true,
    );
    final alarmSub = container.listen(
      activeAlarmAlertProvider,
      (_, _) {},
      fireImmediately: true,
    );
    addTearDown(() {
      alarmSub.close();
      coordinatorSub.close();
    });

    await _flush();
    repository.emitTelemetry(telemetryFor(TerraStatus.waspada, at: now));
    await _flush();

    expect(container.read(activeAlarmAlertProvider)?.effectiveTiltText, '21,7°');
    expect(container.read(activeAlarmAlertProvider)?.moistureText, '62,5%');

    repository.emitTelemetry(
      RealtimeTelemetry(
        status: TerraStatus.waspada,
        roll: 12.0,
        pitch: 26.4,
        moisture: 68.2,
        vibrationDelta: 0.24,
        ledYellow: 1,
        buzzerActive: 1,
        timestamp: now.add(const Duration(seconds: 1)).millisecondsSinceEpoch,
      ),
    );
    await _flush();

    final updated = container.read(activeAlarmAlertProvider);
    expect(updated, isNotNull);
    expect(updated!.effectiveTiltText, '26,4°');
    expect(updated.moistureText, '68,2%');
    expect(updated.vibrationText, '0,24 g');
    expect(gateway.alerts, hasLength(1));
  });

  test('pemulihan status ke AMAN membersihkan activeAlarmAlertProvider', () async {
    final now = dashboardTestNow;
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman, at: now),
    );
    final gateway = FakeLocalNotificationGateway();

    final container = ProviderContainer(
      overrides: [
        dashboardRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => now),
        localNotificationGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(() {
      container.dispose();
      repository.dispose();
      gateway.dispose();
    });

    final coordinatorSub = container.listen(
      statusAlertCoordinatorProvider,
      (_, _) {},
      fireImmediately: true,
    );
    final alarmSub = container.listen(
      activeAlarmAlertProvider,
      (_, _) {},
      fireImmediately: true,
    );
    addTearDown(() {
      alarmSub.close();
      coordinatorSub.close();
    });

    await _flush();
    repository.emitTelemetry(telemetryFor(TerraStatus.bahaya, at: now));
    await _flush();
    expect(container.read(activeAlarmAlertProvider), isNotNull);

    repository.emitTelemetry(
      telemetryFor(
        TerraStatus.aman,
        at: now.add(const Duration(seconds: 1)),
      ),
    );
    await _flush();
    expect(container.read(activeAlarmAlertProvider), isNull);
  });

  testWidgets('MainShell membuka dialog BAHAYA dari alarm latar native dan membersihkan flag saat ditutup', (tester) async {
    final now = dashboardTestNow;
    final dashboardRepo = FakeDashboardRepository();
    final historyRepo = FakeHistoryRepository(initialEntries: const []);
    final gateway = FakeLocalNotificationGateway();
    final bgGateway = FakeBackgroundMonitorGateway(
      pendingEmergencyAlarm: <String, Object?>{
        'status': 'BAHAYA',
        'previous_status': 'AMAN',
        'roll': 15.8,
        'pitch': -3.4,
        'moisture': 84.0,
        'vibration_delta': 0.42,
        'led_red': 1,
        'buzzer_active': 1,
        'triggered_at_ms': now.millisecondsSinceEpoch,
      },
    );

    addTearDown(() {
      dashboardRepo.dispose();
      historyRepo.dispose();
      gateway.dispose();
      bgGateway.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(dashboardRepo),
          historyRepositoryProvider.overrideWithValue(historyRepo),
          clockProvider.overrideWithValue(() => now),
          localNotificationGatewayProvider.overrideWithValue(gateway),
          backgroundMonitorGatewayProvider.overrideWithValue(bgGateway),
          alarmSoundGatewayProvider.overrideWithValue(
            const NoopAlarmSoundGateway(),
          ),
          warningSoundStorageProvider.overrideWithValue(
            InMemoryWarningSoundStorage(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const MainShell(user: MockAuthRepository.mockUser),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 350));

    expect(bgGateway.startCount, 1);
    expect(find.byType(StatusAlarmDialog), findsOneWidget);
    expect(find.text('Status BAHAYA'), findsOneWidget);
    expect(find.text('15,8°'), findsOneWidget);

    await tester.tap(find.text('Saya Mengerti'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(StatusAlarmDialog), findsNothing);
    expect(bgGateway.clearLockScreenFlagsCount, 1);
    expect(bgGateway.acknowledgeActiveDangerCount, 1);
  });

  test('BackgroundMonitorStatus.fromMap memetakan flag MIUI dan status auto-hide dengan benar', () {
    final partialMiui = BackgroundMonitorStatus.fromMap(<Object?, Object?>{
      'isSupported': true,
      'isRunning': true,
      'monitorEnabled': true,
      'notificationsEnabled': true,
      'overlayEnabled': true,
      'fullScreenIntentEnabled': true,
      'ignoringBatteryOptimizations': true,
      'androidSdkInt': 31,
      'isMiuiDevice': true,
      'miuiAutostartGranted': true,
      'miuiPopupPermissionGranted': false,
      'miuiAutostartAutoDetected': true,
      'miuiPopupAutoDetected': true,
    });
    expect(partialMiui.isMiuiDevice, isTrue);
    expect(partialMiui.miuiAutostartGranted, isTrue);
    expect(partialMiui.miuiPopupPermissionGranted, isFalse);
    expect(partialMiui.hasAllMiuiPermissions, isFalse);
    expect(partialMiui.shouldShowMiuiCard, isTrue);
    expect(partialMiui.hasAllRecommendedPermissions, isFalse);

    final fullMiui = partialMiui.copyWith(miuiPopupPermissionGranted: true);
    expect(fullMiui.hasAllMiuiPermissions, isTrue);
    expect(fullMiui.shouldShowMiuiCard, isFalse);
    expect(fullMiui.hasAllRecommendedPermissions, isTrue);
  });
}
