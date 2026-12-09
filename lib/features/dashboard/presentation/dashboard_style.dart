import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../domain/dashboard_condition.dart';
import '../domain/realtime_telemetry.dart';

/// Warna, polaritas badge kontras tinggi, dan ikon untuk setiap kondisi Dashboard.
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

  /// Latar solid untuk stamp status hero (terverifikasi WCAG AA >= 4.83:1).
  Color solidBadgeBg(TerraPalette palette) {
    final isDark = palette.brightness == Brightness.dark;
    return switch (this) {
      DashboardCondition.aman => palette.safe,
      DashboardCondition.waspada => const Color(0xFFF59E0B),
      DashboardCondition.bahaya => palette.danger,
      DashboardCondition.dataUsang ||
      DashboardCondition.koneksiTerputus => palette.surfaceAlt,
      DashboardCondition.menungguData =>
        isDark ? palette.dashboard.waitingSoft : palette.dashboard.waitingSoft,
    };
  }

  /// Warna tinta di atas [solidBadgeBg] (terverifikasi WCAG AA >= 4.83:1).
  Color solidBadgeFg(TerraPalette palette) {
    return switch (this) {
      DashboardCondition.aman => palette.onSafeSolid,
      DashboardCondition.waspada => palette.onWarningSolid,
      DashboardCondition.bahaya => palette.onDangerSolid,
      DashboardCondition.dataUsang ||
      DashboardCondition.koneksiTerputus => palette.textPrimary,
      DashboardCondition.menungguData => palette.dashboard.waiting,
    };
  }

  IconData get icon {
    return switch (this) {
      DashboardCondition.aman => Icons.verified_user_outlined,
      DashboardCondition.waspada => Icons.warning_amber_rounded,
      DashboardCondition.bahaya => Icons.error_outline_rounded,
      DashboardCondition.dataUsang => Icons.schedule_rounded,
      DashboardCondition.koneksiTerputus => Icons.wifi_off_rounded,
      DashboardCondition.menungguData => Icons.sensors_rounded,
    };
  }
}

/// Latar halaman bersih Carbon Obsidian / Warm Field Paper tanpa tumpahan
/// gradien warna status yang mengotori keterbacaan teks.
LinearGradient dashboardPageGradient(
  TerraPalette palette,
  DashboardCondition condition,
) {
  return LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [palette.background, palette.background],
  );
}

Color dashboardLedColor(TerraPalette palette, TerraLed? led) {
  final dashboard = palette.dashboard;
  return switch (led) {
    TerraLed.biru => palette.accent,
    TerraLed.kuning => dashboard.ledYellow,
    TerraLed.merah => dashboard.ledRed,
    TerraLed.mati => dashboard.ledOff,
    null => dashboard.ledOff,
  };
}
