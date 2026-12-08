import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/features/about/domain/app_changelog.dart';
import 'package:terra/features/about/presentation/about_screen.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/auth/providers/auth_providers.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/notifications/domain/background_monitor_gateway.dart';
import 'package:terra/features/notifications/providers/notification_providers.dart';
import 'package:terra/features/updater/domain/app_update_gateway.dart';
import 'package:terra/features/updater/providers/app_update_providers.dart';

import '../../support/dashboard_fixtures.dart';
import '../../support/fake_dashboard_repository.dart';

class _TestBackgroundMonitorGateway implements BackgroundMonitorGateway {
  _TestBackgroundMonitorGateway(this._status);

  BackgroundMonitorStatus _status;
  final StreamController<Map<String, Object?>> _alarms =
      StreamController<Map<String, Object?>>.broadcast();

  int startCalls = 0;
  int stopCalls = 0;
  int overlaySettingsCalls = 0;
  int fullScreenSettingsCalls = 0;
  int batterySettingsCalls = 0;
  int notificationSettingsCalls = 0;

  @override
  BackgroundMonitorStatus get initialStatus => _status;

  @override
  bool get isMonitoringActiveSync => _status.isRunning;

  @override
  Stream<Map<String, Object?>> get onEmergencyAlarm => _alarms.stream;

  void dispose() {
    unawaited(_alarms.close());
  }

  @override
  Future<bool> startMonitoring({bool? enable}) async {
    startCalls++;
    _status = _status.copyWith(
      isRunning: true,
      monitorEnabled: enable ?? _status.monitorEnabled,
    );
    return true;
  }

  @override
  Future<void> stopMonitoring({bool persistDisable = false}) async {
    stopCalls++;
    _status = _status.copyWith(
      isRunning: false,
      monitorEnabled: persistDisable ? false : _status.monitorEnabled,
    );
  }

  @override
  Future<BackgroundMonitorStatus> getStatus() async => _status;

  @override
  Future<Map<String, Object?>?> consumePendingEmergencyAlarm() async => null;

  @override
  Future<void> clearLockScreenFlags() async {}

  @override
  Future<void> openOverlaySettings() async {
    overlaySettingsCalls++;
  }

  @override
  Future<void> openFullScreenIntentSettings() async {
    fullScreenSettingsCalls++;
  }

  @override
  Future<void> openBatteryOptimizationSettings() async {
    batterySettingsCalls++;
  }

  @override
  Future<void> openNotificationSettings() async {
    notificationSettingsCalls++;
  }
}

void main() {
  testWidgets('kartu pemantauan latar menampilkan izin, mengatur toggle, dan menghentikan service saat keluar', (tester) async {
    final now = dashboardTestNow;
    final dashRepo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman, at: now),
    );
    final authRepo = MockAuthRepository(initialUser: MockAuthRepository.mockUser);
    final bgGateway = _TestBackgroundMonitorGateway(
      const BackgroundMonitorStatus(
        isSupported: true,
        isRunning: true,
        monitorEnabled: true,
        notificationsEnabled: true,
        overlayEnabled: false,
        fullScreenIntentEnabled: false,
        ignoringBatteryOptimizations: false,
        androidSdkInt: 34,
      ),
    );

    addTearDown(() {
      dashRepo.dispose();
      authRepo.dispose();
      bgGateway.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(dashRepo),
          authRepositoryProvider.overrideWithValue(authRepo),
          clockProvider.overrideWithValue(() => now),
          backgroundMonitorGatewayProvider.overrideWithValue(bgGateway),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(
            body: AboutScreen(user: MockAuthRepository.mockUser),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));

    await tester.scrollUntilVisible(find.text('Pemantauan Latar Belakang'), 300);
    await tester.pump();

    expect(find.text('Pemantauan Latar Belakang'), findsOneWidget);
    expect(find.text('Perlu Izin'), findsOneWidget);
    expect(find.text('Notifikasi Android'), findsOneWidget);
    expect(find.text('Pop-Up di Atas Aplikasi'), findsOneWidget);
    expect(find.text('Layar Penuh Darurat'), findsOneWidget);
    expect(find.text('Bebas Hemat Baterai'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Atur').first, 250);
    await tester.ensureVisible(find.text('Atur').first);
    await tester.pump();
    await tester.tap(find.text('Atur').first);
    await tester.pump();
    expect(bgGateway.overlaySettingsCalls, 1);

    await tester.scrollUntilVisible(find.byType(Switch), -150);
    await tester.ensureVisible(find.byType(Switch));
    await tester.pump();
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(bgGateway.stopCalls, 1);
    expect(find.text('Nonaktif'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Keluar'), 300);
    await tester.ensureVisible(find.text('Keluar'));
    await tester.pump();
    await tester.tap(find.text('Keluar'));
    await tester.pump();
    expect(bgGateway.stopCalls, 2);
  });

  testWidgets('kartu pembaruan aplikasi, changelog, dan tim pengembang berfungsi lengkap', (
    tester,
  ) async {
    final now = dashboardTestNow;
    final dashRepo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman, at: now),
    );
    final authRepo = MockAuthRepository(initialUser: MockAuthRepository.mockUser);
    addTearDown(() {
      dashRepo.dispose();
      authRepo.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(dashRepo),
          authRepositoryProvider.overrideWithValue(authRepo),
          clockProvider.overrideWithValue(() => now),
          appUpdateGatewayProvider.overrideWithValue(
            const MockAppUpdateGateway(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: AboutScreen(user: MockAuthRepository.mockUser),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));

    expect(find.text(AppVersionMeta.displayVersion), findsAtLeastNWidgets(1));

    await tester.scrollUntilVisible(find.text('Periksa Pembaruan'), 300);
    await tester.ensureVisible(find.text('Periksa Pembaruan'));
    await tester.pump();
    await tester.tap(find.text('Periksa Pembaruan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(find.text('Terbaru'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Catatan Rilis'), 300);
    expect(find.text('Catatan Rilis'), findsOneWidget);
    await tester.ensureVisible(find.text('Lihat riwayat rilis sebelumnya'));
    await tester.pump();
    await tester.tap(find.text('Lihat riwayat rilis sebelumnya'));
    await tester.pump();
    expect(find.text('v1.0.0'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Ambang Kalibrasi ML ESP32'),
      300,
    );
    expect(find.text('Ambang Kalibrasi ML ESP32'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Tim Pengembang · IK-2B'), 300);
    expect(find.text('Tim Pengembang · IK-2B'), findsOneWidget);
  });
}
