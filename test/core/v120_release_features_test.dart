import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/app.dart';
import 'package:terra/core/bootstrap/app_bootstrap.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/core/widgets/terra_skeleton.dart';
import 'package:terra/features/about/domain/app_changelog.dart';
import 'package:terra/features/about/presentation/about_screen.dart';
import 'package:terra/features/ai_agent/domain/ai_draft_storage.dart';
import 'package:terra/features/ai_agent/presentation/ai_agent_screen.dart';
import 'package:terra/features/ai_agent/providers/ai_agent_providers.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/auth/providers/auth_providers.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/presentation/dashboard_screen.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/history/data/history_export_gateway.dart';
import 'package:terra/features/history/domain/history_csv_exporter.dart';
import 'package:terra/features/history/domain/history_entry.dart';
import 'package:terra/features/history/presentation/history_screen.dart';
import 'package:terra/features/history/providers/history_providers.dart';
import 'package:terra/features/shell/presentation/main_shell.dart';

import '../support/dashboard_fixtures.dart';
import '../support/fake_dashboard_repository.dart';
import '../support/fake_history_repository.dart';

class _FakeHistoryExportGateway implements HistoryExportGateway {
  int callCount = 0;
  String? lastFileName;
  String? lastCsvContent;
  String? lastSubject;

  @override
  Future<HistoryExportOutcome> exportCsv({
    required String fileName,
    required String csvContent,
    required String subject,
  }) async {
    callCount++;
    lastFileName = fileName;
    lastCsvContent = csvContent;
    lastSubject = subject;
    return HistoryExportOutcome.shared;
  }
}

void main() {
  test('buildHistoryCsv dan buildHistoryCsvFileName menghasilkan CSV RFC 4180 valid', () {
    final ts = DateTime(2026, 11, 20, 14, 32, 7);
    expect(buildHistoryCsvFileName(ts), 'terra_riwayat_20261120_143207.csv');

    final csv = buildHistoryCsv([
      HistoryEntry(
        id: 'h1',
        statusLama: TerraStatus.waspada,
        statusBaru: TerraStatus.bahaya,
        roll: -2.3,
        pitch: 16.4,
        moisture: 74.5,
        vibrationDelta: 0.42,
        timestamp: ts.millisecondsSinceEpoch,
      ),
      const HistoryEntry(
        id: 'h2',
        statusBaru: TerraStatus.aman,
      ),
    ]);

    expect(csv.startsWith('\uFEFFNo,Waktu,Status Sebelumnya,Status Baru,Transisi,'), isTrue);
    final lines = csv.trim().split('\r\n');
    expect(lines, hasLength(3));
    expect(lines[1], contains('2026-11-20 14:32:07,WASPADA,BAHAYA,Berubah dari WASPADA,-2.3,16.4,74.5,0.42'));
    expect(lines[2], '2,-,-,AMAN,Pemantauan dimulai,-,-,-,-');
  });

  testWidgets('TerraSplashGate menjalankan bootstrap paralel lalu transisi ke AuthGate setelah minDuration', (
    tester,
  ) async {
    final gate = Completer<AppBootstrapResult>();
    final dashRepo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman),
    );
    final histRepo = FakeHistoryRepository(initialEntries: const []);
    final authRepo = MockAuthRepository(initialUser: null);
    addTearDown(() {
      dashRepo.dispose();
      histRepo.dispose();
      authRepo.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(dashRepo),
          historyRepositoryProvider.overrideWithValue(histRepo),
          authRepositoryProvider.overrideWithValue(authRepo),
          clockProvider.overrideWithValue(() => dashboardTestNow),
          aiDraftStorageProvider.overrideWithValue(InMemoryAiDraftStorage()),
        ],
        child: TerraApp(
          splashMinDuration: const Duration(milliseconds: 200),
          bootstrapTask: (onStage) {
            onStage('Menyinkronkan sensor lereng...');
            return gate.future;
          },
        ),
      ),
    );

    await tester.pump();
    expect(find.text('TERRA'), findsOneWidget);
    expect(find.text('Menyinkronkan sensor lereng...'), findsOneWidget);
    expect(
      find.text('${AppVersionMeta.displayVersion} · IK-2B Aphelion'),
      findsOneWidget,
    );

    gate.complete(const AppBootstrapResult());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('TERRA'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Selamat datang'), findsOneWidget);
  });

  testWidgets('TerraSplashGate melewati delay saat disableAnimations aktif dan menampilkan error ramah jika gagal', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: ProviderScope(
          child: MaterialApp(
            theme: AppTheme.dark,
            home: TerraApp(
              splashMinDuration: const Duration(seconds: 5),
              bootstrapTask: (_) async => AppBootstrapResult(
                startupError: StateError('rahasia internal'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump();

    expect(find.text('Layanan aplikasi belum siap'), findsOneWidget);
    expect(find.textContaining('rahasia internal'), findsNothing);
  });

  testWidgets('MainShell melakukan lazy-mount tab hingga pertama dibuka lalu mempertahankannya', (
    tester,
  ) async {
    final dashRepo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman),
    );
    final histRepo = FakeHistoryRepository(initialEntries: const []);
    final authRepo = MockAuthRepository(initialUser: MockAuthRepository.mockUser);
    addTearDown(() {
      dashRepo.dispose();
      histRepo.dispose();
      authRepo.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(dashRepo),
          historyRepositoryProvider.overrideWithValue(histRepo),
          authRepositoryProvider.overrideWithValue(authRepo),
          clockProvider.overrideWithValue(() => dashboardTestNow),
          aiDraftStorageProvider.overrideWithValue(InMemoryAiDraftStorage()),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const MainShell(user: MockAuthRepository.mockUser),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));

    expect(find.byType(DashboardScreen, skipOffstage: false), findsOneWidget);
    expect(find.byType(HistoryScreen, skipOffstage: false), findsNothing);
    expect(find.byType(AiAgentScreen, skipOffstage: false), findsNothing);
    expect(find.byType(AboutScreen, skipOffstage: false), findsNothing);

    await tester.tap(find.text('Riwayat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));
    expect(find.byType(HistoryScreen, skipOffstage: false), findsOneWidget);
    expect(find.byType(AiAgentScreen, skipOffstage: false), findsNothing);

    await tester.tap(find.text('Dashboard'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));
    expect(find.byType(HistoryScreen, skipOffstage: false), findsOneWidget);
  });

  testWidgets('HistoryScreen mengekspor entri terfilter ke CSV saat Ekspor CSV ditekan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final dashRepo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman),
    );
    final exportGateway = _FakeHistoryExportGateway();
    final histRepo = FakeHistoryRepository(
      initialEntries: [
        HistoryEntry(
          id: 'e1',
          statusLama: TerraStatus.aman,
          statusBaru: TerraStatus.waspada,
          roll: 4.5,
          pitch: 12.1,
          moisture: 55.0,
          vibrationDelta: 0.14,
          timestamp: dashboardTestNow.millisecondsSinceEpoch,
        ),
        HistoryEntry(
          id: 'e2',
          statusLama: TerraStatus.waspada,
          statusBaru: TerraStatus.bahaya,
          roll: 14.8,
          pitch: 19.2,
          moisture: 82.4,
          vibrationDelta: 0.44,
          timestamp: dashboardTestNow
              .add(const Duration(seconds: 30))
              .millisecondsSinceEpoch,
        ),
      ],
    );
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
          historyExportGatewayProvider.overrideWithValue(exportGateway),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(body: HistoryScreen(user: MockAuthRepository.mockUser)),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));

    await tester.tap(find.text('Ekspor CSV'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));

    expect(exportGateway.callCount, 1);
    expect(exportGateway.lastFileName, startsWith('terra_riwayat_'));
    expect(exportGateway.lastCsvContent, contains('WASPADA'));
    expect(exportGateway.lastCsvContent, contains('BAHAYA'));
    expect(find.text('Laporan CSV siap dibagikan.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TerraSkeletonBox dan kartu Kalibrasi ML aman di 360x760 dengan skala teks besar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final dashRepo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman),
    );
    final authRepo = MockAuthRepository(initialUser: MockAuthRepository.mockUser);
    addTearDown(() {
      dashRepo.dispose();
      authRepo.dispose();
    });

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 760),
          textScaler: TextScaler.linear(1.12),
          disableAnimations: true,
        ),
        child: ProviderScope(
          overrides: [
            dashboardRepositoryProvider.overrideWithValue(dashRepo),
            authRepositoryProvider.overrideWithValue(authRepo),
            clockProvider.overrideWithValue(() => dashboardTestNow),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Column(
                children: [
                  const TerraHistorySkeletonList(),
                  Expanded(
                    child: AboutScreen(user: MockAuthRepository.mockUser),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.tap(find.text('Informasi'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Ambang Kalibrasi ML ESP32'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pump();

    expect(find.text('Ambang Kalibrasi ML ESP32'), findsOneWidget);
    expect(find.textContaining('1809 ADC'), findsOneWidget);
    expect(find.textContaining('3369 ADC'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
