import 'package:flutter/material.dart';

/// Token warna TERRA dari Tech Spec.
///
/// Nilai jarak, radius, dan tipografi belum ditetapkan karena frame Figma
/// belum tersedia. Jangan menganggap token selain warna sebagai final.
@immutable
class TerraPalette {
  const TerraPalette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.line,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.safe,
    required this.safeText,
    required this.warning,
    required this.warningText,
    required this.danger,
    required this.dangerText,
  });

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color line;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color safe;
  final Color safeText;
  final Color warning;
  final Color warningText;
  final Color danger;
  final Color dangerText;

  static const TerraPalette dark = TerraPalette(
    brightness: Brightness.dark,
    background: Color(0xFF080D1A),
    surface: Color(0xFF111A2F),
    surfaceAlt: Color(0xFF17223D),
    line: Color(0xFF222E4D),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFFB6C2DA),
    textMuted: Color(0xFF8794B5),
    accent: Color(0xFF60A5FA),
    safe: Color(0xFF34D399),
    safeText: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    warningText: Color(0xFFFBBF24),
    danger: Color(0xFFFB7185),
    dangerText: Color(0xFFFB7185),
  );

  static const TerraPalette light = TerraPalette(
    brightness: Brightness.light,
    background: Color(0xFFF1F5F9),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF1F5F9),
    line: Color(0xFFE2E8F0),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF334155),
    textMuted: Color(0xFF64748B),
    accent: Color(0xFF2563EB),
    safe: Color(0xFF059669),
    safeText: Color(0xFF047857),
    warning: Color(0xFFD97706),
    warningText: Color(0xFFB45309),
    danger: Color(0xFFE11D48),
    dangerText: Color(0xFFBE123C),
  );

  static TerraPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}
