import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/features/about/presentation/about_screen.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/dashboard/domain/dashboard_condition.dart';
import 'package:terra/features/dashboard/domain/dashboard_view_state.dart';
import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_geo_math.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/presentation/dashboard_screen.dart';
import 'package:terra/features/dashboard/presentation/widgets/dashboard_location_card.dart';
import 'package:terra/features/dashboard/presentation/widgets/terra_location_map_sheet.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/dashboard/providers/location_providers.dart';
import 'package:terra/features/notifications/domain/background_monitor_gateway.dart';
import 'package:terra/features/notifications/presentation/background_readiness_widgets.dart';
import 'package:terra/features/notifications/providers/notification_providers.dart';

import '../../support/dashboard_fixtures.dart';
import '../../support/fake_dashboard_repository.dart';

class _RecordingBgGateway extends NoopBackgroundMonitorGateway {
  _RecordingBgGateway(BackgroundMonitorStatus status)
    : super(initialStatus: status);

  final List<(int, String)> scheduledTests = <(int, String)>[];

  @override
  Future<bool> scheduleTestOverlayAlarm({
    int delaySeconds = 5,
    String status = 'BAHAYA',
  }) async {
    scheduledTests.add((delaySeconds, status));
    return true;
  }
}

class _RecordingLocationGateway implements TerraLocationGateway {
  _RecordingLocationGateway();

  final LatLngPoint point = const LatLngPoint(-7.05480, 110.43320);
  int mapsOpenCalls = 0;

  @override
  Future<UserLocationState> readCurrentLocation({
    required bool requestPermission,
  }) async {
    return UserLocationState(
      status: UserLocationStatus.ready,
      point: point,
      accuracyMeters: 6.5,
      providerLabel: 'gps',
      updatedAt: dashboardTestNow,
    );
  }

  @override
  Future<bool> openExternalMaps({
    required double latitude,
    required double longitude,
    required String label,
  }) async {
    mapsOpenCalls++;
    return true;
  }
}

void main() {
  test('TerraGeoMath menghitung Haversine, arah kompas, format jarak, dan proyeksi Mercator akurat', () {
    const user = LatLngPoint(-7.05480, 110.43320);
    const node = LatLngPoint(-7.05210, 110.43550);

    final dist = TerraGeoMath.haversineMeters(user, node);
    expect(dist, greaterThan(350));
    expect(dist, lessThan(430));

    final bearing = TerraGeoMath.bearingDegrees(user, node);
    expect(TerraGeoMath.compassDirectionId(bearing), 'Timur Laut');

    expect(TerraGeoMath.formatDistance(393.4), '393 m');
    expect(TerraGeoMath.formatDistance(1450), '1,45 km');
    expect(TerraGeoMath.formatCoordPair(-7.0521, 110.4355), '-7,05210, 110,43550');

    final (wx, wy) = TerraGeoMath.latLngToWorldPx(node, 15.0);
    final back = TerraGeoMath.worldPxToLatLng(wx, wy, 15.0);
    expect(back.latitude, closeTo(node.latitude, 1e-5));
    expect(back.longitude, closeTo(node.longitude, 1e-5));
  });

  test('RealtimeTelemetry.fromMap membaca gps_lat/gps_lng/gps_sats dan menolak (0, 0)', () {
    final valid = RealtimeTelemetry.fromMap(<Object?, Object?>{
      'status': 'WASPADA',
      'gps_lat': -7.05210,
      'gps_lng': 110.43550,
      'gps_sats': 9,
      'gps_valid': true,
      'timestamp': 1796883569384,
    });
    expect(valid.hasValidGps, isTrue);
    expect(valid.gpsSats, 9);

    final zeroGps = RealtimeTelemetry.fromMap(<Object?, Object?>{
      'status': 'AMAN',
      'gps_lat': 0.0,
      'gps_lng': 0.0,
      'timestamp': 1796883569384,
    });
    expect(zeroGps.hasValidGps, isFalse);

    final missingGps = RealtimeTelemetry.fromMap(<Object?, Object?>{
      'status': 'AMAN',
      'timestamp': 1796883569384,
    });
    expect(missingGps.hasValidGps, isFalse);
  });

  testWidgets('DashboardLocationCard merender GPS ESP32, jarak, dan membuka modal peta di 360dp', (tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final locGateway = _RecordingLocationGateway();
    final telemetry = RealtimeTelemetry(
      status: TerraStatus.waspada,
      roll: 8.4,
      pitch: -2.1,
      moisture: 64.5,
      vibrationDelta: 0.16,
      gpsLat: -7.05210,
      gpsLng: 110.43550,
      gpsSats: 8,
      gpsValid: true,
      timestamp: dashboardTestNow.millisecondsSinceEpoch,
    );
    final dashRepo = FakeDashboardRepository(telemetry: telemetry);
    addTearDown(dashRepo.dispose);

    final viewState = DashboardViewState(
      condition: DashboardCondition.waspada,
      connected: true,
      telemetry: telemetry,
      serverNow: dashboardTestNow,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(dashRepo),
          clockProvider.overrideWithValue(() => dashboardTestNow),
          terraLocationGatewayProvider.overrideWithValue(locGateway),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: DashboardLocationCard(state: viewState),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lokasi Rangkaian'), findsOneWidget);
    expect(find.text('GPS · 8 sat'), findsOneWidget);
    expect(find.text('-7,05210, 110,43550'), findsOneWidget);
    expect(find.textContaining('Timur Laut'), findsOneWidget);
    expect(find.text('Buka Peta'), findsOneWidget);
    expect(find.text('Arah Maps'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Arah Maps'));
    await tester.pump();
    expect(locGateway.mapsOpenCalls, 1);

    await tester.tap(find.text('Buka Peta'));
    await tester.pumpAndSettle();
    expect(find.byType(TerraLocationMapSheet), findsOneWidget);
    expect(find.text('Peta Lokasi Rangkaian'), findsOneWidget);
    expect(find.text('Google Maps'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('BackgroundOverlayTestAction menjadwalkan uji WASPADA dan BAHAYA secara terpisah', (tester) async {
    final bgGateway = _RecordingBgGateway(
      const BackgroundMonitorStatus(
        isSupported: true,
        isRunning: true,
        monitorEnabled: true,
        notificationsEnabled: true,
        overlayEnabled: true,
        fullScreenIntentEnabled: true,
        ignoringBatteryOptimizations: true,
        androidSdkInt: 31,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          backgroundMonitorGatewayProvider.overrideWithValue(bgGateway),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: BackgroundOverlayTestAction(
                status: bgGateway.initialStatus,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Tes Pop-Up Latar (5 dtk)'), findsOneWidget);
    expect(find.text('Tes Pop-Up WASPADA (5 dtk)'), findsOneWidget);

    await tester.tap(find.text('Tes Pop-Up WASPADA (5 dtk)'));
    await tester.pump();
    expect(bgGateway.scheduledTests, const [(5, 'WASPADA')]);
    expect(find.textContaining('Uji WASPADA Aktif (5 dtk)'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Tes Pop-Up WASPADA (5 dtk)'), findsOneWidget);
  });

  testWidgets('pengaturan Peta Lokasi di Beranda menyembunyikan kartu peta dan tersimpan', (tester) async {
    final storage = InMemoryDashboardLocationCardStorage();
    final telemetry = telemetryFor(TerraStatus.aman, at: dashboardTestNow);
    final dashRepo = FakeDashboardRepository(telemetry: telemetry);
    addTearDown(dashRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(dashRepo),
          clockProvider.overrideWithValue(() => dashboardTestNow),
          terraLocationGatewayProvider.overrideWithValue(_RecordingLocationGateway()),
          dashboardLocationCardStorageProvider.overrideWithValue(storage),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: DefaultTabController(
            length: 2,
            child: Scaffold(
              body: TabBarView(
                children: [
                  const DashboardScreen(user: MockAuthRepository.mockUser),
                  const AboutScreen(user: MockAuthRepository.mockUser),
                ],
              ),
              bottomNavigationBar: const TabBar(
                tabs: [Tab(text: 'TabBeranda'), Tab(text: 'TabTentang')],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      find.byType(DashboardLocationCard, skipOffstage: false),
      findsOneWidget,
    );
    expect(storage.read(), isTrue);

    await tester.tap(find.text('TabTentang'));
    await tester.pumpAndSettle();

    expect(find.text('Peta Lokasi di Beranda'), findsOneWidget);
    expect(find.text('Tampil'), findsOneWidget);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();

    expect(find.text('Sembunyi'), findsOneWidget);
    expect(storage.read(), isFalse);

    await tester.tap(find.text('TabBeranda'));
    await tester.pumpAndSettle();

    expect(
      find.byType(DashboardLocationCard, skipOffstage: false),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
