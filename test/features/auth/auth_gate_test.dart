import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/auth/domain/auth_repository.dart';
import 'package:terra/features/auth/presentation/auth_gate.dart';
import 'package:terra/features/auth/providers/auth_providers.dart';
import 'package:terra/features/dashboard/domain/dashboard_repository.dart';
import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/history/domain/history_repository.dart';
import 'package:terra/features/history/providers/history_providers.dart';
import 'package:terra/features/notifications/domain/alarm_sound_gateway.dart';
import 'package:terra/features/notifications/providers/notification_providers.dart';
import 'package:terra/features/notifications/providers/warning_sound_provider.dart';

import '../../support/fake_dashboard_repository.dart';
import '../../support/fake_history_repository.dart';

final _now = DateTime(2026, 11, 20, 14, 32, 7);

RealtimeTelemetry _pembacaan() {
  return RealtimeTelemetry(
    status: TerraStatus.aman,
    roll: -2.3,
    pitch: 12.6,
    moisture: 45.2,
    vibrationDelta: 0.02,
    ledBlue: 1,
    ledYellow: 0,
    ledRed: 0,
    buzzerActive: 0,
    timestamp: _now.millisecondsSinceEpoch,
  );
}

Widget _bungkus(
  AuthRepository authRepository,
  DashboardRepository dashboardRepository,
  HistoryRepository historyRepository,
) {
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(authRepository),
      dashboardRepositoryProvider.overrideWithValue(dashboardRepository),
      historyRepositoryProvider.overrideWithValue(historyRepository),
      clockProvider.overrideWithValue(() => _now),
      alarmSoundGatewayProvider.overrideWithValue(
        const NoopAlarmSoundGateway(),
      ),
      warningSoundStorageProvider.overrideWithValue(
        InMemoryWarningSoundStorage(),
      ),
    ],
    child: MaterialApp(theme: AppTheme.dark, home: const AuthGate()),
  );
}

/// Dashboard menyalakan Timer.periodic, jadi tidak boleh memakai
/// pumpAndSettle. Cukup pump bertahap agar stream dan frame pertama selesai.
Future<void> _pumpDashboard(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 30));
  await tester.pump(const Duration(milliseconds: 30));
}

void main() {
  late FakeDashboardRepository dashboard;
  late FakeHistoryRepository history;

  setUp(() {
    dashboard = FakeDashboardRepository(telemetry: _pembacaan());
    history = FakeHistoryRepository(initialEntries: const []);
  });

  tearDown(() {
    dashboard.dispose();
    history.dispose();
  });

  testWidgets('belum masuk menampilkan layar Login', (tester) async {
    final repo = MockAuthRepository(signInDelay: Duration.zero);
    addTearDown(repo.dispose);

    await tester.pumpWidget(_bungkus(repo, dashboard, history));
    await _pumpDashboard(tester);

    expect(find.text('Selamat datang'), findsOneWidget);
    expect(find.text('Masuk dengan Google'), findsOneWidget);
    expect(find.text('Dashboard'), findsNothing);
  });

  testWidgets('menekan tombol Google menampilkan Dashboard mock', (
    tester,
  ) async {
    final repo = MockAuthRepository(signInDelay: Duration.zero);
    addTearDown(repo.dispose);

    await tester.pumpWidget(_bungkus(repo, dashboard, history));
    await _pumpDashboard(tester);

    await tester.ensureVisible(find.text('Masuk dengan Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk dengan Google'));
    await _pumpDashboard(tester);

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.byTooltip('Kafka (mock)'), findsOneWidget);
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

    await tester.pumpWidget(_bungkus(repo, dashboard, history));
    await _pumpDashboard(tester);

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.byTooltip('Kafka (mock)'), findsOneWidget);
  });

  testWidgets('keluar dari halaman Tentang kembali ke Login', (tester) async {
    final repo = MockAuthRepository(
      initialUser: MockAuthRepository.mockUser,
      signInDelay: Duration.zero,
    );
    addTearDown(repo.dispose);

    await tester.pumpWidget(_bungkus(repo, dashboard, history));
    await _pumpDashboard(tester);

    await tester.tap(find.text('Tentang'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));

    for (var i = 0; i < 20 && find.text('Keluar').evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(find.text('Keluar'), findsOneWidget);
    await tester.tap(find.text('Keluar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Keluar dari TERRA?'), findsOneWidget);
    await tester.tap(find.text('Keluar Sekarang'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Masuk dengan Google'), findsOneWidget);
  });
}
