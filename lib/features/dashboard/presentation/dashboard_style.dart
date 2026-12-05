import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../domain/dashboard_condition.dart';
import '../domain/realtime_telemetry.dart';

/// Warna dan ikon turunan untuk setiap kondisi Dashboard.
extension DashboardConditionStyle on DashboardCondition {
  Color accent(TerraPalette palette) {
    final dashboard = palette.dashboard;
    return switch (this) {
      DashboardCondition.aman => palette.safe,
      DashboardCondition.waspada => palette.warning,
      DashboardCondition.bahaya => palette.danger,
      DashboardCondition.dataUsang => dashboard.stale,
      DashboardCondition.koneksiTerputus => dashboard.offline,
      DashboardCondition.menungguData => dashboard.waiting,
    };
  }

  Color textColor(TerraPalette palette) {
    final dashboard = palette.dashboard;
    return switch (this) {
      DashboardCondition.aman => palette.safeText,
      DashboardCondition.waspada => palette.warningText,
      DashboardCondition.bahaya => palette.dangerText,
      DashboardCondition.dataUsang => dashboard.stale,
      DashboardCondition.koneksiTerputus => dashboard.offline,
      DashboardCondition.menungguData => dashboard.waiting,
    };
  }

  Color soft(TerraPalette palette) {
    final dashboard = palette.dashboard;
    return switch (this) {
      DashboardCondition.aman => dashboard.safeSoft,
      DashboardCondition.waspada => dashboard.warningSoft,
      DashboardCondition.bahaya => dashboard.dangerSoft,
      DashboardCondition.dataUsang => dashboard.staleSoft,
      DashboardCondition.koneksiTerputus => dashboard.offlineSoft,
      DashboardCondition.menungguData => dashboard.waitingSoft,
    };
  }

  IconData get icon {
    return switch (this) {
      DashboardCondition.aman => Icons.verified_user_rounded,
      DashboardCondition.waspada => Icons.warning_amber_rounded,
      DashboardCondition.bahaya => Icons.error_outline_rounded,
      DashboardCondition.dataUsang => Icons.schedule_rounded,
      DashboardCondition.koneksiTerputus => Icons.wifi_off_rounded,
      DashboardCondition.menungguData => Icons.hourglass_empty_rounded,
    };
  }
}

/// Gradien hero yang mengikuti warna kondisi.
LinearGradient dashboardHeroGradient(
  TerraPalette palette,
  DashboardCondition condition,
) {
  final accent = condition.accent(palette);
  final dark = palette.brightness == Brightness.dark;

  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: const [0, 0.55, 1],
    colors: [
      Color.alphaBlend(
        accent.withValues(alpha: dark ? 0.58 : 0.62),
        palette.surface,
      ),
      Color.alphaBlend(
        accent.withValues(alpha: dark ? 0.24 : 0.30),
        palette.surface,
      ),
      Color.alphaBlend(
        accent.withValues(alpha: dark ? 0.07 : 0.08),
        palette.surface,
      ),
    ],
  );
}

/// Gradien latar halaman: warna kondisi memudar ke latar tema.
LinearGradient dashboardPageGradient(
  TerraPalette palette,
  DashboardCondition condition,
) {
  final accent = condition.accent(palette);
  final dark = palette.brightness == Brightness.dark;
  final tint = Color.alphaBlend(
    accent.withValues(alpha: dark ? 0.24 : 0.20),
    palette.background,
  );

  return LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: const [0, 0.38],
    colors: [tint, palette.background],
  );
}

Color dashboardLedColor(TerraPalette palette, TerraLed? led) {
  final dashboard = palette.dashboard;
  return switch (led) {
    TerraLed.hijau => dashboard.ledGreen,
    TerraLed.kuning => dashboard.ledYellow,
    TerraLed.merah => dashboard.ledRed,
    TerraLed.mati => dashboard.ledOff,
    null => dashboard.ledOff,
  };
}
