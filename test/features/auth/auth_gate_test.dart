import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/data/repositories/mock_reading_repository.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/auth/domain/auth_repository.dart';
import 'package:terra/features/auth/presentation/auth_gate.dart';
import 'package:terra/features/auth/providers/auth_providers.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';

Widget _bungkus(AuthRepository authRepo, MockReadingRepository readingRepo) {
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(authRepo),
      readingRepositoryProvider.overrideWithValue(readingRepo),
    ],
    child: MaterialApp(theme: AppTheme.dark, home: const AuthGate()),
  );
}

void main() {
  testWidgets('belum masuk menampilkan layar Login', (tester) async {
    final authRepo = MockAuthRepository(signInDelay: Duration.zero);
    final readingRepo = MockReadingRepository(emitInterval: Duration.zero);
    addTearDown(() async {
      readingRepo.dispose();
      await authRepo.dispose();
    });

    await tester.pumpWidget(_bungkus(authRepo, readingRepo));
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang'), findsOneWidget);
    expect(find.text('Masuk dengan Google'), findsOneWidget);
    expect(find.text('KETERANGAN BAHAYA'), findsNothing);
  });

  testWidgets('menekan tombol Google menampilkan Dashboard', (tester) async {
    final authRepo = MockAuthRepository(signInDelay: Duration.zero);
    final readingRepo = MockReadingRepository(emitInterval: Duration.zero);
    addTearDown(() async {
      readingRepo.dispose();
      await authRepo.dispose();
    });

    await tester.pumpWidget(_bungkus(authRepo, readingRepo));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Masuk dengan Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk dengan Google'));
    await tester.pumpAndSettle();

    expect(find.text('KETERANGAN BAHAYA'), findsOneWidget);
    expect(find.text('Node-01 · Miniatur Lereng'), findsOneWidget);
    expect(find.text('K'), findsOneWidget);
    expect(find.text('Masuk dengan Google'), findsNothing);
  });

  testWidgets('sesi mock yang sudah ada langsung menampilkan Dashboard', (
    tester,
  ) async {
    final authRepo = MockAuthRepository(
      initialUser: MockAuthRepository.mockUser,
      signInDelay: Duration.zero,
    );
    final readingRepo = MockReadingRepository(emitInterval: Duration.zero);
    addTearDown(() async {
      readingRepo.dispose();
      await authRepo.dispose();
    });

    await tester.pumpWidget(_bungkus(authRepo, readingRepo));
    await tester.pumpAndSettle();

    expect(find.text('KETERANGAN BAHAYA'), findsOneWidget);
    expect(find.text('Node-01 · Miniatur Lereng'), findsOneWidget);
    expect(find.text('K'), findsOneWidget);
  });
}
