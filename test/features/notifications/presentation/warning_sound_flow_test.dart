import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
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

/// Pemutar suara palsu yang mencatat setiap pemanggilan ke [events] agar
/// urutan aksi (mis. cancel tray sebelum memutar suara) bisa diverifikasi.
class _FakeAlarmSoundGateway implements AlarmSoundGateway {
  _FakeAlarmSoundGateway(this.events);

  final List<String> events;

  int playWaspadaCount = 0;
  int startBahayaLoopCount = 0;
  int stopCount = 0;
  int disposeCount = 0;

  @override
  Future<void> playWaspada() async {
    playWaspadaCount++;
    events.add('play_waspada');
  }

  @override
  Future<void> startBahayaLoop() async {
    startBahayaLoopCount++;
    events.add('start_bahaya');
  }

  @override
  Future<void> stop() async {
    stopCount++;
    events.add('stop');
  }

  @override
  Future<void> dispose() async {
    disposeCount++;
  }
}

/// Gateway notifikasi lokal palsu dengan pencatatan pembatalan tray.
class _FakeNotificationGateway implements LocalNotificationGateway {
  _FakeNotificationGateway(this.events);

  final List<String> events;
  final StreamController<String?> _tapController =
      StreamController<String?>.broadcast();

  int cancelStatusAlertsCount = 0;
  bool inAppAlarmVisible = false;
  final List<StatusAlertNotification> alerts = <StatusAlertNotification>[];

  @override
  Stream<String?> get onNotificationTap => _tapController.stream;

  @override
  void setInAppAlarmVisible(bool visible) {
    inAppAlarmVisible = visible;
  }

  @override
  Future<void> cancelStatusAlerts() async {
    cancelStatusAlertsCount++;
    events.add('cancel_status');
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<bool?> requestPermission() async => true;

  @override
  Future<void> showStatusAlert(StatusAlertNotification alert) async {
    alerts.add(alert);
  }

  void emitTap(String? payload) {
    if (!_tapController.isClosed) {
      _tapController.add(payload);
    }
  }

  Future<void> dispose() async {
    await _tapController.close();
  }
}

/// Gateway pemantau latar palsu dengan pencatatan repost notifikasi.
class _FakeBackgroundMonitorGateway implements BackgroundMonitorGateway {
  _FakeBackgroundMonitorGateway(this.events);

  final List<String> events;
  final StreamController<Map<String, Object?>> _alarmController =
      StreamController<Map<String, Object?>>.broadcast();

  int repostCurrentAlertCount = 0;
  BackgroundMonitorStatus _currentStatus = const BackgroundMonitorStatus(
    isSupported: true,
    isRunning: false,
    monitorEnabled: true,
    notificationsEnabled: true,
    overlayEnabled: true,
    fullScreenIntentEnabled: true,
    ignoringBatteryOptimizations: true,
    androidSdkInt: 34,
  );

  @override
  BackgroundMonitorStatus get initialStatus => _currentStatus;

  @override
  bool get isMonitoringActiveSync => _currentStatus.isRunning;

  @override
  Stream<Map<String, Object?>> get onEmergencyAlarm => _alarmController.stream;

  @override
  Future<bool> startMonitoring({bool? enable}) async {
    _currentStatus = _currentStatus.copyWith(
      isRunning: true,
      monitorEnabled: enable ?? _currentStatus.monitorEnabled,
    );
    return true;
  }

  @override
  Future<void> stopMonitoring({bool persistDisable = false}) async {
    _currentStatus = _currentStatus.copyWith(isRunning: false);
  }

  @override
  Future<BackgroundMonitorStatus> getStatus() async => _currentStatus;

  @override
  Future<Map<String, Object?>?> consumePendingEmergencyAlarm() async => null;

  @override
  Future<void> repostCurrentAlert() async {
    repostCurrentAlertCount++;
    events.add('repost');
  }

  @override
  Future<void> clearLockScreenFlags() async {}

  @override
  Future<void> acknowledgeActiveDanger() async {}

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
  }) async => false;

  @override
  Future<void> dismissEmergencyOverlay() async {}

  Future<void> dispose() async {
    await _alarmController.close();
  }
}

/// Rangkaian uji untuk `MainShell` yang memisahkan suara in-app dan notifikasi
/// tray sesuai status WASPADA/BAHAYA.
class _ShellHarness {
  _ShellHarness({
    this.initialStatus = TerraStatus.aman,
    bool soundEnabled = true,
  }) : storage = InMemoryWarningSoundStorage(soundEnabled);

  final TerraStatus initialStatus;
  final InMemoryWarningSoundStorage storage;
  final List<String> events = <String>[];

  late final FakeDashboardRepository dashboard;
  late final FakeHistoryRepository history;
  late final _FakeAlarmSoundGateway sound;
  late final _FakeNotificationGateway notifications;
  late final _FakeBackgroundMonitorGateway background;

  Future<void> pump(WidgetTester tester) async {
    dashboard = FakeDashboardRepository(
      telemetry: telemetryFor(initialStatus, at: dashboardTestNow),
    );
    history = FakeHistoryRepository(initialEntries: const []);
    sound = _FakeAlarmSoundGateway(events);
    notifications = _FakeNotificationGateway(events);
    background = _FakeBackgroundMonitorGateway(events);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(dashboard),
          historyRepositoryProvider.overrideWithValue(history),
          clockProvider.overrideWithValue(() => dashboardTestNow),
          localNotificationGatewayProvider.overrideWithValue(notifications),
          backgroundMonitorGatewayProvider.overrideWithValue(background),
          alarmSoundGatewayProvider.overrideWithValue(sound),
          warningSoundStorageProvider.overrideWithValue(storage),
          alarmHapticProvider.overrideWithValue((_) async {}),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const MainShell(user: MockAuthRepository.mockUser),
        ),
      ),
    );
    await _settle(tester);
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MainShell)));

  void emit(TerraStatus status, {int seconds = 0}) {
    dashboard.emitTelemetry(
      telemetryFor(
        status,
        at: dashboardTestNow.add(Duration(seconds: seconds)),
      ),
    );
  }

  Future<void> teardown(WidgetTester tester) async {
    dashboard.dispose();
    history.dispose();
    await notifications.dispose();
    await background.dispose();
  }
}

Future<void> _settle(WidgetTester tester, {int ms = 50}) async {
  await tester.pump();
  await tester.pump(Duration(milliseconds: ms));
}

void main() {
  testWidgets(
    'WASPADA memutar suara sekali dan refresh status sama tidak memutar ulang',
    (tester) async {
      final harness = _ShellHarness();
      addTearDown(() => harness.teardown(tester));
      await harness.pump(tester);

      expect(harness.sound.playWaspadaCount, 0);

      harness.emit(TerraStatus.waspada);
      await _settle(tester);

      expect(harness.sound.playWaspadaCount, 1);
      expect(harness.sound.startBahayaLoopCount, 0);
      expect(find.byType(StatusAlarmDialog), findsOneWidget);

      // Refresh telemetri pada status yang sama tidak boleh memutar ulang.
      harness.emit(TerraStatus.waspada, seconds: 1);
      await _settle(tester);

      expect(harness.sound.playWaspadaCount, 1);
    },
  );

  testWidgets(
    'BAHAYA memulai loop sekali dan refresh status sama tidak memulai loop baru',
    (tester) async {
      final harness = _ShellHarness();
      addTearDown(() => harness.teardown(tester));
      await harness.pump(tester);

      harness.emit(TerraStatus.bahaya);
      await _settle(tester);

      expect(harness.sound.startBahayaLoopCount, 1);
      expect(harness.sound.playWaspadaCount, 0);

      harness.emit(TerraStatus.bahaya, seconds: 1);
      await _settle(tester);

      expect(harness.sound.startBahayaLoopCount, 1);
    },
  );

  testWidgets(
    'menutup pop-up BAHAYA menghentikan loop suara dan melepas flag visibilitas tray',
    (tester) async {
      final harness = _ShellHarness();
      addTearDown(() => harness.teardown(tester));
      await harness.pump(tester);

      harness.emit(TerraStatus.bahaya);
      await _settle(tester);

      final dialogFinder = find.byType(StatusAlarmDialog);
      expect(dialogFinder, findsOneWidget);
      expect(harness.notifications.inAppAlarmVisible, isTrue);

      final stopBefore = harness.sound.stopCount;
      await tester.tap(
        find.descendant(of: dialogFinder, matching: find.text('Saya Mengerti')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(dialogFinder, findsNothing);
      expect(harness.sound.stopCount, greaterThan(stopBefore));
      expect(harness.notifications.inAppAlarmVisible, isFalse);
    },
  );

  testWidgets(
    'pemulihan status ke AMAN menghentikan suara dan membersihkan notifikasi tray',
    (tester) async {
      final harness = _ShellHarness();
      addTearDown(() => harness.teardown(tester));
      await harness.pump(tester);

      harness.emit(TerraStatus.bahaya);
      await _settle(tester);
      expect(harness.sound.startBahayaLoopCount, 1);

      final stopBefore = harness.sound.stopCount;
      final cancelBefore = harness.notifications.cancelStatusAlertsCount;

      harness.emit(TerraStatus.aman, seconds: 1);
      await _settle(tester);
      // Beri waktu animasi keluar rute dialog (TerraMotion.modal = 280 ms).
      await tester.pump(const Duration(milliseconds: 350));

      expect(harness.sound.stopCount, greaterThan(stopBefore));
      expect(
        harness.notifications.cancelStatusAlertsCount,
        greaterThan(cancelBefore),
      );
      expect(find.byType(StatusAlarmDialog), findsNothing);
    },
  );

  testWidgets(
    'eskalasi WASPADA ke BAHAYA memperbarui dialog tunggal dan memulai loop BAHAYA',
    (tester) async {
      final harness = _ShellHarness();
      addTearDown(() => harness.teardown(tester));
      await harness.pump(tester);

      harness.emit(TerraStatus.waspada);
      await _settle(tester);
      expect(harness.sound.playWaspadaCount, 1);

      harness.emit(TerraStatus.bahaya, seconds: 1);
      await _settle(tester);

      expect(harness.sound.startBahayaLoopCount, 1);
      expect(find.byType(StatusAlarmDialog), findsOneWidget);
      expect(find.text('Status BAHAYA'), findsOneWidget);
      expect(find.text('Status WASPADA'), findsNothing);
    },
  );

  testWidgets(
    'mematikan toggle Suara Peringatan saat loop BAHAYA langsung memanggil stop tanpa menutup pop-up',
    (tester) async {
      final harness = _ShellHarness();
      addTearDown(() => harness.teardown(tester));
      await harness.pump(tester);

      harness.emit(TerraStatus.bahaya);
      await _settle(tester);
      expect(harness.sound.startBahayaLoopCount, 1);

      final stopBefore = harness.sound.stopCount;
      await harness.containerOf(tester)
          .read(warningSoundEnabledProvider.notifier)
          .setEnabled(false);
      await _settle(tester);

      expect(harness.sound.stopCount, greaterThan(stopBefore));
      expect(harness.sound.startBahayaLoopCount, 1);
      // Pop-up dan haptic tetap tampil; toggle hanya mematikan audio in-app.
      expect(find.byType(StatusAlarmDialog), findsOneWidget);
    },
  );

  testWidgets(
    'saat toggle mati, suara in-app tidak diputar tetapi notifikasi tray tetap dikirim',
    (tester) async {
      final harness = _ShellHarness(soundEnabled: false);
      addTearDown(() => harness.teardown(tester));
      await harness.pump(tester);

      harness.emit(TerraStatus.bahaya);
      await _settle(tester);

      expect(harness.sound.playWaspadaCount, 0);
      expect(harness.sound.startBahayaLoopCount, 0);
      // Tray mengikuti channel/pengaturan sistem, bukan toggle in-app.
      expect(harness.notifications.alerts, hasLength(1));
      expect(
        harness.notifications.alerts.single.currentStatus,
        TerraStatus.bahaya,
      );
      expect(find.byType(StatusAlarmDialog), findsOneWidget);
    },
  );

  testWidgets(
    'transisi foreground membatalkan notifikasi tray sebelum memutar suara in-app',
    (tester) async {
      final harness = _ShellHarness();
      addTearDown(() => harness.teardown(tester));
      await harness.pump(tester);

      harness.events.clear();
      harness.emit(TerraStatus.waspada);
      await _settle(tester);

      final cancelIndex = harness.events.indexOf('cancel_status');
      final playIndex = harness.events.indexOf('play_waspada');
      expect(cancelIndex, isNonNegative);
      expect(playIndex, isNonNegative);
      expect(cancelIndex, lessThan(playIndex));
    },
  );

  testWidgets(
    'masuk latar menghentikan suara in-app lebih dulu lalu merepost notifikasi status',
    (tester) async {
      final harness = _ShellHarness();
      addTearDown(() => harness.teardown(tester));
      await harness.pump(tester);

      harness.emit(TerraStatus.bahaya);
      await _settle(tester);
      expect(harness.sound.startBahayaLoopCount, 1);

      harness.events.clear();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await _settle(tester);

      final stopIndex = harness.events.indexOf('stop');
      final repostIndex = harness.events.indexOf('repost');
      expect(harness.background.repostCurrentAlertCount, 1);
      expect(stopIndex, isNonNegative);
      expect(repostIndex, isNonNegative);
      expect(stopIndex, lessThan(repostIndex));

      // Kembali ke depan: cancel tray sebelum memutar ulang suara in-app.
      harness.events.clear();
      final startBefore = harness.sound.startBahayaLoopCount;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(tester);

      final cancelIndex = harness.events.indexOf('cancel_status');
      final startIndex = harness.events.indexOf('start_bahaya');
      expect(harness.sound.startBahayaLoopCount, greaterThan(startBefore));
      expect(cancelIndex, isNonNegative);
      expect(startIndex, isNonNegative);
      expect(cancelIndex, lessThan(startIndex));
    },
  );

  testWidgets(
    'pembacaan live awal BAHAYA memunculkan pop-up dan memulai loop suara in-app',
    (tester) async {
      final harness = _ShellHarness(initialStatus: TerraStatus.bahaya);
      addTearDown(() => harness.teardown(tester));
      await harness.pump(tester);

      expect(find.byType(StatusAlarmDialog), findsOneWidget);
      expect(find.text('Status BAHAYA'), findsOneWidget);
      expect(harness.sound.startBahayaLoopCount, 1);
      // Tray tidak dikirim untuk pembacaan live pertama, cukup pop-up + suara.
      expect(harness.notifications.alerts, isEmpty);
    },
  );

  testWidgets(
    'mengetuk notifikasi tray saat ada peringatan aktif membatalkan tray dan mempertahankan pop-up',
    (tester) async {
      final harness = _ShellHarness();
      addTearDown(() => harness.teardown(tester));
      await harness.pump(tester);

      harness.emit(TerraStatus.bahaya);
      await _settle(tester);
      expect(find.byType(StatusAlarmDialog), findsOneWidget);

      final cancelBefore = harness.notifications.cancelStatusAlertsCount;
      harness.notifications.emitTap('status:BAHAYA');
      await _settle(tester);

      expect(
        harness.notifications.cancelStatusAlertsCount,
        greaterThan(cancelBefore),
      );
      expect(find.byType(StatusAlarmDialog), findsOneWidget);
    },
  );
}
