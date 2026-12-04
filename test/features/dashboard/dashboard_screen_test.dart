import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/core/theme/theme_mode_provider.dart';
import 'package:terra/data/models/node_status.dart';
import 'package:terra/data/models/reading.dart';
import 'package:terra/data/repositories/mock_reading_repository.dart';
import 'package:terra/data/repositories/reading_repository.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/auth/domain/app_user.dart';
import 'package:terra/features/auth/domain/auth_repository.dart';
import 'package:terra/features/auth/providers/auth_providers.dart';
import 'package:terra/features/dashboard/presentation/dashboard_screen.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';

class _ErrorReadingRepository implements ReadingRepository {
  _ErrorReadingRepository(this.error);

  final Object error;
  int watchCount = 0;

  @override
  Stream<Reading?> watchRealtime() {
    watchCount++;
    return Stream<Reading?>.error(error);
  }
}

void _aturLayarPonsel(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 800);
  addTearDown(tester.view.reset);
}

Widget _bungkusDashboard({
  required ReadingRepository readingRepo,
  MockReadingRepository? mockRepo,
  AuthRepository? authRepo,
  ThemeModeStorage? themeStorage,
  bool showMockPanel = false,
}) {
  return ProviderScope(
    overrides: [
      readingRepositoryProvider.overrideWithValue(readingRepo),
      if (mockRepo != null)
        mockReadingRepositoryProvider.overrideWithValue(mockRepo),
      if (authRepo != null) authRepositoryProvider.overrideWithValue(authRepo),
      if (themeStorage != null)
        themeModeStorageProvider.overrideWithValue(themeStorage),
    ],
    child: Consumer(
      builder: (context, ref, _) {
        final mode = ref.watch(themeModeProvider);
        return MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: DashboardScreen(
            user: MockAuthRepository.mockUser,
            showMockPanelOverride: showMockPanel,
          ),
        );
      },
    ),
  );
}

void main() {
  testWidgets('menampilkan status AMAN, WASPADA, BAHAYA, dan Menunggu di 360x800', (
    tester,
  ) async {
    _aturLayarPonsel(tester);
    final mockRepo = MockReadingRepository(
      initialScenario: MockScenario.aman,
      emitInterval: Duration.zero,
      now: () => DateTime(2026, 12, 4, 14, 32, 7),
    );
    addTearDown(mockRepo.dispose);

    await tester.pumpWidget(
      _bungkusDashboard(
        readingRepo: mockRepo,
        mockRepo: mockRepo,
        themeStorage: InMemoryThemeModeStorage(ThemeMode.dark),
        showMockPanel: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Live'), findsOneWidget);
    expect(find.text('LED Biru'), findsOneWidget);
    expect(find.text('Buzzer: Mati'), findsOneWidget);
    expect(find.text('-2,3°'), findsOneWidget);
    expect(find.text('12,6°'), findsOneWidget);
    expect(find.text('45,2%'), findsOneWidget);
    expect(find.text('0,02 g'), findsOneWidget);
    expect(find.text('14:32:07'), findsOneWidget);

    await tester.ensureVisible(find.text('Waspada'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Waspada'));
    await tester.pumpAndSettle();
    expect(find.text('LED Kuning'), findsOneWidget);
    expect(find.text('Buzzer: Aktif'), findsOneWidget);
    expect(find.text('21,7°'), findsOneWidget);

    await tester.ensureVisible(find.text('Bahaya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bahaya'));
    await tester.pumpAndSettle();
    expect(find.text('LED Merah'), findsOneWidget);
    expect(find.text('83,1%'), findsOneWidget);
    expect(find.text('2,34 g'), findsOneWidget);

    await tester.ensureVisible(find.text('Menunggu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Menunggu'));
    await tester.pumpAndSettle();
    expect(find.text('MENUNGGU DATA'), findsOneWidget);
    expect(find.text('Live'), findsNothing);
    expect(find.text('Saat ini'), findsNothing);
    expect(find.text('-'), findsNWidgets(5));
  });

  testWidgets('error permission-denied tampil jelas dan tombol Coba lagi bekerja', (
    tester,
  ) async {
    _aturLayarPonsel(tester);
    final errorRepo = _ErrorReadingRepository(
      Exception('FirebaseException: permission-denied'),
    );

    await tester.pumpWidget(
      _bungkusDashboard(
        readingRepo: errorRepo,
        themeStorage: InMemoryThemeModeStorage(ThemeMode.light),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gangguan'), findsOneWidget);
    expect(find.textContaining('Akses ke data ditolak'), findsOneWidget);
    expect(errorRepo.watchCount, 1);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(errorRepo.watchCount, 2);
  });

  testWidgets('tombol tema dan menu akun Keluar bekerja di mode terang dan gelap', (
    tester,
  ) async {
    _aturLayarPonsel(tester);
    final authRepo = _SpyAuthRepository();
    final mockRepo = MockReadingRepository(
      initialScenario: MockScenario.waspada,
      emitInterval: Duration.zero,
      now: () => DateTime(2026, 12, 4, 14, 32, 7),
    );
    final themeStorage = InMemoryThemeModeStorage(ThemeMode.light);
    addTearDown(mockRepo.dispose);

    await tester.pumpWidget(
      _bungkusDashboard(
        readingRepo: mockRepo,
        mockRepo: mockRepo,
        authRepo: authRepo,
        themeStorage: themeStorage,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('K'));
    await tester.pumpAndSettle();
    expect(find.text('Kafka (mock)'), findsOneWidget);
    expect(find.text('Tampilan'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);

    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();
    expect(themeStorage.read(), ThemeMode.dark);

    await tester.tap(find.text('Sistem'));
    await tester.pumpAndSettle();
    expect(themeStorage.read(), ThemeMode.system);

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(authRepo.signOutCalled, isTrue);
  });

  testWidgets('pembacaan tanpa status valid tidak pernah tampil sebagai AMAN', (
    tester,
  ) async {
    _aturLayarPonsel(tester);
    final streamRepo = _StaticReadingRepository(
      const Reading(status: null, roll: 1.0, pitch: 2.0, timestampMs: 12345),
    );

    await tester.pumpWidget(_bungkusDashboard(readingRepo: streamRepo));
    await tester.pumpAndSettle();

    expect(find.text('MENUNGGU DATA'), findsOneWidget);
    expect(find.text('Saat ini'), findsNothing);
    expect(
      find.text(NodeStatus.aman.deskripsiHero),
      findsNothing,
    );
  });
}

class _StaticReadingRepository implements ReadingRepository {
  _StaticReadingRepository(this.reading);

  final Reading? reading;

  @override
  Stream<Reading?> watchRealtime() => Stream<Reading?>.value(reading);
}

class _SpyAuthRepository implements AuthRepository {
  bool signOutCalled = false;

  @override
  Stream<AppUser?> get authStateChanges => const Stream<AppUser?>.empty();

  @override
  Future<AppUser> signInWithGoogle() async => MockAuthRepository.mockUser;

  @override
  Future<void> signOut() async {
    signOutCalled = true;
  }
}
