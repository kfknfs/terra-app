import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/core/theme/terra_palette.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/history/providers/history_providers.dart';
import 'package:terra/features/notifications/domain/alarm_sound_gateway.dart';
import 'package:terra/features/notifications/domain/status_alert_tracker.dart';
import 'package:terra/features/notifications/presentation/status_alarm_dialog.dart';
import 'package:terra/features/notifications/providers/notification_providers.dart';
import 'package:terra/features/notifications/providers/warning_sound_provider.dart';
import 'package:terra/features/shell/presentation/main_shell.dart';

import '../../../support/dashboard_fixtures.dart';
import '../../../support/fake_dashboard_repository.dart';
import '../../../support/fake_history_repository.dart';
import '../providers/notification_providers_test.dart';

Widget _buildShellApp({
  required FakeDashboardRepository dashboardRepo,
  required FakeHistoryRepository historyRepo,
  required FakeLocalNotificationGateway gateway,
  required List<TerraStatus> haptics,
  ThemeData? theme,
  double textScale = 1.0,
}) {
  return ProviderScope(
    overrides: [
      dashboardRepositoryProvider.overrideWithValue(dashboardRepo),
      historyRepositoryProvider.overrideWithValue(historyRepo),
      clockProvider.overrideWithValue(() => dashboardTestNow),
      localNotificationGatewayProvider.overrideWithValue(gateway),
      alarmSoundGatewayProvider.overrideWithValue(
        const NoopAlarmSoundGateway(),
      ),
      warningSoundStorageProvider.overrideWithValue(
        InMemoryWarningSoundStorage(),
      ),
      alarmHapticProvider.overrideWithValue((status) async {
        haptics.add(status);
      }),
    ],
    child: MaterialApp(
      theme: theme ?? AppTheme.dark,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        );
      },
      home: const MainShell(user: MockAuthRepository.mockUser),
    ),
  );
}

void main() {
  testWidgets(
    'pembacaan live awal AMAN tidak memunculkan pop-up, sedangkan WASPADA dan BAHAYA langsung membuka pop-up status aktif tanpa notif tray',
    (tester) async {
      final amanRepo = FakeDashboardRepository(
        telemetry: telemetryFor(TerraStatus.aman, at: dashboardTestNow),
      );
      final amanHistory = FakeHistoryRepository(initialEntries: const []);
      final amanGateway = FakeLocalNotificationGateway();
      final amanHaptics = <TerraStatus>[];

      await tester.pumpWidget(
        _buildShellApp(
          dashboardRepo: amanRepo,
          historyRepo: amanHistory,
          gateway: amanGateway,
          haptics: amanHaptics,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(StatusAlarmDialog), findsNothing);
      expect(amanHaptics, isEmpty);
      expect(amanGateway.alerts, isEmpty);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      amanRepo.dispose();
      amanHistory.dispose();
      amanGateway.dispose();

      for (final status in [TerraStatus.waspada, TerraStatus.bahaya]) {
        final dashboardRepo = FakeDashboardRepository(
          telemetry: telemetryFor(status, at: dashboardTestNow),
        );
        final historyRepo = FakeHistoryRepository(initialEntries: const []);
        final gateway = FakeLocalNotificationGateway();
        final haptics = <TerraStatus>[];

        await tester.pumpWidget(
          _buildShellApp(
            dashboardRepo: dashboardRepo,
            historyRepo: historyRepo,
            gateway: gateway,
            haptics: haptics,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final dialogFinder = find.byType(StatusAlarmDialog);
        expect(dialogFinder, findsOneWidget);
        final expectedBadge = status == TerraStatus.bahaya
            ? 'PERINGATAN DARURAT · STATUS AKTIF'
            : 'PERINGATAN AKTIF · WASPADA';
        expect(
          find.descendant(of: dialogFinder, matching: find.text(expectedBadge)),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: dialogFinder,
            matching: find.byIcon(Icons.arrow_forward_rounded),
          ),
          findsNothing,
        );
        expect(haptics, [status]);
        expect(gateway.alerts, isEmpty);

        await tester.tap(
          find.descendant(of: dialogFinder, matching: find.text('Saya Mengerti')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(dialogFinder, findsNothing);

        dashboardRepo.emitTelemetry(
          telemetryFor(
            status,
            at: dashboardTestNow.add(const Duration(seconds: 1)),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(dialogFinder, findsNothing);
        expect(haptics, [status]);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        dashboardRepo.dispose();
        historyRepo.dispose();
        gateway.dispose();
      }
    },
  );

  testWidgets(
    'transisi AMAN ke WASPADA membuka pop-up, memicu haptic & notif sistem, dan tidak tertutup saat tap di luar dialog',
    (tester) async {
      final dashboardRepo = FakeDashboardRepository(
        telemetry: telemetryFor(TerraStatus.aman, at: dashboardTestNow),
      );
      final historyRepo = FakeHistoryRepository(initialEntries: const []);
      final gateway = FakeLocalNotificationGateway();
      final haptics = <TerraStatus>[];

      addTearDown(() {
        dashboardRepo.dispose();
        historyRepo.dispose();
        gateway.dispose();
      });

      await tester.pumpWidget(
        _buildShellApp(
          dashboardRepo: dashboardRepo,
          historyRepo: historyRepo,
          gateway: gateway,
          haptics: haptics,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      dashboardRepo.emitTelemetry(
        telemetryFor(TerraStatus.waspada, at: dashboardTestNow),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final dialogFinder = find.byType(StatusAlarmDialog);
      expect(dialogFinder, findsOneWidget);
      expect(
        find.descendant(
          of: dialogFinder,
          matching: find.text('Status WASPADA'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialogFinder,
          matching: find.text('PERUBAHAN STATUS · AMAN'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialogFinder,
          matching: find.byIcon(Icons.arrow_forward_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialogFinder, matching: find.text('21,7°')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialogFinder, matching: find.text('62,5%')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialogFinder, matching: find.text('0,18 g')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialogFinder, matching: find.text('LED Kuning')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialogFinder,
          matching: find.text('Buzzer: Beep 1x/detik'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialogFinder, matching: find.text('Saya Mengerti')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialogFinder,
          matching: find.text('Buka Dashboard'),
        ),
        findsNothing,
      );
      expect(haptics, [TerraStatus.waspada]);
      expect(gateway.alerts, hasLength(1));

      await tester.tapAt(const Offset(4, 4));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(dialogFinder, findsOneWidget);

      await tester.tap(
        find.descendant(of: dialogFinder, matching: find.text('Saya Mengerti')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(dialogFinder, findsNothing);
    },
  );

  testWidgets(
    'eskalasi WASPADA ke BAHAYA saat pop-up terbuka memperbarui dialog tunggal di tempat tanpa menumpuk',
    (tester) async {
      final dashboardRepo = FakeDashboardRepository(
        telemetry: telemetryFor(TerraStatus.aman, at: dashboardTestNow),
      );
      final historyRepo = FakeHistoryRepository(initialEntries: const []);
      final gateway = FakeLocalNotificationGateway();
      final haptics = <TerraStatus>[];

      addTearDown(() {
        dashboardRepo.dispose();
        historyRepo.dispose();
        gateway.dispose();
      });

      await tester.pumpWidget(
        _buildShellApp(
          dashboardRepo: dashboardRepo,
          historyRepo: historyRepo,
          gateway: gateway,
          haptics: haptics,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      dashboardRepo.emitTelemetry(
        telemetryFor(TerraStatus.waspada, at: dashboardTestNow),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Status WASPADA'), findsOneWidget);

      dashboardRepo.emitTelemetry(
        telemetryFor(
          TerraStatus.bahaya,
          at: dashboardTestNow.add(const Duration(seconds: 1)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final dialogFinder = find.byType(StatusAlarmDialog);
      expect(dialogFinder, findsOneWidget);
      expect(
        find.descendant(
          of: dialogFinder,
          matching: find.text('Status BAHAYA'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialogFinder,
          matching: find.text('Status WASPADA'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: dialogFinder,
          matching: find.text('PERINGATAN DARURAT · WASPADA'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialogFinder,
          matching: find.byIcon(Icons.arrow_forward_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialogFinder, matching: find.text('34,8°')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialogFinder, matching: find.text('83,1%')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialogFinder, matching: find.text('0,46 g')),
        findsOneWidget,
      );
      expect(haptics, [TerraStatus.waspada, TerraStatus.bahaya]);

      await tester.tap(
        find.descendant(of: dialogFinder, matching: find.text('Saya Mengerti')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(dialogFinder, findsNothing);
    },
  );

  testWidgets(
    'lintas tab dari Riwayat menampilkan Buka Dashboard dan berpindah ke Dashboard saat diketuk',
    (tester) async {
      final dashboardRepo = FakeDashboardRepository(
        telemetry: telemetryFor(TerraStatus.aman, at: dashboardTestNow),
      );
      final historyRepo = FakeHistoryRepository(initialEntries: const []);
      final gateway = FakeLocalNotificationGateway();
      final haptics = <TerraStatus>[];

      addTearDown(() {
        dashboardRepo.dispose();
        historyRepo.dispose();
        gateway.dispose();
      });

      await tester.pumpWidget(
        _buildShellApp(
          dashboardRepo: dashboardRepo,
          historyRepo: historyRepo,
          gateway: gateway,
          haptics: haptics,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await tester.tap(find.text('Riwayat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 1);

      dashboardRepo.emitTelemetry(
        telemetryFor(TerraStatus.bahaya, at: dashboardTestNow),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(StatusAlarmDialog), findsOneWidget);
      expect(find.text('Buka Dashboard'), findsOneWidget);

      await tester.tap(find.text('Buka Dashboard'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(StatusAlarmDialog), findsNothing);
      expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 0);
    },
  );

  testWidgets(
    'pembaruan telemetri live menyegarkan nilai dialog tanpa memicu haptic ulang dan memakai warna dot LED akurat',
    (tester) async {
      final dashboardRepo = FakeDashboardRepository(
        telemetry: telemetryFor(TerraStatus.aman, at: dashboardTestNow),
      );
      final historyRepo = FakeHistoryRepository(initialEntries: const []);
      final gateway = FakeLocalNotificationGateway();
      final haptics = <TerraStatus>[];

      addTearDown(() {
        dashboardRepo.dispose();
        historyRepo.dispose();
        gateway.dispose();
      });

      await tester.pumpWidget(
        _buildShellApp(
          dashboardRepo: dashboardRepo,
          historyRepo: historyRepo,
          gateway: gateway,
          haptics: haptics,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      dashboardRepo.emitTelemetry(
        RealtimeTelemetry(
          status: TerraStatus.bahaya,
          roll: 14.2,
          pitch: 34.8,
          moisture: 83.1,
          vibrationDelta: 0.46,
          ledBlue: 1,
          ledYellow: 0,
          ledRed: 0,
          buzzerActive: 0,
          timestamp: dashboardTestNow.millisecondsSinceEpoch,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final dialogFinder = find.byType(StatusAlarmDialog);
      expect(dialogFinder, findsOneWidget);
      expect(
        find.descendant(of: dialogFinder, matching: find.text('34,8°')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialogFinder, matching: find.text('LED Biru')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialogFinder, matching: find.text('Buzzer: Mati')),
        findsOneWidget,
      );
      expect(haptics, [TerraStatus.bahaya]);

      expect(
        _pillDotColor(tester, dialogFinder, 'LED Biru'),
        TerraPalette.dark.accent,
      );
      expect(
        _pillDotColor(tester, dialogFinder, 'Buzzer: Mati'),
        TerraPalette.dark.dashboard.ledOff,
      );

      dashboardRepo.emitTelemetry(
        RealtimeTelemetry(
          status: TerraStatus.bahaya,
          roll: 16.0,
          pitch: 39.2,
          moisture: 88.5,
          vibrationDelta: 0.55,
          ledBlue: 0,
          ledRed: 1,
          buzzerActive: 1,
          timestamp: dashboardTestNow
              .add(const Duration(seconds: 1))
              .millisecondsSinceEpoch,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.descendant(of: dialogFinder, matching: find.text('39,2°')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialogFinder, matching: find.text('88,5%')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialogFinder, matching: find.text('0,55 g')),
        findsOneWidget,
      );
      expect(haptics, [TerraStatus.bahaya]);
    },
  );

  testWidgets(
    'pemulihan BAHAYA ke AMAN menutup dialog yang terbuka secara otomatis tanpa barrier nyangkut',
    (tester) async {
      final dashboardRepo = FakeDashboardRepository(
        telemetry: telemetryFor(TerraStatus.aman, at: dashboardTestNow),
      );
      final historyRepo = FakeHistoryRepository(initialEntries: const []);
      final gateway = FakeLocalNotificationGateway();
      final haptics = <TerraStatus>[];

      addTearDown(() {
        dashboardRepo.dispose();
        historyRepo.dispose();
        gateway.dispose();
      });

      await tester.pumpWidget(
        _buildShellApp(
          dashboardRepo: dashboardRepo,
          historyRepo: historyRepo,
          gateway: gateway,
          haptics: haptics,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      dashboardRepo.emitTelemetry(
        telemetryFor(TerraStatus.bahaya, at: dashboardTestNow),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(StatusAlarmDialog), findsOneWidget);

      dashboardRepo.emitTelemetry(
        telemetryFor(
          TerraStatus.aman,
          at: dashboardTestNow.add(const Duration(seconds: 1)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(StatusAlarmDialog), findsNothing);

      await tester.tap(find.text('Riwayat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 1);
    },
  );

  testWidgets(
    'mengetuk notifikasi saat berada di tab Riwayat memindahkan layar ke Dashboard',
    (tester) async {
      final dashboardRepo = FakeDashboardRepository(
        telemetry: telemetryFor(TerraStatus.aman, at: dashboardTestNow),
      );
      final historyRepo = FakeHistoryRepository(initialEntries: const []);
      final gateway = FakeLocalNotificationGateway();
      final haptics = <TerraStatus>[];

      addTearDown(() {
        dashboardRepo.dispose();
        historyRepo.dispose();
        gateway.dispose();
      });

      await tester.pumpWidget(
        _buildShellApp(
          dashboardRepo: dashboardRepo,
          historyRepo: historyRepo,
          gateway: gateway,
          haptics: haptics,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await tester.tap(find.text('Riwayat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 1);

      gateway.emitTap('status:BAHAYA');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 0);
    },
  );

  testWidgets(
    'dialog dirender bersih tanpa overflow di layar 360x640 tema gelap dan terang',
    (tester) async {
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const transitionAlert = StatusAlertNotification(
        id: StatusAlertNotification.bahayaNotificationId,
        previousStatus: TerraStatus.waspada,
        currentStatus: TerraStatus.bahaya,
        title: 'TERRA · Status BAHAYA',
        body: 'Node-01 berubah dari WASPADA ke BAHAYA.',
        payload: 'status:BAHAYA',
        effectiveTiltText: '34,8°',
        moistureText: '83,1%',
        vibrationText: '0,46 g',
        ledLabel: 'LED Merah',
        ledState: TerraLed.merah,
        buzzerLabel: 'Buzzer: Kontinu',
        buzzerActive: true,
      );
      const coldStartAlert = StatusAlertNotification(
        id: StatusAlertNotification.bahayaNotificationId,
        previousStatus: null,
        currentStatus: TerraStatus.bahaya,
        title: 'TERRA · Status BAHAYA',
        body: 'Node-01 dalam kondisi BAHAYA.',
        payload: 'status:BAHAYA',
        effectiveTiltText: '34,8°',
        moistureText: '83,1%',
        vibrationText: '0,46 g',
        ledLabel: 'LED Merah',
        ledState: TerraLed.merah,
        buzzerLabel: 'Buzzer: Kontinu',
        buzzerActive: true,
      );

      for (final theme in [AppTheme.dark, AppTheme.light]) {
        for (final alert in [transitionAlert, coldStartAlert]) {
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                theme: theme,
                builder: (context, child) {
                  return MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: const TextScaler.linear(1.2)),
                    child: child!,
                  );
                },
                home: Scaffold(
                  body: StatusAlarmDialog(
                    alertOverride: alert,
                    isOnDashboard: false,
                    onOpenDashboard: () {},
                  ),
                ),
              ),
            ),
          );
          await tester.pump();

          expect(tester.takeException(), isNull);
          expect(find.text('Status BAHAYA'), findsOneWidget);
          expect(find.text('Kadar Air'), findsOneWidget);
          expect(find.text('Saya Mengerti'), findsOneWidget);
          expect(find.text('Buka Dashboard'), findsOneWidget);
          expect(
            find.textContaining('Tutup setelah memastikan kondisi aman'),
            findsOneWidget,
          );
        }
      }
    },
  );
}

Color? _pillDotColor(WidgetTester tester, Finder dialogFinder, String label) {
  final pillText = find.descendant(
    of: dialogFinder,
    matching: find.text(label),
  );
  final pillRow = find.ancestor(of: pillText, matching: find.byType(Row));
  final dotContainer = tester
      .widgetList<Container>(
        find.descendant(of: pillRow, matching: find.byType(Container)),
      )
      .firstWhere(
        (widget) =>
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle,
      );
  return (dotContainer.decoration as BoxDecoration).color;
}
