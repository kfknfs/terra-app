import 'package:flutter/material.dart';

import 'terra_palette.dart';

/// Tema dasar Fase 0.
///
/// Tipografi masih memakai bawaan platform dan belum final sampai frame Figma
/// tersedia. Warna mengikuti token Tech Spec.
abstract final class AppTheme {
  static ThemeData get dark => _build(TerraPalette.dark);

  static ThemeData get light => _build(TerraPalette.light);

  static ThemeData _build(TerraPalette palette) {
    final onAccent = palette.brightness == Brightness.dark
        ? palette.background
        : Colors.white;
    final onDanger = palette.brightness == Brightness.dark
        ? palette.background
        : Colors.white;

    final colorScheme = ColorScheme(
      brightness: palette.brightness,
      primary: palette.accent,
      onPrimary: onAccent,
      secondary: palette.accent,
      onSecondary: onAccent,
      error: palette.danger,
      onError: onDanger,
      surface: palette.surface,
      onSurface: palette.textPrimary,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: palette.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.background,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: palette.textPrimary,
        displayColor: palette.textPrimary,
      ),
      dividerColor: palette.line,
      cardColor: palette.surface,
    );
  }
}
