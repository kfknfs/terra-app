import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/presentation/dashboard_screen.dart';
import 'package:terra/features/dashboard/presentation/widgets/dashboard_header.dart';
import 'package:terra/features/dashboard/presentation/widgets/dashboard_hero.dart';
import 'package:terra/features/dashboard/presentation/widgets/dashboard_metric_grid.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/history/providers/history_providers.dart';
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
              expect(await _scrollUntilText(tester, 'Arti Status'), isTrue);
              expect(find.text('Coba sambungkan lagi'), findsNothing);
            } else if (scenario.isWaiting) {
              expect(await _scrollUntilText(tester, 'Status Koneksi'), isTrue);
              expect(await _scrollUntilText(tester, 'Arti Status'), isTrue);
              expect(find.text('Sensor Getaran'), findsNothing);
            } else {
              expect(
                await _scrollUntilText(tester, 'Sensor Kemiringan'),
                isTrue,
              );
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
}
