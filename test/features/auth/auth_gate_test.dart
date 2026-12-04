import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/auth/domain/auth_repository.dart';
import 'package:terra/features/auth/presentation/auth_gate.dart';
import 'package:terra/features/auth/providers/auth_providers.dart';

Widget _bungkus(AuthRepository repo) {
  return ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp(theme: AppTheme.dark, home: const AuthGate()),
  );
}

void main() {
  testWidgets('belum masuk menampilkan layar Login', (tester) async {
    final repo = MockAuthRepository(signInDelay: Duration.zero);
    addTearDown(repo.dispose);

    await tester.pumpWidget(_bungkus(repo));
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang'), findsOneWidget);
    expect(find.text('Masuk dengan Google'), findsOneWidget);
    expect(find.text('Dashboard'), findsNothing);
  });

  testWidgets('menekan tombol Google menampilkan Dashboard mock', (
    tester,
  ) async {
    final repo = MockAuthRepository(signInDelay: Duration.zero);
    addTearDown(repo.dispose);

    await tester.pumpWidget(_bungkus(repo));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Masuk dengan Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk dengan Google'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.textContaining('Kafka (mock)'), findsOneWidget);
    expect(find.text('Masuk dengan Google'), findsNothing);
  });

  testWidgets('sesi mock yang sudah ada langsung menampilkan Dashboard', (
    tester,
  ) async {
    final repo = MockAuthRepository(
      initialUser: MockAuthRepository.mockUser,
      signInDelay: Duration.zero,
    );
    addTearDown(repo.dispose);

    await tester.pumpWidget(_bungkus(repo));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.textContaining('Kafka (mock)'), findsOneWidget);
  });
}
