import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/core/theme/terra_palette.dart';
import 'package:terra/core/widgets/terra_skeleton.dart';
import 'package:terra/features/about/domain/app_changelog.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/auth/presentation/login_screen.dart';
import 'package:terra/features/dashboard/domain/dashboard_condition.dart';
import 'package:terra/features/dashboard/domain/dashboard_view_state.dart';
import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/presentation/dashboard_screen.dart';
import 'package:terra/features/dashboard/presentation/dashboard_style.dart';
import 'package:terra/features/dashboard/presentation/widgets/dashboard_trend_chart.dart';
import 'package:terra/features/dashboard/presentation/widgets/terra_slope_clinometer.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';

import '../support/dashboard_fixtures.dart';
import '../support/fake_dashboard_repository.dart';

double _relativeLuminance(Color c) {
  double lin(double channel) {
    return channel <= 0.03928
        ? channel / 12.92
        : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
}

double _contrastRatio(Color a, Color b) {
  final l1 = _relativeLuminance(a);
  final l2 = _relativeLuminance(b);
  final hi = math.max(l1, l2);
  final lo = math.min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('seluruh pasangan warna Carbon Obsidian & Field Paper lolos WCAG AA >= 4.5:1', () {
    for (final palette in [TerraPalette.dark, TerraPalette.light]) {
      expect(_contrastRatio(palette.textPrimary, palette.background), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(palette.textPrimary, palette.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(palette.textSecondary, palette.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(palette.textMuted, palette.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(palette.textMuted, palette.surfaceAlt), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(palette.safeText, palette.surfaceAlt), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(palette.warningText, palette.surfaceAlt), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(palette.dangerText, palette.surfaceAlt), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(palette.ctaForeground, palette.ctaBackground), greaterThanOrEqualTo(4.5));

      for (final condition in DashboardCondition.values) {
        final badgeRatio = _contrastRatio(
          condition.solidBadgeFg(palette),
          condition.solidBadgeBg(palette),
        );
        expect(
          badgeRatio,
          greaterThanOrEqualTo(4.5),
          reason: '${palette.brightness} solid badge for $condition = $badgeRatio',
        );
      }
    }
  });

  testWidgets('TerraHistorySkeletonList memakai tepat satu TerraShimmerScope bersama', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(body: TerraHistorySkeletonList()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(TerraShimmerScope), findsOneWidget);
    expect(find.byType(TerraSkeletonBox), findsAtLeastNWidgets(10));
    expect(tester.takeException(), isNull);
  });

  testWidgets('TerraSlopeClinometer menggeser batas BAHAYA 16 deg -> 14 deg saat tanah BASAH', (
    tester,
  ) async {
    final wetTelemetry = telemetryFor(TerraStatus.bahaya);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: TerraSlopeClinometer(
              condition: DashboardCondition.bahaya,
              telemetry: wetTelemetry,
            ),
          ),
        ),
      ),
    );
    expect(find.text('BAHAYA >= 14,0° (Basah)'), findsOneWidget);

    final dampTelemetry = RealtimeTelemetry(
      status: TerraStatus.aman,
      roll: 1.2,
      pitch: 2.0,
      moisture: 42.0,
      soilZone: TerraSoilZone.lembap,
      vibrationDelta: 0.01,
      timestamp: dashboardTestNow.millisecondsSinceEpoch,
    );
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: TerraSlopeClinometer(
              condition: DashboardCondition.aman,
              telemetry: dampTelemetry,
            ),
          ),
        ),
      ),
    );
    expect(find.text('BAHAYA >= 16,0°'), findsOneWidget);
  });

  testWidgets('tombol info di Hero membuka bottom sheet Arti Status', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.waspada),
    );
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(repo),
          clockProvider.overrideWithValue(() => dashboardTestNow),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: DashboardScreen(user: MockAuthRepository.mockUser),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Arti Status'), findsNothing);
    await tester.tap(find.byTooltip('Arti Status'));
    await tester.pumpAndSettle();

    expect(find.text('Arti Status'), findsOneWidget);
    expect(find.text('Saat ini'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DashboardTrendChart mendukung touch-to-scrub tanpa error', (
    tester,
  ) async {
    final points = [
      TrendPoint(
        timestamp: dashboardTestNow.subtract(const Duration(minutes: 3)),
        tilt: 4.5,
        moisture: 52.0,
        vibration: 0.05,
      ),
      TrendPoint(
        timestamp: dashboardTestNow.subtract(const Duration(minutes: 1)),
        tilt: 12.8,
        moisture: 74.0,
        vibration: 0.24,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: SizedBox(
            width: 340,
            child: DashboardTrendChart(
              points: points,
              windowEnd: dashboardTestNow,
            ),
          ),
        ),
      ),
    );

    expect(
      find.textContaining('Sentuh atau geser grafik'),
      findsOneWidget,
    );
    await tester.tapAt(const Offset(240, 80));
    await tester.pump();

    expect(find.textContaining('Miring'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LoginScreen bebas pil palsu Sistem Aktif dan memakai versi dinamis', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: AppTheme.dark, home: const LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sistem Aktif'), findsNothing);
    expect(find.textContaining('v1.0'), findsNothing);
    expect(find.text('NODE-01 · LEWS'), findsOneWidget);
    expect(
      find.textContaining(AppVersionMeta.displayVersion),
      findsOneWidget,
    );
  });
}
