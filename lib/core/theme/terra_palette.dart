import 'package:flutter/material.dart';

/// Token warna TERRA dari Tech Spec dan frame Figma.
///
/// Nilai jarak, radius, dan tipografi layar login berada di widget masing-masing
/// agar perubahan desain login tidak menggeser token layar lain.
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

  /// Token khusus layar login. Dipisah dari token inti agar penambahan desain
  /// login tidak mengubah kontrak warna yang sudah dipakai layar lain.
  TerraLoginColors get login => brightness == Brightness.dark
      ? TerraLoginColors.dark
      : TerraLoginColors.light;

  static TerraPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

/// Warna layar login dari frame Figma `login gelap` dan `login terang`.
@immutable
class TerraLoginColors {
  const TerraLoginColors({
    required this.backgroundTop,
    required this.backgroundMiddle,
    required this.mountainFar,
    required this.mountainMid,
    required this.mountainNear,
    required this.mountainRidge,
    required this.surface,
    required this.surfaceBorder,
    required this.divider,
    required this.heading,
    required this.body,
    required this.muted,
    required this.footer,
    required this.accent,
    required this.accentSoft,
    required this.pillSurface,
    required this.pillBorder,
    required this.pillText,
    required this.pillDot,
    required this.iconSurface,
    required this.iconBorder,
    required this.iconColor,
    required this.buttonSurface,
    required this.buttonBorder,
    required this.buttonText,
    required this.noteSurface,
    required this.noteBorder,
    required this.noteText,
    required this.noteIcon,
    required this.chipSurface,
    required this.chipBorder,
    required this.chipText,
    required this.chipIcon,
    required this.cardShadow,
  });

  final Color backgroundTop;
  final Color backgroundMiddle;
  final Color mountainFar;
  final Color mountainMid;
  final Color mountainNear;
  final Color mountainRidge;
  final Color surface;
  final Color surfaceBorder;
  final Color divider;
  final Color heading;
  final Color body;
  final Color muted;
  final Color footer;
  final Color accent;
  final Color accentSoft;
  final Color pillSurface;
  final Color pillBorder;
  final Color pillText;
  final Color pillDot;
  final Color iconSurface;
  final Color iconBorder;
  final Color iconColor;
  final Color buttonSurface;
  final Color buttonBorder;
  final Color buttonText;
  final Color noteSurface;
  final Color noteBorder;
  final Color noteText;
  final Color noteIcon;
  final Color chipSurface;
  final Color chipBorder;
  final Color chipText;
  final Color chipIcon;
  final Color cardShadow;

  static const TerraLoginColors dark = TerraLoginColors(
    backgroundTop: Color(0xFF0A1228),
    backgroundMiddle: Color(0xFF17254C),
    mountainFar: Color(0xFF172249),
    mountainMid: Color(0xFF101B3C),
    mountainNear: Color(0xFF0D1531),
    mountainRidge: Color(0x3360A5F9),
    surface: Color(0xFF131F42),
    surfaceBorder: Color(0xFF212F5D),
    divider: Color(0xFF212F5D),
    heading: Color(0xFFF0F4F9),
    body: Color(0xFF93A3B8),
    muted: Color(0xFF8794B5),
    footer: Color(0xFF93A3B8),
    accent: Color(0xFF60A5F9),
    accentSoft: Color(0x3360A5F9),
    pillSurface: Color(0xFF101D3E),
    pillBorder: Color(0xFF212F5D),
    pillText: Color(0xFFF0F4F9),
    pillDot: Color(0xFF60A5F9),
    iconSurface: Color(0xFF101C3D),
    iconBorder: Color(0xFF212F5D),
    iconColor: Color(0xFFF0F4F9),
    buttonSurface: Color(0xFF1A2850),
    buttonBorder: Color(0xFF2B3B70),
    buttonText: Color(0xFFF0F4F9),
    noteSurface: Color(0xFF162650),
    noteBorder: Color(0xFF1C2B57),
    noteText: Color(0xFF93A3B8),
    noteIcon: Color(0xFF60A5F9),
    chipSurface: Color(0xFF0F1A38),
    chipBorder: Color(0xFF212F5D),
    chipText: Color(0xFF93A3B8),
    chipIcon: Color(0xFF60A5F9),
    cardShadow: Color(0x33060C1C),
  );

  static const TerraLoginColors light = TerraLoginColors(
    backgroundTop: Color(0xFFEAF1FF),
    backgroundMiddle: Color(0xFFDFEAFD),
    mountainFar: Color(0xFFE3EEFE),
    mountainMid: Color(0xFFCFE1FB),
    mountainNear: Color(0xFFC6DBFA),
    mountainRidge: Color(0x66FFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceBorder: Color(0xFFE1E9FE),
    divider: Color(0xFFE1E9FE),
    heading: Color(0xFF0F162A),
    body: Color(0xFF465469),
    muted: Color(0xFF64748B),
    footer: Color(0xFF465469),
    accent: Color(0xFF2462EB),
    accentSoft: Color(0x1F2462EB),
    pillSurface: Color(0xFFFFFFFF),
    pillBorder: Color(0xFFD6E2FF),
    pillText: Color(0xFF0F162A),
    pillDot: Color(0xFF3B82F6),
    iconSurface: Color(0xFFFFFFFF),
    iconBorder: Color(0xFFD6E2FF),
    iconColor: Color(0xFF0F162A),
    buttonSurface: Color(0xFFFFFFFF),
    buttonBorder: Color(0xFFD6E2FF),
    buttonText: Color(0xFF0F162A),
    noteSurface: Color(0xFFF2F5FD),
    noteBorder: Color(0xFFE1E9FE),
    noteText: Color(0xFF465469),
    noteIcon: Color(0xFF2462EB),
    chipSurface: Color(0xFFF4F8FF),
    chipBorder: Color(0xFFD6E2FF),
    chipText: Color(0xFF465469),
    chipIcon: Color(0xFF2462EB),
    cardShadow: Color(0x142462EB),
  );
}
