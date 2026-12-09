import 'package:flutter/material.dart';

import 'terra_palette.dart';
import 'terra_typography.dart';

/// Tema hybrid TERRA memakai palet Navy (gelap) dan Slate terang + Biru,
/// dipadukan bundel font lokal IBM Plex Sans dan JetBrains Mono untuk angka.
abstract final class AppTheme {
  static ThemeData get dark => _build(TerraPalette.dark);

  static ThemeData get light => _build(TerraPalette.light);

  static ThemeData _build(TerraPalette palette) {
    final isDark = palette.brightness == Brightness.dark;
    final onAccent = isDark ? palette.background : Colors.white;

    final colorScheme = ColorScheme(
      brightness: palette.brightness,
      primary: palette.accent,
      onPrimary: onAccent,
      secondary: palette.ctaBackground,
      onSecondary: palette.ctaForeground,
      error: palette.danger,
      onError: palette.onDangerSolid,
      surface: palette.surface,
      onSurface: palette.textPrimary,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: palette.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.background,
      fontFamily: TerraTypography.sansFamily,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: TerraTypography.sansFamily,
        bodyColor: palette.textPrimary,
        displayColor: palette.textPrimary,
      ),
      dividerColor: palette.line,
      cardColor: palette.surface,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: palette.surfaceAlt,
        contentTextStyle: TerraTypography.body(palette.textPrimary, size: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: palette.line),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
    );
  }
}
