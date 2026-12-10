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
import 'package:terra/features/notifications/domain/alarm_sound_gateway.dart';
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
  int miuiAutostartCalls = 0;
  int miuiPopupCalls = 0;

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
  Future<void> repostCurrentAlert() async {}

  @override
  Future<void> clearLockScreenFlags() async {}

  @override
  Future<void> acknowledgeActiveDanger() async {}

  @override
  Future<void> acknowledgeActiveWarning() async {}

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

  @override
  Future<void> openMiuiAutostartSettings() async {
    miuiAutostartCalls++;
  }

  @override
  Future<void> openMiuiPopupPermissionSettings() async {
    miuiPopupCalls++;
  }

  @override
  Future<void> setMiuiPermissionConfirmed({
    required String key,
    required bool confirmed,
  }) async {
    if (key == 'autostart') {
      _status = _status.copyWith(miuiAutostartGranted: confirmed);
    } else if (key == 'popup') {
      _status = _status.copyWith(miuiPopupPermissionGranted: confirmed);
    }
  }

  @override
  Future<bool> scheduleTestOverlayAlarm({
    int delaySeconds = 5,
    String status = 'BAHAYA',
  }) async => true;

  @override
  Future<void> dismissEmergencyOverlay() async {}
}

void main() {
  testWidgets('bagian pemantauan latar menampilkan izin kurang, mengatur toggle, dan menghentikan service saat keluar', (tester) async {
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
          alarmSoundGatewayProvider.overrideWithValue(
            const NoopAlarmSoundGateway(),
          ),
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

    // Berpindah ke sub-tab Alarm & Izin.
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Alarm & Izin'), findsOneWidget);
    expect(find.text('Informasi'), findsOneWidget);
    await tester.tap(find.text('Alarm & Izin'));
    await tester.pumpAndSettle();

    expect(find.text('Suara Peringatan'), findsOneWidget);
    expect(find.text('Pemantauan Latar Belakang'), findsOneWidget);
    expect(find.text('Perlu Izin'), findsOneWidget);
    expect(find.text('Notifikasi Android'), findsOneWidget);
    expect(find.text('Pop-Up di Atas Aplikasi'), findsOneWidget);
    expect(find.text('Layar Penuh Darurat'), findsOneWidget);
    expect(find.text('Bebas Hemat Baterai'), findsOneWidget);

    await tester.ensureVisible(find.text('Atur').first);
    await tester.pump();
    await tester.tap(find.text('Atur').first);
    await tester.pump();
    expect(bgGateway.overlaySettingsCalls, 1);

    // Switch pertama adalah Suara Peringatan, switch kedua adalah Pemantauan Latar.
    final monitorSwitch = find.byType(Switch).at(1);
    await tester.ensureVisible(monitorSwitch);
    await tester.pump();
    await tester.tap(monitorSwitch);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(bgGateway.stopCalls, 1);
    expect(find.text('Nonaktif'), findsOneWidget);

    // Tombol Keluar memunculkan dialog konfirmasi dengan aksi spesifik.
    await tester.scrollUntilVisible(find.text('Keluar'), -200);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari TERRA?'), findsOneWidget);
    await tester.tap(find.text('Tetap Masuk'));
    await tester.pumpAndSettle();
    expect(bgGateway.stopCalls, 1);

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar Sekarang'));
    await tester.pumpAndSettle();
    expect(bgGateway.stopCalls, 2);
  });

  testWidgets('pembaruan aplikasi dan dossier modal bottom sheet berfungsi lengkap', (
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

    expect(
      find.textContaining(AppVersionMeta.displayVersion),
      findsAtLeastNWidgets(1),
    );

    await tester.scrollUntilVisible(find.text('Periksa Pembaruan'), 200);
    await tester.tap(find.text('Periksa Pembaruan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(find.text('Terbaru'), findsOneWidget);

    // Pindah ke sub-tab Informasi untuk memeriksa perangkat & dossier.
    await tester.tap(find.text('Informasi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('DHT22'), findsOneWidget);

    // Buka sheet Catatan Rilis dan perluas riwayat rilis.
    await tester.scrollUntilVisible(find.text('Catatan Rilis'), 200);
    await tester.tap(find.text('Catatan Rilis'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lihat riwayat rilis sebelumnya'));
    await tester.pump();
    await tester.tap(find.text('Lihat riwayat rilis sebelumnya'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('v1.0.0'));
    expect(find.text('v1.0.0'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();

    // Buka sheet Ambang Kalibrasi ML ESP32.
    await tester.scrollUntilVisible(
      find.text('Ambang Kalibrasi ML ESP32'),
      200,
    );
    await tester.tap(find.text('Ambang Kalibrasi ML ESP32'));
    await tester.pumpAndSettle();
    expect(find.textContaining('K-Means 1D'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();

    // Buka sheet Tim Pengembang.
    await tester.scrollUntilVisible(find.text('Tim Pengembang · IK-2B'), 200);
    await tester.tap(find.text('Tim Pengembang · IK-2B'));
    await tester.pumpAndSettle();
    expect(find.text('Jizdan Yuflikh R.'), findsOneWidget);
    expect(find.text('Haqqi Raya S.'), findsOneWidget);
    expect(find.text('Kafka Nafisa'), findsOneWidget);
    expect(find.text('Anisa Aulia'), findsOneWidget);
    expect(find.text('Nazriel Farras K.P.S'), findsOneWidget);
    expect(find.text('Raffael Deannova I.F'), findsOneWidget);
    expect(find.text('Hardware / Liaison'), findsOneWidget);
    expect(find.text('Flutter Mobile / Liaison'), findsOneWidget);
  });

  testWidgets(
    'tab Alarm & Izin menampilkan centang MIUI bertahap (1/2) tanpa overflow di 360dp',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = dashboardTestNow;
      final dashRepo = FakeDashboardRepository(
        telemetry: telemetryFor(TerraStatus.aman, at: now),
      );
      final authRepo = MockAuthRepository(
        initialUser: MockAuthRepository.mockUser,
      );
      final partialGateway = _TestBackgroundMonitorGateway(
        const BackgroundMonitorStatus(
          isSupported: true,
          isRunning: true,
          monitorEnabled: true,
          notificationsEnabled: true,
          overlayEnabled: true,
          fullScreenIntentEnabled: true,
          ignoringBatteryOptimizations: true,
          androidSdkInt: 31,
          isMiuiDevice: true,
          miuiAutostartGranted: true,
          miuiPopupPermissionGranted: false,
          miuiAutostartAutoDetected: true,
          miuiPopupAutoDetected: true,
        ),
      );

      addTearDown(() {
        dashRepo.dispose();
        authRepo.dispose();
        partialGateway.dispose();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider.overrideWithValue(dashRepo),
            authRepositoryProvider.overrideWithValue(authRepo),
            clockProvider.overrideWithValue(() => now),
            backgroundMonitorGatewayProvider.overrideWithValue(partialGateway),
            alarmSoundGatewayProvider.overrideWithValue(
              const NoopAlarmSoundGateway(),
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
      await tester.tap(find.text('Alarm & Izin'));
      await tester.pumpAndSettle();

      expect(find.text('Izin Tambahan Xiaomi / MIUI'), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);
      expect(find.text('Mulai Otomatis'), findsOneWidget);
      expect(find.text('Pop-Up & Layar Kunci'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsOneWidget);
      expect(find.text('Atur'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Atur'));
      await tester.pump();
      await tester.tap(find.text('Atur'));
      await tester.pump();
      expect(partialGateway.miuiPopupCalls, 1);
    },
  );

  testWidgets(
    'tab Alarm & Izin otomatis menyembunyikan kartu MIUI setelah kedua izin aktif (2/2)',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = dashboardTestNow;
      final dashRepo = FakeDashboardRepository(
        telemetry: telemetryFor(TerraStatus.aman, at: now),
      );
      final authRepo = MockAuthRepository(
        initialUser: MockAuthRepository.mockUser,
      );
      final completeGateway = _TestBackgroundMonitorGateway(
        const BackgroundMonitorStatus(
          isSupported: true,
          isRunning: true,
          monitorEnabled: true,
          notificationsEnabled: true,
          overlayEnabled: true,
          fullScreenIntentEnabled: true,
          ignoringBatteryOptimizations: true,
          androidSdkInt: 31,
          isMiuiDevice: true,
          miuiAutostartGranted: true,
          miuiPopupPermissionGranted: true,
          miuiAutostartAutoDetected: true,
          miuiPopupAutoDetected: true,
        ),
      );

      addTearDown(() {
        dashRepo.dispose();
        authRepo.dispose();
        completeGateway.dispose();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider.overrideWithValue(dashRepo),
            authRepositoryProvider.overrideWithValue(authRepo),
            clockProvider.overrideWithValue(() => now),
            backgroundMonitorGatewayProvider.overrideWithValue(completeGateway),
            alarmSoundGatewayProvider.overrideWithValue(
              const NoopAlarmSoundGateway(),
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
      await tester.tap(find.text('Alarm & Izin'));
      await tester.pumpAndSettle();

      expect(find.text('Izin Tambahan Xiaomi / MIUI'), findsNothing);
      expect(find.text('5/5 izin sistem aktif'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
