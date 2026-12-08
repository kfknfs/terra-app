import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/core/widgets/terra_user_avatar.dart';
import 'package:terra/features/auth/domain/app_user.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/history/providers/history_providers.dart';
import 'package:terra/features/shell/presentation/main_shell.dart';

import '../../support/dashboard_fixtures.dart';
import '../../support/fake_dashboard_repository.dart';
import '../../support/fake_history_repository.dart';

void main() {
  test('AppUser.hasPhotoUrl hanya menerima URL HTTP atau HTTPS yang sah', () {
    const validUser = AppUser(
      id: 'u1',
      email: 'jizdan@terra.id',
      displayName: 'Jizdan',
      photoUrl: 'https://lh3.googleusercontent.com/a/avatar=s96-c',
    );
    const emptyPhotoUser = AppUser(
      id: 'u2',
      email: 'kafka@terra.id',
      displayName: 'Kafka',
      photoUrl: '   ',
    );
    const invalidSchemeUser = AppUser(
      id: 'u3',
      email: 'anisa@terra.id',
      displayName: 'Anisa',
      photoUrl: 'ftp://example.com/a.png',
    );

    expect(validUser.hasPhotoUrl, isTrue);
    expect(emptyPhotoUser.hasPhotoUrl, isFalse);
    expect(invalidSchemeUser.hasPhotoUrl, isFalse);
  });

  testWidgets('TerraUserAvatar menampilkan cadangan inisial saat tanpa photoUrl dan memicu onTap', (
    tester,
  ) async {
    var tapped = 0;
    const user = AppUser(
      id: 'u1',
      email: 'haqqi@terra.id',
      displayName: 'Haqqi Raya',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Center(
            child: TerraUserAvatar(
              user: user,
              size: 40,
              onTap: () => tapped++,
            ),
          ),
        ),
      ),
    );

    expect(find.text('H'), findsOneWidget);
    expect(find.byTooltip('Haqqi Raya'), findsOneWidget);
    await tester.tap(find.byType(TerraUserAvatar));
    await tester.pump();
    expect(tapped, 1);
  });

  testWidgets('ketuk avatar header di MainShell membuka tab Tentang', (
    tester,
  ) async {
    final now = dashboardTestNow;
    final dashRepo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman, at: now),
    );
    final histRepo = FakeHistoryRepository(initialEntries: const []);
    addTearDown(() {
      dashRepo.dispose();
      histRepo.dispose();
    });

    const user = AppUser(
      id: 'u-nav',
      email: 'jizdan@terra.id',
      displayName: 'Jizdan',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(dashRepo),
          historyRepositoryProvider.overrideWithValue(histRepo),
          clockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const MainShell(user: user),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));

    expect(find.text('STATUS LERENG'), findsOneWidget);
    expect(find.text('Tracking Earth Risk & Real-time Alert'), findsNothing);

    await tester.tap(find.byTooltip('Jizdan').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));

    expect(find.text('Tracking Earth Risk & Real-time Alert'), findsOneWidget);
    expect(find.text('Masuk dengan akun Google'), findsOneWidget);
  });
}
