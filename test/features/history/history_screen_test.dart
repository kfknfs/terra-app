import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/history/data/mock_history_repository.dart';
import 'package:terra/features/history/domain/history_entry.dart';
import 'package:terra/features/history/presentation/history_screen.dart';
import 'package:terra/features/history/presentation/widgets/history_entry_card.dart';
import 'package:terra/features/history/providers/history_providers.dart';

import '../../support/dashboard_fixtures.dart';
import '../../support/fake_dashboard_repository.dart';
import '../../support/fake_history_repository.dart';

final _user = MockAuthRepository.mockUser;

Widget _historyApp({
  required FakeDashboardRepository dashboardRepository,
  required FakeHistoryRepository historyRepository,
  required ThemeData theme,
}) {
  return ProviderScope(
    overrides: [
      dashboardRepositoryProvider.overrideWithValue(dashboardRepository),
      historyRepositoryProvider.overrideWithValue(historyRepository),
      clockProvider.overrideWithValue(() => dashboardTestNow),
    ],
    child: MaterialApp(
      theme: theme,
      home: Scaffold(body: HistoryScreen(user: _user)),
    ),
  );
}

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pumpHistory(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 30));
  await tester.pump(const Duration(milliseconds: 30));
}

void main() {
  final sampleEntries = MockHistoryRepository.buildSampleEntries(
    dashboardTestNow,
  );
  final themes = {'gelap': AppTheme.dark, 'terang': AppTheme.light};
  const sizes = [Size(360, 640), Size(412, 915)];

  for (final theme in themes.entries) {
    for (final size in sizes) {
      testWidgets(
        'daftar 10 riwayat tema ${theme.key} ${size.width.toInt()}x${size.height.toInt()} tanpa overflow',
        (tester) async {
          _setSize(tester, size);
          final dashboardRepo = FakeDashboardRepository(
            telemetry: telemetryFor(TerraStatus.aman),
          );
          final historyRepo = FakeHistoryRepository(
            initialEntries: sampleEntries,
          );
          addTearDown(dashboardRepo.dispose);
          addTearDown(historyRepo.dispose);

          await tester.pumpWidget(
            _historyApp(
              dashboardRepository: dashboardRepo,
              historyRepository: historyRepo,
              theme: theme.value,
            ),
          );
          await _pumpHistory(tester);

          expect(find.text('Riwayat Status'), findsOneWidget);
          expect(
            find.textContaining('Riwayat hanya mencatat saat status berubah'),
            findsOneWidget,
          );
          expect(
            find.text('10 perubahan status terakhir · 20 Nov 2026'),
            findsOneWidget,
          );
          expect(find.text('Terbaru'), findsOneWidget);
          expect(find.text('14:32:07'), findsOneWidget);
          expect(find.text('Berubah dari WASPADA'), findsAtLeastNWidgets(1));
          expect(find.text('14,2°'), findsOneWidget);
          expect(find.text('34,8°'), findsOneWidget);
          expect(find.text('83,1%'), findsOneWidget);
          expect(find.text('0,46 g'), findsAtLeastNWidgets(1));
        },
      );
    }
  }

  testWidgets('tombol filter Semua / Aman / Waspada / Bahaya menyaring daftar', (
    tester,
  ) async {
    _setSize(tester, const Size(412, 2400));
    final dashboardRepo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman),
    );
    final historyRepo = FakeHistoryRepository(initialEntries: sampleEntries);
    addTearDown(dashboardRepo.dispose);
    addTearDown(historyRepo.dispose);

    await tester.pumpWidget(
      _historyApp(
        dashboardRepository: dashboardRepo,
        historyRepository: historyRepo,
        theme: AppTheme.dark,
      ),
    );
    await _pumpHistory(tester);

    expect(find.byType(HistoryEntryCard), findsNWidgets(10));

    await tester.tap(find.text('Bahaya'));
    await _pumpHistory(tester);
    expect(find.byType(HistoryEntryCard), findsNWidgets(2));
    expect(find.text('Terbaru'), findsOneWidget);
    expect(find.text('2 dari 10 perubahan terakhir · 20 Nov 2026'), findsOneWidget);

    await tester.tap(find.text('Aman'));
    await _pumpHistory(tester);
    expect(find.byType(HistoryEntryCard), findsNWidgets(4));
    expect(find.text('Terbaru'), findsNothing);
    expect(find.text('Pemantauan dimulai'), findsOneWidget);

    await tester.tap(find.text('Waspada'));
    await _pumpHistory(tester);
    expect(find.byType(HistoryEntryCard), findsNWidgets(4));

    await tester.tap(find.text('Semua'));
    await _pumpHistory(tester);
    expect(find.byType(HistoryEntryCard), findsNWidgets(10));
  });

  testWidgets('filter kosong menampilkan pesan dan tombol reset ke Semua', (
    tester,
  ) async {
    _setSize(tester, const Size(360, 640));
    final dashboardRepo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman),
    );
    final historyRepo = FakeHistoryRepository(
      initialEntries: [
        HistoryEntry(
          id: 'init_log',
          statusLama: TerraStatus.aman,
          statusBaru: TerraStatus.aman,
          roll: 0,
          pitch: 0,
          moisture: 0,
          vibrationDelta: 0,
          timestamp: dashboardTestNow.millisecondsSinceEpoch,
        ),
      ],
    );
    addTearDown(dashboardRepo.dispose);
    addTearDown(historyRepo.dispose);

    await tester.pumpWidget(
      _historyApp(
        dashboardRepository: dashboardRepo,
        historyRepository: historyRepo,
        theme: AppTheme.light,
      ),
    );
    await _pumpHistory(tester);

    await tester.ensureVisible(find.text('Bahaya'));
    await tester.pump();
    await tester.tap(find.text('Bahaya'));
    await _pumpHistory(tester);

    expect(find.text('Tidak ada riwayat Bahaya'), findsOneWidget);
    await tester.ensureVisible(find.text('Tampilkan semua'));
    await tester.pump();
    await tester.tap(find.text('Tampilkan semua'));
    await _pumpHistory(tester);

    expect(find.byType(HistoryEntryCard), findsOneWidget);
    expect(find.text('Pemantauan dimulai'), findsOneWidget);
  });

  testWidgets('daftar kosong menampilkan keadaan kosong rapi', (tester) async {
    _setSize(tester, const Size(360, 640));
    final dashboardRepo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman),
    );
    final historyRepo = FakeHistoryRepository(initialEntries: const []);
    addTearDown(dashboardRepo.dispose);
    addTearDown(historyRepo.dispose);

    await tester.pumpWidget(
      _historyApp(
        dashboardRepository: dashboardRepo,
        historyRepository: historyRepo,
        theme: AppTheme.dark,
      ),
    );
    await _pumpHistory(tester);

    expect(find.text('Belum ada riwayat'), findsOneWidget);
  });

  testWidgets('error permission-denied tampil jelas dan tombol Coba lagi bekerja', (
    tester,
  ) async {
    _setSize(tester, const Size(360, 640));
    final dashboardRepo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman),
    );
    final historyRepo = FakeHistoryRepository(
      initialError: Exception('permission-denied'),
    );
    addTearDown(dashboardRepo.dispose);
    addTearDown(historyRepo.dispose);

    await tester.pumpWidget(
      _historyApp(
        dashboardRepository: dashboardRepo,
        historyRepository: historyRepo,
        theme: AppTheme.dark,
      ),
    );
    await _pumpHistory(tester);

    expect(find.text('Gagal memuat riwayat'), findsOneWidget);
    expect(find.textContaining('ditolak'), findsOneWidget);

    historyRepo.clearInitialError();
    await tester.ensureVisible(find.text('Coba lagi'));
    await tester.pump();
    await tester.tap(find.text('Coba lagi'));
    await _pumpHistory(tester);
    historyRepo.emit(sampleEntries);
    await _pumpHistory(tester);

    expect(historyRepo.watchCount, 2);
    expect(find.text('14:32:07'), findsOneWidget);
  });
}
