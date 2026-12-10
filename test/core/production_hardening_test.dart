import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/app.dart';
import 'package:terra/core/motion/terra_motion.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/features/about/presentation/about_screen.dart';
import 'package:terra/features/ai_agent/domain/ai_draft_storage.dart';
import 'package:terra/features/ai_agent/presentation/ai_agent_screen.dart';
import 'package:terra/features/ai_agent/providers/ai_agent_providers.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/auth/presentation/login_screen.dart';
import 'package:terra/features/auth/providers/auth_providers.dart';
import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/presentation/dashboard_screen.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/history/data/mock_history_repository.dart';
import 'package:terra/features/history/presentation/history_screen.dart';
import 'package:terra/features/history/providers/history_providers.dart';
import 'package:terra/features/notifications/domain/background_monitor_gateway.dart';
import 'package:terra/features/notifications/domain/status_alert_tracker.dart';
import 'package:terra/features/notifications/presentation/status_alarm_dialog.dart';
import 'package:terra/features/notifications/providers/notification_providers.dart';
import 'package:terra/features/updater/domain/app_update_gateway.dart';
import 'package:terra/features/updater/domain/app_update_info.dart';
import 'package:terra/features/updater/presentation/app_update_dialog.dart';
import 'package:terra/features/updater/providers/app_update_providers.dart';

import '../support/dashboard_fixtures.dart';
import '../support/fake_dashboard_repository.dart';
import '../support/fake_history_repository.dart';

class _SlowToggleBackgroundGateway implements BackgroundMonitorGateway {
  _SlowToggleBackgroundGateway();

  final StreamController<Map<String, Object?>> _alarms =
      StreamController<Map<String, Object?>>.broadcast();
  Completer<void>? startGate;
  Completer<void>? stopGate;
  Completer<void>? statusGate;

  BackgroundMonitorStatus _status = const BackgroundMonitorStatus(
    isSupported: true,
    isRunning: false,
    monitorEnabled: false,
    notificationsEnabled: true,
    overlayEnabled: true,
    fullScreenIntentEnabled: true,
    ignoringBatteryOptimizations: true,
    androidSdkInt: 34,
  );

  @override
  BackgroundMonitorStatus get initialStatus => _status;

  @override
  bool get isMonitoringActiveSync => _status.isRunning;

  @override
  Stream<Map<String, Object?>> get onEmergencyAlarm => _alarms.stream;

  void dispose() => unawaited(_alarms.close());

  @override
  Future<bool> startMonitoring({bool? enable}) async {
    if (startGate != null) {
      await startGate!.future;
    }
    _status = _status.copyWith(isRunning: true, monitorEnabled: true);
    return true;
  }

  @override
  Future<void> stopMonitoring({bool persistDisable = false}) async {
    if (stopGate != null) {
      await stopGate!.future;
    }
    _status = _status.copyWith(
      isRunning: false,
      monitorEnabled: persistDisable ? false : _status.monitorEnabled,
    );
  }

  @override
  Future<BackgroundMonitorStatus> getStatus() async {
    if (statusGate != null) {
      await statusGate!.future;
    }
    return _status;
  }

  @override
  Future<Map<String, Object?>?> consumePendingEmergencyAlarm() async => null;

  @override
  Future<void> repostCurrentAlert() async {}

  @override
  Future<void> clearLockScreenFlags() async {}

  @override
  Future<void> acknowledgeActiveDanger() async {}

  @override
  Future<void> acknowledgeActiveWarning() async {}

  @override
  Future<void> openBatteryOptimizationSettings() async {}

  @override
  Future<void> openFullScreenIntentSettings() async {}

  @override
  Future<void> openNotificationSettings() async {}

  @override
  Future<void> openOverlaySettings() async {}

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
}

void main() {
  test('clampTerraTextScaler membatasi skala ekstrem sesuai lebar layar', () {
    const narrow = MediaQueryData(
      size: Size(360, 760),
      textScaler: TextScaler.linear(1.6),
    );
    expect(clampTerraTextScaler(narrow).scale(10), closeTo(11.2, 0.01));

    const wide = MediaQueryData(
      size: Size(412, 915),
      textScaler: TextScaler.linear(1.6),
    );
    expect(clampTerraTextScaler(wide).scale(10), closeTo(12.0, 0.01));

    const tiny = MediaQueryData(
      size: Size(360, 760),
      textScaler: TextScaler.linear(0.7),
    );
    expect(clampTerraTextScaler(tiny).scale(10), closeTo(9.0, 0.01));
  });

  test('friendlyAppUpdateError menyaring detail pengecualian teknis', () {
    for (final error in [
      TimeoutException('timed out'),
      const SocketException('Failed host lookup'),
      const FormatException('bad sha-256'),
      PlatformException(code: 'INSTALL_ERR', message: 'native stack'),
      StateError('raw internal bug'),
    ]) {
      final msg = friendlyAppUpdateError(
        error,
        actionLabel: 'mengunduh pembaruan',
      );
      expect(msg, isNotEmpty);
      expect(msg, isNot(contains('TimeoutException')));
      expect(msg, isNot(contains('SocketException')));
      expect(msg, isNot(contains('PlatformException')));
      expect(msg, isNot(contains('StateError')));
      expect(msg, isNot(contains('FormatException')));
    }
  });

  test('AiDraftStorage menegakkan TTL 24 jam dan memblokir teks sensitif', () async {
    final storage = InMemoryAiDraftStorage();
    final t0 = DateTime(2026, 12, 8, 12, 0);

    expect(
      await storage.writeDraft('Apakah kemiringan 14 derajat berbahaya?', now: t0),
      isTrue,
    );
    expect(storage.readDraft(now: t0.add(const Duration(hours: 23)))?.text,
        'Apakah kemiringan 14 derajat berbahaya?');
    expect(storage.readDraft(now: t0.add(const Duration(hours: 25))), isNull);

    for (final secret in [
      'password saya rahasia123',
      'kode OTP 998877',
      'AIzaSyDummyKeyValue1234567890',
      'Bearer token=abc12345',
    ]) {
      expect(await storage.writeDraft(secret, now: t0), isFalse);
      expect(storage.readDraft(now: t0), isNull);
    }
  });

  test('BackgroundMonitorStatusController mengantrekan toggle cepat tanpa snap-back', () async {
    final gateway = _SlowToggleBackgroundGateway()..startGate = Completer<void>();
    addTearDown(gateway.dispose);
    final container = ProviderContainer(
      overrides: [backgroundMonitorGatewayProvider.overrideWithValue(gateway)],
    );
    addTearDown(container.dispose);

    final controller = container.read(backgroundMonitorStatusProvider.notifier);
    final first = controller.setEnabled(true);
    expect(container.read(backgroundMonitorStatusProvider).monitorEnabled, isTrue);

    final second = controller.setEnabled(false);
    expect(
      container.read(backgroundMonitorStatusProvider).monitorEnabled,
      isFalse,
    );

    final staleRefresh = controller.refresh();
    gateway.startGate!.complete();
    await Future.wait([first, second, staleRefresh]);

    final finalStatus = container.read(backgroundMonitorStatusProvider);
    expect(finalStatus.monitorEnabled, isFalse);
    expect(finalStatus.isRunning, isFalse);
  });

  testWidgets(
    'TerraFadeSlideIn melewati Opacity saat selesai dan TerraTabViewport memagari TickerMode tab tersembunyi',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TerraFadeSlideIn(
              child: Text('Kartu Selesai'),
            ),
          ),
        ),
      );
      final slideFade = find.descendant(
        of: find.byType(TerraFadeSlideIn),
        matching: find.byType(FadeTransition),
      );
      expect(slideFade, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      final settledTransition = tester.widget<FadeTransition>(slideFade);
      expect(settledTransition.opacity.value, closeTo(1.0, 0.001));
      expect(
        find.descendant(
          of: find.byType(TerraFadeSlideIn),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: TerraTabViewport(
                index: 2,
                children: const [
                  Text('Tab 0'),
                  Text('Tab 1'),
                  Text('Tab 2'),
                  Text('Tab 3'),
                ],
              ),
            ),
          ),
        ),
      );

      final stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
      expect(stack.index, 2);

      final modes = tester
          .widgetList<TickerMode>(
            find.descendant(
              of: find.byType(IndexedStack),
              matching: find.byType(TickerMode, skipOffstage: false),
              skipOffstage: false,
            ),
          )
          .toList();
      expect(modes.length, 4);
      expect([for (final m in modes) m.enabled], [false, false, true, false]);
      expect(
        find.descendant(
          of: find.byType(IndexedStack),
          matching: find.byType(RepaintBoundary, skipOffstage: false),
          skipOffstage: false,
        ),
        findsAtLeastNWidgets(4),
      );
    },
  );

  testWidgets('AiAgentScreen memulihkan draf aman lalu menghapusnya saat diminta', (
    tester,
  ) async {
    final draftStorage = InMemoryAiDraftStorage();
    await draftStorage.writeDraft('Cek getaran node saat hujan', now: dashboardTestNow);
    final dashRepo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman, at: dashboardTestNow),
    );
    final histRepo = FakeHistoryRepository(initialEntries: const []);
    addTearDown(() {
      dashRepo.dispose();
      histRepo.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(dashRepo),
          historyRepositoryProvider.overrideWithValue(histRepo),
          clockProvider.overrideWithValue(() => dashboardTestNow),
          aiDraftStorageProvider.overrideWithValue(draftStorage),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(body: AiAgentScreen(user: MockAuthRepository.mockUser)),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Draf pesan dipulihkan'), findsOneWidget);
    expect(find.text('Cek getaran node saat hujan'), findsOneWidget);

    await tester.tap(find.text('Hapus Draf'));
    await tester.pump();
    expect(find.text('Draf pesan dipulihkan'), findsNothing);
    expect(draftStorage.readDraft(now: dashboardTestNow), isNull);
  });

  testWidgets('seluruh layar aman di viewport sempit 360x760 dengan skala teks besar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = MockAuthRepository(initialUser: MockAuthRepository.mockUser);
    final dashRepo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.bahaya, at: dashboardTestNow),
    );
    final histRepo = FakeHistoryRepository(
      initialEntries: MockHistoryRepository.buildSampleEntries(dashboardTestNow),
    );
    addTearDown(() {
      authRepo.dispose();
      dashRepo.dispose();
      histRepo.dispose();
    });

    Widget wrap(Widget home) {
      return ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          dashboardRepositoryProvider.overrideWithValue(dashRepo),
          historyRepositoryProvider.overrideWithValue(histRepo),
          clockProvider.overrideWithValue(() => dashboardTestNow),
          appUpdateGatewayProvider.overrideWithValue(const MockAppUpdateGateway()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                textScaler: clampTerraTextScaler(
                  media.copyWith(textScaler: const TextScaler.linear(1.30)),
                ),
              ),
              child: child!,
            );
          },
          home: home,
        ),
      );
    }

    for (final screen in [
      const LoginScreen(),
      Scaffold(body: DashboardScreen(user: MockAuthRepository.mockUser)),
      Scaffold(body: HistoryScreen(user: MockAuthRepository.mockUser)),
      Scaffold(body: AiAgentScreen(user: MockAuthRepository.mockUser)),
      Scaffold(body: AboutScreen(user: MockAuthRepository.mockUser)),
      Scaffold(
        body: ProviderScope(
          overrides: [
            activeAlarmAlertProvider.overrideWith(() {
              return _PresetAlarmNotifier(
                StatusAlertNotification(
                  id: 1,
                  previousStatus: TerraStatus.waspada,
                  currentStatus: TerraStatus.bahaya,
                  title: 'BAHAYA Longsor Terdeteksi',
                  body: 'Segera evakuasi dari lereng.',
                  payload: 'status:BAHAYA',
                  effectiveTiltText: '18,4\u00B0',
                  moistureText: '83%',
                  vibrationText: '0,46 g',
                  ledLabel: 'LED Merah',
                  ledState: TerraLed.merah,
                  buzzerLabel: 'Buzzer',
                  buzzerActive: true,
                  triggeredAt: dashboardTestNow,
                ),
              );
            }),
          ],
          child: const StatusAlarmDialog(isOnDashboard: true),
        ),
      ),
      Scaffold(
        body: AppUpdateDialog(
          overrideState: AppUpdateState(
            phase: AppUpdatePhase.available,
            availableUpdate: AppUpdateInfo(
              latestVersion: '1.2.0',
              buildNumber: 3,
              apkUrl: Uri.parse('https://example.com/terra.apk'),
              releaseNotes: const ['Performa makin stabil'],
            ),
          ),
        ),
      ),
    ]) {
      await tester.pumpWidget(wrap(screen));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    }

    // Uji seluruh 3 sub-tab Tentang di viewport sempit 360dp skala teks besar.
    await tester.pumpWidget(
      wrap(Scaffold(body: AboutScreen(user: MockAuthRepository.mockUser))),
    );
    await tester.pumpAndSettle();
    for (final tabLabel in ['Pengaturan', 'Alarm & Izin', 'Informasi']) {
      await tester.tap(find.text(tabLabel));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}

class _PresetAlarmNotifier extends ActiveAlarmAlertNotifier {
  _PresetAlarmNotifier(this._preset);
  final StatusAlertNotification _preset;

  @override
  StatusAlertNotification? build() => _preset;
}
