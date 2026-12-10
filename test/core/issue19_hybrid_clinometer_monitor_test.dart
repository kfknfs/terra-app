import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/app.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/core/theme/terra_palette.dart';
import 'package:terra/core/theme/terra_typography.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/dashboard/domain/dashboard_condition.dart';
import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/presentation/widgets/terra_slope_clinometer.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/history/providers/history_providers.dart';
import 'package:terra/features/notifications/domain/background_monitor_gateway.dart';
import 'package:terra/features/notifications/presentation/background_readiness_widgets.dart';
import 'package:terra/features/notifications/presentation/status_alarm_dialog.dart';
import 'package:terra/features/notifications/providers/notification_providers.dart';
import 'package:terra/features/shell/presentation/main_shell.dart';

import '../support/dashboard_fixtures.dart';
import '../support/fake_dashboard_repository.dart';
import '../support/fake_history_repository.dart';

class _Issue19BgGateway implements BackgroundMonitorGateway {
  _Issue19BgGateway(this._status);

  BackgroundMonitorStatus _status;
  final StreamController<Map<String, Object?>> _alarms =
      StreamController<Map<String, Object?>>.broadcast();

  int overlaySettingsCalls = 0;
  int batterySettingsCalls = 0;
  int scheduledDelaySeconds = 0;
  int scheduleCalls = 0;

  @override
  BackgroundMonitorStatus get initialStatus => _status;

  @override
  bool get isMonitoringActiveSync => _status.isRunning;

  @override
  Stream<Map<String, Object?>> get onEmergencyAlarm => _alarms.stream;

  void dispose() => unawaited(_alarms.close());

  @override
  Future<bool> startMonitoring({bool? enable}) async {
    _status = _status.copyWith(isRunning: true);
    return true;
  }

  @override
  Future<void> stopMonitoring({bool persistDisable = false}) async {
    _status = _status.copyWith(isRunning: false);
  }

  @override
  Future<BackgroundMonitorStatus> getStatus() async => _status;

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
  Future<void> openOverlaySettings() async => overlaySettingsCalls++;

  @override
  Future<void> openFullScreenIntentSettings() async {}

  @override
  Future<void> openBatteryOptimizationSettings() async => batterySettingsCalls++;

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
  }) async {
    scheduleCalls++;
    scheduledDelaySeconds = delaySeconds;
    return true;
  }

  @override
  Future<void> dismissEmergencyOverlay() async {}
}

void main() {
  test('palet hybrid Navy/Slate & Biru serta tipografi selektif konsisten', () {
    expect(TerraPalette.dark.background, const Color(0xFF080D1A));
    expect(TerraPalette.dark.surface, const Color(0xFF111A2F));
    expect(TerraPalette.dark.accent, const Color(0xFF60A5FA));
    expect(TerraPalette.dark.ctaBackground, const Color(0xFF2563EB));

    expect(TerraPalette.light.background, const Color(0xFFF1F5F9));
    expect(TerraPalette.light.surface, const Color(0xFFFFFFFF));
    expect(TerraPalette.light.accent, const Color(0xFF2563EB));
    expect(TerraPalette.light.ctaBackground, const Color(0xFF2563EB));

    expect(
      TerraTypography.eyebrow(TerraPalette.dark.textMuted).fontFamily,
      TerraTypography.sansFamily,
    );
    expect(
      TerraTypography.monoLabel(TerraPalette.dark.textMuted).fontFamily,
      TerraTypography.sansFamily,
    );
    expect(
      TerraTypography.monoHero(TerraPalette.dark.textPrimary).fontFamily,
      TerraTypography.monoFamily,
    );
    expect(
      TerraTypography.monoValue(TerraPalette.dark.textPrimary).fontFamily,
      TerraTypography.monoFamily,
    );
    expect(
      TerraTypography.monoBody(TerraPalette.dark.textPrimary).fontFamily,
      TerraTypography.monoFamily,
    );
  });

  testWidgets(
    'TerraSlopeClinometer aman di semua kondisi, reduced-motion, dan layar sempit 360dp teks 1.30x',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final scenarios = <(DashboardCondition, RealtimeTelemetry?)>[
        (DashboardCondition.aman, telemetryFor(TerraStatus.aman)),
        (DashboardCondition.waspada, telemetryFor(TerraStatus.waspada)),
        (DashboardCondition.bahaya, telemetryFor(TerraStatus.bahaya)),
        (
          DashboardCondition.dataUsang,
          telemetryFor(
            TerraStatus.waspada,
            at: dashboardTestNow.subtract(const Duration(minutes: 2)),
          ),
        ),
        (DashboardCondition.koneksiTerputus, telemetryFor(TerraStatus.aman)),
        (DashboardCondition.menungguData, null),
      ];

      for (final theme in [AppTheme.dark, AppTheme.light]) {
        for (final (condition, telemetry) in scenarios) {
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: const Size(360, 760),
                disableAnimations: true,
                textScaler: clampTerraTextScaler(
                  const MediaQueryData(
                    size: Size(360, 760),
                    textScaler: TextScaler.linear(1.30),
                  ),
                ),
              ),
              child: MaterialApp(
                theme: theme,
                home: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: TerraSlopeClinometer(
                      condition: condition,
                      telemetry: telemetry,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(find.text('SUDUT LERENG'), findsOneWidget);
          expect(find.text('WASPADA >= 3,0°'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets(
    'MainShell membuka panduan izin latar satu kali bila overlay belum aktif',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final dashRepo = FakeDashboardRepository(
        telemetry: telemetryFor(TerraStatus.aman),
      );
      final histRepo = FakeHistoryRepository(initialEntries: const []);
      final bgGateway = _Issue19BgGateway(
        const BackgroundMonitorStatus(
          isSupported: true,
          isRunning: true,
          monitorEnabled: true,
          notificationsEnabled: true,
          overlayEnabled: false,
          fullScreenIntentEnabled: true,
          ignoringBatteryOptimizations: false,
          androidSdkInt: 34,
        ),
      );
      final promptStorage = InMemoryBackgroundSetupPromptStorage();
      addTearDown(() {
        dashRepo.dispose();
        histRepo.dispose();
        bgGateway.dispose();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider.overrideWithValue(dashRepo),
            historyRepositoryProvider.overrideWithValue(histRepo),
            clockProvider.overrideWithValue(() => dashboardTestNow),
            backgroundMonitorGatewayProvider.overrideWithValue(bgGateway),
            backgroundSetupPromptStorageProvider.overrideWithValue(promptStorage),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const MainShell(user: MockAuthRepository.mockUser),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      await tester.pumpAndSettle();

      expect(find.text('Siapkan Pop-Up Darurat Latar'), findsOneWidget);
      expect(find.text('Pop-Up di Atas Aplikasi'), findsOneWidget);
      expect(promptStorage.readHasPrompted(), isTrue);

      await tester.tap(find.text('Atur').first);
      await tester.pump();
      expect(bgGateway.overlaySettingsCalls, 1);

      await tester.tap(find.text('Nanti Saja'));
      await tester.pumpAndSettle();
      expect(find.text('Siapkan Pop-Up Darurat Latar'), findsNothing);
    },
  );

  testWidgets(
    'MainShell tidak membuka panduan izin lagi bila sudah pernah tampil atau saat BAHAYA aktif',
    (tester) async {
      final dashRepo = FakeDashboardRepository(
        telemetry: telemetryFor(TerraStatus.bahaya),
      );
      final histRepo = FakeHistoryRepository(initialEntries: const []);
      final bgGateway = _Issue19BgGateway(
        const BackgroundMonitorStatus(
          isSupported: true,
          isRunning: true,
          monitorEnabled: true,
          notificationsEnabled: true,
          overlayEnabled: false,
          fullScreenIntentEnabled: true,
          ignoringBatteryOptimizations: false,
          androidSdkInt: 34,
        ),
      );
      final promptStorage = InMemoryBackgroundSetupPromptStorage();
      addTearDown(() {
        dashRepo.dispose();
        histRepo.dispose();
        bgGateway.dispose();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider.overrideWithValue(dashRepo),
            historyRepositoryProvider.overrideWithValue(histRepo),
            clockProvider.overrideWithValue(() => dashboardTestNow),
            backgroundMonitorGatewayProvider.overrideWithValue(bgGateway),
            backgroundSetupPromptStorageProvider.overrideWithValue(promptStorage),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const MainShell(user: MockAuthRepository.mockUser),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(StatusAlarmDialog), findsOneWidget);
      expect(find.text('Siapkan Pop-Up Darurat Latar'), findsNothing);
      expect(promptStorage.readHasPrompted(), isFalse);
    },
  );

  testWidgets(
    'BackgroundOverlayTestAction memanggil uji 5 detik atau mengarahkan ke pengaturan izin overlay',
    (tester) async {
      final blockedGateway = _Issue19BgGateway(
        const BackgroundMonitorStatus(
          isSupported: true,
          isRunning: true,
          monitorEnabled: true,
          notificationsEnabled: true,
          overlayEnabled: false,
          fullScreenIntentEnabled: true,
          ignoringBatteryOptimizations: true,
          androidSdkInt: 34,
        ),
      );
      addTearDown(blockedGateway.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            backgroundMonitorGatewayProvider.overrideWithValue(blockedGateway),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: BackgroundOverlayTestAction(
                status: blockedGateway.initialStatus,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Tes Pop-Up Latar (5 dtk)'));
      await tester.pump();
      expect(blockedGateway.scheduleCalls, 0);
      expect(
        find.text('Aktifkan izin Pop-Up di Atas Aplikasi terlebih dahulu.'),
        findsOneWidget,
      );

      final readyGateway = _Issue19BgGateway(
        const BackgroundMonitorStatus(
          isSupported: true,
          isRunning: true,
          monitorEnabled: true,
          notificationsEnabled: true,
          overlayEnabled: true,
          fullScreenIntentEnabled: true,
          ignoringBatteryOptimizations: true,
          androidSdkInt: 34,
        ),
      );
      addTearDown(readyGateway.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            backgroundMonitorGatewayProvider.overrideWithValue(readyGateway),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: BackgroundOverlayTestAction(
                status: readyGateway.initialStatus,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Tes Pop-Up Latar (5 dtk)'));
      await tester.pump();
      expect(readyGateway.scheduleCalls, 1);
      expect(readyGateway.scheduledDelaySeconds, 5);
      expect(find.textContaining('Uji Pop-Up Aktif (5 dtk)'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      expect(find.text('Tes Pop-Up Latar (5 dtk)'), findsOneWidget);
    },
  );
}
