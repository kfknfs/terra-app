import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/core/theme/terra_palette.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/presentation/dashboard_screen.dart';
import 'package:terra/features/dashboard/presentation/widgets/dashboard_air_card.dart';
import 'package:terra/features/dashboard/presentation/widgets/dashboard_connection_card.dart';
import 'package:terra/features/dashboard/presentation/widgets/dashboard_header.dart';
import 'package:terra/features/dashboard/presentation/widgets/dashboard_hero.dart';
import 'package:terra/features/dashboard/presentation/widgets/dashboard_metric_grid.dart';
import 'package:terra/features/dashboard/presentation/widgets/dashboard_moisture_card.dart';
import 'package:terra/features/dashboard/presentation/widgets/dashboard_tilt_card.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/history/providers/history_providers.dart';
import 'package:terra/features/notifications/domain/alarm_sound_gateway.dart';
import 'package:terra/features/notifications/providers/notification_providers.dart';
import 'package:terra/features/notifications/providers/warning_sound_provider.dart';
import 'package:terra/features/shell/presentation/main_shell.dart';

import '../../support/dashboard_fixtures.dart';
import '../../support/fake_dashboard_repository.dart';
import '../../support/fake_history_repository.dart';

final _user = MockAuthRepository.mockUser;

Widget _dashboardApp({
  required FakeDashboardRepository repository,
  required ThemeData theme,
}) {
  return ProviderScope(
    overrides: [
      dashboardRepositoryProvider.overrideWithValue(repository),
      clockProvider.overrideWithValue(() => dashboardTestNow),
    ],
    child: MaterialApp(
      theme: theme,
      home: Scaffold(body: DashboardScreen(user: _user)),
    ),
  );
}

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Dashboard menyalakan Timer.periodic; pumpAndSettle tidak akan pernah
/// selesai. Pump bertahap ini cukup untuk mengantar stream dan frame awal.
Future<void> _pumpDashboard(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 30));
  await tester.pump(const Duration(milliseconds: 30));
}

Future<bool> _scrollUntilText(WidgetTester tester, String text) async {
  for (var i = 0; i < 16; i++) {
    if (find.text(text).evaluate().isNotEmpty) {
      return true;
    }
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -320));
    await tester.pump(const Duration(milliseconds: 16));
  }
  return find.text(text).evaluate().isNotEmpty;
}

Future<void> _scrollToBottom(WidgetTester tester) async {
  for (var i = 0; i < 16; i++) {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -320));
    await tester.pump(const Duration(milliseconds: 16));
  }
}

class _Scenario {
  const _Scenario({
    required this.name,
    required this.telemetry,
    required this.connected,
    required this.heroTitle,
    required this.pillLabel,
    required this.rollValue,
    this.isLive = false,
    this.isWaiting = false,
    this.isOffline = false,
  });

  final String name;
  final RealtimeTelemetry? telemetry;
  final bool connected;
  final String heroTitle;
  final String pillLabel;
  final String rollValue;
  final bool isLive;
  final bool isWaiting;
  final bool isOffline;
}

List<_Scenario> _scenarios() {
  return [
    _Scenario(
      name: 'aman',
      telemetry: telemetryFor(TerraStatus.aman),
      connected: true,
      heroTitle: 'AMAN',
      pillLabel: 'Live',
      rollValue: '-2,3°',
      isLive: true,
    ),
    _Scenario(
      name: 'waspada',
      telemetry: telemetryFor(TerraStatus.waspada),
      connected: true,
      heroTitle: 'WASPADA',
      pillLabel: 'Live',
      rollValue: '8,4°',
      isLive: true,
    ),
    _Scenario(
      name: 'bahaya',
      telemetry: telemetryFor(TerraStatus.bahaya),
      connected: true,
      heroTitle: 'BAHAYA',
      pillLabel: 'Live',
      rollValue: '14,2°',
      isLive: true,
    ),
    _Scenario(
      name: 'dataUsang',
      telemetry: telemetryFor(
        TerraStatus.waspada,
        at: dashboardTestNow.subtract(const Duration(minutes: 3)),
      ),
      connected: true,
      heroTitle: 'DATA USANG',
      pillLabel: 'Usang',
      rollValue: '8,4°',
    ),
    _Scenario(
      name: 'koneksiTerputus',
      telemetry: telemetryFor(
        TerraStatus.waspada,
        at: dashboardTestNow.subtract(const Duration(minutes: 3)),
      ),
      connected: false,
      heroTitle: 'KONEKSI TERPUTUS',
      pillLabel: 'Offline',
      rollValue: '8,4°',
      isOffline: true,
    ),
    _Scenario(
      name: 'menungguData',
      telemetry: null,
      connected: true,
      heroTitle: 'MENUNGGU DATA',
      pillLabel: 'Menunggu',
      rollValue: '-',
      isWaiting: true,
    ),
  ];
}

void main() {
  final themes = {'gelap': AppTheme.dark, 'terang': AppTheme.light};
  const sizes = [Size(360, 640), Size(412, 915)];

  for (final theme in themes.entries) {
    for (final size in sizes) {
      for (final scenario in _scenarios()) {
        testWidgets(
          '${scenario.name} tema ${theme.key} ${size.width.toInt()}x${size.height.toInt()}',
          (tester) async {
            _setSize(tester, size);
            final repository = FakeDashboardRepository(
              telemetry: scenario.telemetry,
              connected: scenario.connected,
            );
            addTearDown(repository.dispose);

            await tester.pumpWidget(
              _dashboardApp(repository: repository, theme: theme.value),
            );
            await _pumpDashboard(tester);

            expect(find.byType(DashboardHeader), findsOneWidget);
            expect(
              find.descendant(
                of: find.byType(DashboardHeader),
                matching: find.text('TERRA'),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: find.byType(DashboardHero),
                matching: find.text(scenario.heroTitle),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: find.byType(DashboardHeader),
                matching: find.text(scenario.pillLabel),
              ),
              findsOneWidget,
            );

            if (scenario.isOffline) {
              expect(find.text('Coba sambungkan lagi'), findsOneWidget);
            }

            if (find.byType(DashboardMetricGrid).evaluate().isEmpty) {
              await tester.drag(
                find.byType(Scrollable).first,
                const Offset(0, -240),
              );
              await tester.pump(const Duration(milliseconds: 16));
            }
            final grid = find.byType(DashboardMetricGrid);
            expect(grid, findsOneWidget);
            if (scenario.isWaiting) {
              expect(
                find.descendant(of: grid, matching: find.text('-')),
                findsNWidgets(4),
              );
              expect(
                find.descendant(of: grid, matching: find.text('MENUNGGU')),
                findsNWidgets(4),
              );
            } else {
              expect(
                find.descendant(
                  of: grid,
                  matching: find.text(scenario.rollValue),
                ),
                findsOneWidget,
              );
            }

            if (scenario.isLive) {
              expect(await _scrollUntilText(tester, 'Sensor Getaran'), isTrue);
              expect(await _scrollUntilText(tester, 'Kondisi Udara'), isTrue);
              expect(await _scrollUntilText(tester, 'Arti Status'), isTrue);
              expect(find.text('Coba sambungkan lagi'), findsNothing);
            } else if (scenario.isWaiting) {
              expect(await _scrollUntilText(tester, 'Status Koneksi'), isTrue);
              expect(await _scrollUntilText(tester, 'Arti Status'), isTrue);
              expect(find.text('Sensor Getaran'), findsNothing);
              expect(find.text('Kondisi Udara'), findsNothing);
            } else {
              expect(
                await _scrollUntilText(tester, 'Sensor Kemiringan'),
                isTrue,
              );
              expect(await _scrollUntilText(tester, 'Kondisi Udara'), isTrue);
              await _scrollToBottom(tester);
              expect(find.text('Arti Status'), findsNothing);
              expect(find.text('Sensor Getaran'), findsNothing);
            }
          },
        );
      }
    }
  }

  testWidgets('tombol coba sambungkan lagi memanggil retry', (tester) async {
    _setSize(tester, const Size(360, 640));
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(
        TerraStatus.waspada,
        at: dashboardTestNow.subtract(const Duration(minutes: 2)),
      ),
      connected: false,
    );
    addTearDown(repository.dispose);

    await tester.pumpWidget(
      _dashboardApp(repository: repository, theme: AppTheme.dark),
    );
    await _pumpDashboard(tester);

    await tester.tap(find.text('Coba sambungkan lagi'));
    await tester.pump();
    expect(repository.retryCount, 1);
  });

  testWidgets('navigasi bawah berpindah ke Riwayat dan Tentang', (
    tester,
  ) async {
    _setSize(tester, const Size(412, 915));
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman),
    );
    final historyRepository = FakeHistoryRepository(initialEntries: const []);
    addTearDown(repository.dispose);
    addTearDown(historyRepository.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(repository),
          historyRepositoryProvider.overrideWithValue(historyRepository),
          clockProvider.overrideWithValue(() => dashboardTestNow),
          alarmSoundGatewayProvider.overrideWithValue(
            const NoopAlarmSoundGateway(),
          ),
          warningSoundStorageProvider.overrideWithValue(
            InMemoryWarningSoundStorage(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: MainShell(user: _user),
        ),
      ),
    );
    await _pumpDashboard(tester);

    await tester.tap(find.text('Riwayat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(find.text('Riwayat Status'), findsOneWidget);

    await tester.tap(find.text('Tentang'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(find.text('Tracking Earth Risk & Real-time Alert'), findsOneWidget);
    expect(find.text('Tampilan'), findsOneWidget);
  });

  testWidgets('AMAN tanpa led_blue tetap menampilkan LED Biru dengan titik biru', (
    tester,
  ) async {
    _setSize(tester, const Size(360, 640));
    final repository = FakeDashboardRepository(
      telemetry: RealtimeTelemetry(
        status: TerraStatus.aman,
        roll: -2.3,
        pitch: 12.6,
        moisture: 45.2,
        vibrationDelta: 0.02,
        buzzerActive: 0,
        timestamp: dashboardTestNow.millisecondsSinceEpoch,
      ),
    );
    addTearDown(repository.dispose);

    await tester.pumpWidget(
      _dashboardApp(repository: repository, theme: AppTheme.dark),
    );
    await _pumpDashboard(tester);

    expect(find.text('LED Biru'), findsOneWidget);
    final chipRow = find.ancestor(
      of: find.text('LED Biru'),
      matching: find.byType(Row),
    );
    final dot = tester.widget<Container>(
      find.descendant(of: chipRow.first, matching: find.byType(Container)).first,
    );
    final decoration = dot.decoration! as BoxDecoration;
    expect(decoration.color, TerraPalette.dark.accent);
  });

  testWidgets('Sensor Kemiringan memakai ADXL345 tunggal tanpa MPU-6050 atau rata-rata', (
    tester,
  ) async {
    _setSize(tester, const Size(360, 640));
    final repository = FakeDashboardRepository(
      telemetry: RealtimeTelemetry(
        status: TerraStatus.bahaya,
        roll: -14.2,
        pitch: 8.5,
        moisture: 83.1,
        vibrationDelta: 0.46,
        ledRed: 1,
        buzzerActive: 1,
        timestamp: dashboardTestNow.millisecondsSinceEpoch,
      ),
    );
    addTearDown(repository.dispose);

    await tester.pumpWidget(
      _dashboardApp(repository: repository, theme: AppTheme.dark),
    );
    await _pumpDashboard(tester);

    expect(await _scrollUntilText(tester, 'Sensor Kemiringan'), isTrue);
    final tiltCard = find.byType(DashboardTiltCard);
    expect(tiltCard, findsOneWidget);
    expect(
      find.descendant(of: tiltCard, matching: find.text('-14,2°')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tiltCard, matching: find.text('8,5°')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tiltCard, matching: find.text('14,2°')),
      findsOneWidget,
    );
    expect(find.textContaining('MPU-6050'), findsNothing);
    expect(find.textContaining('rata-rata'), findsNothing);
  });

  testWidgets('data usang memakai label Kadar air tanah terakhir', (
    tester,
  ) async {
    _setSize(tester, const Size(360, 640));
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(
        TerraStatus.waspada,
        at: dashboardTestNow.subtract(const Duration(minutes: 3)),
      ),
    );
    addTearDown(repository.dispose);

    await tester.pumpWidget(
      _dashboardApp(repository: repository, theme: AppTheme.dark),
    );
    await _pumpDashboard(tester);

    expect(await _scrollUntilText(tester, 'Kadar air tanah terakhir'), isTrue);
    expect(find.text('Kadar air tanah'), findsNothing);
  });

  testWidgets('koneksi terputus tanpa data tersimpan tidak menampilkan (-)', (
    tester,
  ) async {
    _setSize(tester, const Size(360, 640));
    final repository = FakeDashboardRepository(
      telemetry: null,
      connected: false,
    );
    addTearDown(repository.dispose);

    await tester.pumpWidget(
      _dashboardApp(repository: repository, theme: AppTheme.dark),
    );
    await _pumpDashboard(tester);

    expect(find.textContaining('belum ada data tersimpan'), findsOneWidget);
    expect(find.textContaining('(-)'), findsNothing);
  });

  testWidgets('menunggu data menampilkan ADXL345 pada Status Koneksi tanpa MPU-6050', (
    tester,
  ) async {
    _setSize(tester, const Size(360, 640));
    final repository = FakeDashboardRepository(telemetry: null);
    addTearDown(repository.dispose);

    await tester.pumpWidget(
      _dashboardApp(repository: repository, theme: AppTheme.dark),
    );
    await _pumpDashboard(tester);

    expect(await _scrollUntilText(tester, 'Status Koneksi'), isTrue);
    final connCard = find.byType(DashboardConnectionCard);
    expect(connCard, findsOneWidget);
    expect(
      find.descendant(
        of: connCard,
        matching: find.text('ADXL345 (kemiringan)'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('MPU-6050'), findsNothing);
  });

  testWidgets('Kondisi Udara menampilkan suhu dan kelembapan udara DHT22', (
    tester,
  ) async {
    for (final theme in [AppTheme.dark, AppTheme.light]) {
      _setSize(tester, const Size(360, 640));
      final repository = FakeDashboardRepository(
        telemetry: telemetryFor(TerraStatus.aman),
      );
      addTearDown(repository.dispose);

      await tester.pumpWidget(
        _dashboardApp(repository: repository, theme: theme),
      );
      await _pumpDashboard(tester);

      expect(await _scrollUntilText(tester, 'Kondisi Udara'), isTrue);
      final airCard = find.byType(DashboardAirCard);
      expect(airCard, findsOneWidget);
      expect(
        find.descendant(of: airCard, matching: find.text('DHT22')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: airCard, matching: find.text('28,4°C')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: airCard, matching: find.text('71% RH')),
        findsOneWidget,
      );
    }

    _setSize(tester, const Size(360, 640));
    final nullAirRepo = FakeDashboardRepository(
      telemetry: RealtimeTelemetry(
        status: TerraStatus.aman,
        roll: -2.3,
        pitch: 12.6,
        moisture: 45.2,
        vibrationDelta: 0.02,
        timestamp: dashboardTestNow.millisecondsSinceEpoch,
      ),
    );
    addTearDown(nullAirRepo.dispose);

    await tester.pumpWidget(
      _dashboardApp(repository: nullAirRepo, theme: AppTheme.dark),
    );
    await _pumpDashboard(tester);

    expect(await _scrollUntilText(tester, 'Kondisi Udara'), isTrue);
    final airCard = find.byType(DashboardAirCard);
    expect(find.descendant(of: airCard, matching: find.text('-')), findsNWidgets(2));
  });

  testWidgets('DashboardTiltCard, DashboardMoistureCard, dan DashboardHero menyinkronkan field baru ESP32 dan aman saat null atau FAULT', (
    tester,
  ) async {
    for (final theme in [AppTheme.dark, AppTheme.light]) {
      _setSize(tester, const Size(360, 640));
      final repo = FakeDashboardRepository(
        telemetry: telemetryFor(TerraStatus.bahaya),
      );
      addTearDown(repo.dispose);

      await tester.pumpWidget(_dashboardApp(repository: repo, theme: theme));
      await _pumpDashboard(tester);

      expect(await _scrollUntilText(tester, 'Sensor Kemiringan'), isTrue);
      final tiltCard = find.byType(DashboardTiltCard);
      expect(
        find.descendant(of: tiltCard, matching: find.text('Sudut 3D: 18,4°')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: tiltCard,
          matching: find.text('Median 2 dtk: 17,9°'),
        ),
        findsOneWidget,
      );

      expect(
        await _scrollUntilText(tester, 'Sensor Kelembapan Tanah'),
        isTrue,
      );
      final moistureCard = find.byType(DashboardMoistureCard);
      expect(
        find.descendant(of: moistureCard, matching: find.text('Zona: Basah')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }

    _setSize(tester, const Size(360, 640));
    final legacyRepo = FakeDashboardRepository(
      telemetry: RealtimeTelemetry.fromMap({
        'status': 'AMAN',
        'roll': -2.3,
        'pitch': 12.6,
        'moisture': 45.2,
        'vibration_delta': 0.02,
        'timestamp': dashboardTestNow.millisecondsSinceEpoch,
      }),
    );
    addTearDown(legacyRepo.dispose);

    await tester.pumpWidget(
      _dashboardApp(repository: legacyRepo, theme: AppTheme.dark),
    );
    await _pumpDashboard(tester);

    expect(await _scrollUntilText(tester, 'Sensor Kemiringan'), isTrue);
    expect(find.textContaining('Sudut 3D'), findsNothing);
    expect(find.textContaining('Median 2 dtk'), findsNothing);
    expect(
      await _scrollUntilText(tester, 'Sensor Kelembapan Tanah'),
      isTrue,
    );
    expect(find.textContaining('Zona:'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    _setSize(tester, const Size(360, 640));
    final faultRepo = FakeDashboardRepository(
      telemetry: RealtimeTelemetry.fromMap({
        'status': 'FAULT',
        'sensor_fault': true,
        'timestamp': dashboardTestNow.millisecondsSinceEpoch,
      }),
    );
    addTearDown(faultRepo.dispose);

    await tester.pumpWidget(
      _dashboardApp(repository: faultRepo, theme: AppTheme.dark),
    );
    await _pumpDashboard(tester);

    expect(find.text('MENUNGGU DATA'), findsOneWidget);
    expect(find.text('Sensor: gangguan'), findsOneWidget);
    expect(
      find.textContaining('Gangguan sensor pada node'),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(DashboardHero), matching: find.text('AMAN')),
      findsNothing,
    );
  });
}
