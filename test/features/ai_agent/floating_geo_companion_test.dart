import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/features/about/presentation/about_screen.dart';
import 'package:terra/features/ai_agent/domain/ai_draft_storage.dart';
import 'package:terra/features/ai_agent/domain/geo_actions.dart';
import 'package:terra/features/ai_agent/presentation/widgets/geo_annotation_overlay.dart';
import 'package:terra/features/ai_agent/presentation/widgets/geo_living_mascot.dart';
import 'package:terra/features/ai_agent/presentation/widgets/geo_mascot_avatar.dart';
import 'package:terra/features/ai_agent/providers/ai_agent_providers.dart';
import 'package:terra/features/ai_agent/providers/geo_companion_providers.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/dashboard/domain/dashboard_condition.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/history/presentation/history_screen.dart';
import 'package:terra/features/history/providers/history_providers.dart';
import 'package:terra/features/notifications/domain/alarm_sound_gateway.dart';
import 'package:terra/features/notifications/presentation/status_alarm_dialog.dart';
import 'package:terra/features/notifications/providers/notification_providers.dart';
import 'package:terra/features/notifications/providers/warning_sound_provider.dart';
import 'package:terra/features/shell/presentation/main_shell.dart';

import '../../support/dashboard_fixtures.dart';
import '../../support/fake_dashboard_repository.dart';
import '../../support/fake_history_repository.dart';

class _Harness {
  _Harness({GeoDockStorage? storage})
    : storage = storage ?? InMemoryGeoDockStorage();

  final TerraStatus status = TerraStatus.aman;
  final GeoDockStorage storage;
  late final FakeDashboardRepository dashboard;
  late final FakeHistoryRepository history;

  Future<void> pump(
    WidgetTester tester, {
    bool reduceMotion = true,
    ThemeData? theme,
    Size size = const Size(360, 760),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    dashboard = FakeDashboardRepository(telemetry: telemetryFor(status));
    history = FakeHistoryRepository(initialEntries: const []);
    addTearDown(() {
      dashboard.dispose();
      history.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(dashboard),
          historyRepositoryProvider.overrideWithValue(history),
          clockProvider.overrideWithValue(() => dashboardTestNow),
          aiDraftStorageProvider.overrideWithValue(InMemoryAiDraftStorage()),
          alarmSoundGatewayProvider.overrideWithValue(
            const NoopAlarmSoundGateway(),
          ),
          warningSoundStorageProvider.overrideWithValue(
            InMemoryWarningSoundStorage(),
          ),
          alarmHapticProvider.overrideWithValue((_) async {}),
          geoDockStorageProvider.overrideWithValue(storage),
        ],
        child: MaterialApp(
          theme: theme ?? AppTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
            child: child!,
          ),
          home: const MainShell(user: MockAuthRepository.mockUser),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MainShell)));
}

Finder _dockAvatar() => find.descendant(
  of: find.byType(GeoFloatingDock),
  matching: find.byType(GeoMascotAvatar),
);

Future<void> _pumpFor(WidgetTester tester, {int ms = 1600, int step = 80}) async {
  for (var elapsed = 0; elapsed < ms; elapsed += step) {
    await tester.pump(Duration(milliseconds: step));
  }
}

void main() {
  for (final dark in [true, false]) {
    final label = dark ? 'gelap' : 'terang';

    testWidgets('navbar 3 tab tanpa Asisten dan Geo melayang tampil ($label)', (
      tester,
    ) async {
      final harness = _Harness();
      await harness.pump(
        tester,
        theme: dark ? AppTheme.dark : AppTheme.light,
      );

      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Riwayat'), findsOneWidget);
      expect(find.text('Tentang'), findsOneWidget);
      expect(find.text('Asisten'), findsNothing);
      expect(find.byType(GeoFloatingDock), findsOneWidget);
      expect(_dockAvatar(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('ketuk Geo membuka sheet chat dan menyembunyikan dock', (
    tester,
  ) async {
    final harness = _Harness();
    await harness.pump(tester);

    await tester.tap(_dockAvatar());
    await tester.pump();
    await _pumpFor(tester, ms: 400);

    expect(find.text('Mode Lokal'), findsOneWidget);
    expect(find.byTooltip('Tutup chat Geo'), findsOneWidget);
    expect(_dockAvatar(), findsNothing);

    await tester.tap(find.byTooltip('Tutup chat Geo'));
    await tester.pump();
    await _pumpFor(tester, ms: 400);

    expect(find.text('Mode Lokal'), findsNothing);
    expect(_dockAvatar(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tekan lama membuka menu 4 baris dan Lipat ke Tepi melipat Geo', (
    tester,
  ) async {
    final storage = InMemoryGeoDockStorage();
    final harness = _Harness(storage: storage);
    await harness.pump(tester);

    await tester.longPress(_dockAvatar());
    await tester.pump();
    await _pumpFor(tester, ms: 400);

    expect(find.text('Perkiraan Hari Ini'), findsOneWidget);
    expect(find.text('Tur Cepat 4 Langkah'), findsOneWidget);
    expect(find.text('Cek Izin Alarm'), findsOneWidget);
    expect(find.text('Lipat ke Tepi'), findsOneWidget);

    await tester.tap(find.text('Lipat ke Tepi'));
    await tester.pump();
    await _pumpFor(tester, ms: 300);

    final container = harness.container(tester);
    expect(container.read(geoCompanionControllerProvider).placement.tucked, isTrue);
    expect(storage.read().tucked, isTrue);

    final avatar = tester.getCenter(_dockAvatar());
    await tester.tapAt(Offset(avatar.dx - 14, avatar.dy));
    await tester.pump();
    expect(container.read(geoCompanionControllerProvider).placement.tucked, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('seret Geo ke kiri menempel ke tepi kiri dan posisi tersimpan', (
    tester,
  ) async {
    final storage = InMemoryGeoDockStorage();
    final harness = _Harness(storage: storage);
    await harness.pump(tester, reduceMotion: false);

    await tester.drag(_dockAvatar(), const Offset(-260, -120));
    await tester.pump();
    await _pumpFor(tester, ms: 700, step: 50);

    final saved = storage.read();
    expect(saved.dockRight, isFalse);
    expect(saved.yFraction, inInclusiveRange(0.0, 1.0));
    expect(
      harness.container(tester).read(geoCompanionControllerProvider).placement.dockRight,
      isFalse,
    );
    expect(tester.getCenter(_dockAvatar()).dx, lessThan(180));
    expect(tester.takeException(), isNull);
  });

  testWidgets('panduan satu target pindah tab, menggambar, lalu Mengerti menutup', (
    tester,
  ) async {
    final harness = _Harness();
    await harness.pump(tester);
    final container = harness.container(tester);

    container
        .read(geoCompanionControllerProvider.notifier)
        .startGuide([GeoAction.forTarget(GeoTargetId.historyFilter)]);
    await tester.pump();
    await _pumpFor(tester);

    expect(find.byType(HistoryScreen), findsOneWidget);
    expect(find.byType(GeoAnnotationOverlay), findsOneWidget);
    expect(find.text('Geo menunjuk'), findsOneWidget);
    expect(find.text('Filter Status'), findsOneWidget);
    expect(find.text('Tanya Geo'), findsOneWidget);
    // Dock bersembunyi selama Geo memandu.
    expect(_dockAvatar(), findsNothing);

    await tester.tap(find.text('Mengerti'));
    await tester.pump();
    await _pumpFor(tester, ms: 300);

    expect(find.text('Geo menunjuk'), findsNothing);
    expect(container.read(geoCompanionControllerProvider).guide, isNull);
    expect(_dockAvatar(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tur 4 langkah berjalan Lanjut sampai Selesai melintasi tab', (
    tester,
  ) async {
    final harness = _Harness();
    await harness.pump(tester);
    final container = harness.container(tester);

    container
        .read(geoCompanionControllerProvider.notifier)
        .startGuide(terraQuickTourSteps);
    await tester.pump();
    await _pumpFor(tester);

    expect(find.text('Langkah 1/4'), findsOneWidget);
    expect(find.text('Klinometer Lereng'), findsOneWidget);

    for (var step = 2; step <= 4; step++) {
      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await _pumpFor(tester);
      expect(find.text('Langkah $step/4'), findsOneWidget);
    }

    expect(find.byType(AboutScreen), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.text('Lanjut'), findsNothing);

    await tester.tap(find.text('Selesai'));
    await tester.pump();
    await _pumpFor(tester, ms: 300);
    expect(container.read(geoCompanionControllerProvider).guide, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tombol sistem Back menutup panduan lebih dulu sebelum keluar', (
    tester,
  ) async {
    final harness = _Harness();
    await harness.pump(tester);
    final container = harness.container(tester);

    container
        .read(geoCompanionControllerProvider.notifier)
        .startGuide([GeoAction.forTarget(GeoTargetId.dashboardMetrics)]);
    await tester.pump();
    await _pumpFor(tester);
    expect(find.text('Geo menunjuk'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await _pumpFor(tester, ms: 200);

    expect(container.read(geoCompanionControllerProvider).guide, isNull);
    expect(find.text('Geo menunjuk'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('alarm darurat menutup panduan dan menyembunyikan Geo', (
    tester,
  ) async {
    final harness = _Harness();
    await harness.pump(tester);
    final container = harness.container(tester);

    container
        .read(geoCompanionControllerProvider.notifier)
        .startGuide([GeoAction.forTarget(GeoTargetId.dashboardClinometer)]);
    await tester.pump();
    await _pumpFor(tester, ms: 800);
    expect(find.text('Geo menunjuk'), findsOneWidget);

    harness.dashboard.emitTelemetry(
      telemetryFor(
        TerraStatus.bahaya,
        at: dashboardTestNow.add(const Duration(seconds: 1)),
      ),
    );
    await tester.pump();
    await _pumpFor(tester, ms: 600, step: 50);

    expect(find.byType(StatusAlarmDialog), findsOneWidget);
    expect(container.read(geoCompanionControllerProvider).guide, isNull);
    expect(find.text('Geo menunjuk'), findsNothing);
    expect(_dockAvatar(), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'GeoMascotAvatar tampil tanpa bingkai lingkaran dan mendukung bayangan melayang',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const Scaffold(
              body: Center(
                child: GeoMascotAvatar(
                  condition: DashboardCondition.aman,
                  size: 66,
                  showFloatingShadow: true,
                  hoverFraction: -0.6,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final avatarFinder = find.byType(GeoMascotAvatar);
      expect(avatarFinder, findsOneWidget);
      final boxes = tester.widgetList<DecoratedBox>(
        find.descendant(of: avatarFinder, matching: find.byType(DecoratedBox)),
      );
      for (final b in boxes) {
        final dec = b.decoration;
        if (dec is BoxDecoration) {
          expect(dec.shape, isNot(BoxShape.circle));
        }
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('animasi tarik chat saat ketuk Geo berjalan mulus tanpa error', (
    tester,
  ) async {
    final harness = _Harness();
    await harness.pump(tester, reduceMotion: false);

    await tester.tap(_dockAvatar());
    await tester.pump();
    await _pumpFor(tester, ms: 240, step: 40);
    expect(find.byTooltip('Tutup chat Geo'), findsOneWidget);
    await _pumpFor(tester, ms: 400, step: 50);

    expect(find.text('Mode Lokal'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Tutup chat Geo'));
    await tester.pump();
    await _pumpFor(tester, ms: 500, step: 50);

    expect(find.text('Mode Lokal'), findsNothing);
    expect(_dockAvatar(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('panduan Geo ke target Tentang otomatis menyelaraskan sub-tab aktif', (
    tester,
  ) async {
    final harness = _Harness();
    await harness.pump(tester);
    final container = harness.container(tester);

    container
        .read(geoCompanionControllerProvider.notifier)
        .startGuide([GeoAction.forTarget(GeoTargetId.aboutTeamInfo)]);
    await tester.pump();
    await _pumpFor(tester);

    expect(find.byType(AboutScreen), findsOneWidget);
    expect(container.read(aboutTabProvider), 2);
    expect(find.text('Tim Pengembang · IK-2B'), findsOneWidget);

    container
        .read(geoCompanionControllerProvider.notifier)
        .startGuide([GeoAction.forTarget(GeoTargetId.aboutWarningSound)]);
    await tester.pump();
    await _pumpFor(tester);

    expect(container.read(aboutTabProvider), 1);
    expect(
      find.descendant(
        of: find.byType(AboutScreen),
        matching: find.text('Suara Peringatan'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
