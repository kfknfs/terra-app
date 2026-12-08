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
    textMuted: Color(0xFF475569),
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

  /// Token khusus Dashboard, Riwayat, dan Tentang.
  ///
  /// Warna status inti tetap memakai [safe], [warning], dan [danger]. Kelas
  /// [TerraDashboardColors] hanya menambah turunan lembut, warna kondisi
  /// non-status, serta warna grafik dan navigasi.
  TerraDashboardColors get dashboard => brightness == Brightness.dark
      ? TerraDashboardColors.dark
      : TerraDashboardColors.light;

  static TerraPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

/// Warna pendukung Dashboard dari frame Figma tema gelap dan terang.
@immutable
class TerraDashboardColors {
  const TerraDashboardColors({
    required this.card,
    required this.cardInner,
    required this.cardBorder,
    required this.cardShadow,
    required this.surfaceMuted,
    required this.chipSurface,
    required this.chipBorder,
    required this.pillSurface,
    required this.pillBorder,
    required this.navSurface,
    required this.navBorder,
    required this.navActiveSurface,
    required this.navInactive,
    required this.avatarSurface,
    required this.avatarBorder,
    required this.avatarText,
    required this.logoStart,
    required this.logoEnd,
    required this.safeSoft,
    required this.warningSoft,
    required this.dangerSoft,
    required this.stale,
    required this.staleSoft,
    required this.offline,
    required this.offlineSoft,
    required this.waiting,
    required this.waitingSoft,
    required this.ledGreen,
    required this.ledYellow,
    required this.ledRed,
    required this.ledOff,
    required this.chartTilt,
    required this.chartMoisture,
    required this.chartVibration,
    required this.airAccent,
    required this.chartGrid,
    required this.chartFill,
    required this.dashedBorder,
    required this.heroShadow,
    required this.divider,
    required this.retryButton,
    required this.retryButtonText,
    required this.onStatus,
  });

  final Color card;
  final Color cardInner;
  final Color cardBorder;
  final Color cardShadow;
  final Color surfaceMuted;
  final Color chipSurface;
  final Color chipBorder;
  final Color pillSurface;
  final Color pillBorder;
  final Color navSurface;
  final Color navBorder;
  final Color navActiveSurface;
  final Color navInactive;
  final Color avatarSurface;
  final Color avatarBorder;
  final Color avatarText;
  final Color logoStart;
  final Color logoEnd;
  final Color safeSoft;
  final Color warningSoft;
  final Color dangerSoft;
  final Color stale;
  final Color staleSoft;
  final Color offline;
  final Color offlineSoft;
  final Color waiting;
  final Color waitingSoft;
  final Color ledGreen;
  final Color ledYellow;
  final Color ledRed;
  final Color ledOff;
  final Color chartTilt;
  final Color chartMoisture;
  final Color chartVibration;
  final Color airAccent;
  final Color chartGrid;
  final Color chartFill;
  final Color dashedBorder;
  final Color heroShadow;
  final Color divider;
  final Color retryButton;
  final Color retryButtonText;

  /// Warna teks/ikon di atas bidang berwarna status.
  final Color onStatus;

  static const TerraDashboardColors dark = TerraDashboardColors(
    card: Color(0xFF111A2F),
    cardInner: Color(0xFF17223D),
    cardBorder: Color(0xFF222E4D),
    cardShadow: Color(0x33060C1C),
    surfaceMuted: Color(0xFF0C1324),
    chipSurface: Color(0xFF182742),
    chipBorder: Color(0xFF263454),
    pillSurface: Color(0xFF101A30),
    pillBorder: Color(0xFF263454),
    navSurface: Color(0xFF111A2F),
    navBorder: Color(0xFF1C2945),
    navActiveSurface: Color(0xFF1B2B4D),
    navInactive: Color(0xFF8794B5),
    avatarSurface: Color(0xFF1B2B4D),
    avatarBorder: Color(0xFF2B3B70),
    avatarText: Color(0xFFDBEAFE),
    logoStart: Color(0xFF3B82F6),
    logoEnd: Color(0xFF2563EB),
    safeSoft: Color(0xFF14352E),
    warningSoft: Color(0xFF3A2E12),
    dangerSoft: Color(0xFF3B1B25),
    stale: Color(0xFF94A3B8),
    staleSoft: Color(0xFF1B2436),
    offline: Color(0xFF94A3B8),
    offlineSoft: Color(0xFF1B2436),
    waiting: Color(0xFF60A5FA),
    waitingSoft: Color(0xFF14294A),
    ledGreen: Color(0xFF34D399),
    ledYellow: Color(0xFFFBBF24),
    ledRed: Color(0xFFFB7185),
    ledOff: Color(0xFF475569),
    chartTilt: Color(0xFF60A5FA),
    chartMoisture: Color(0xFF2DD4BF),
    chartVibration: Color(0xFFA78BFA),
    airAccent: Color(0xFFFB923C),
    chartGrid: Color(0xFF263454),
    chartFill: Color(0xFF1F3B52),
    dashedBorder: Color(0xFF475569),
    heroShadow: Color(0x33060C1C),
    divider: Color(0xFF222E4D),
    retryButton: Color(0xFF2563EB),
    retryButtonText: Color(0xFFFFFFFF),
    onStatus: Color(0xFFF1F5F9),
  );

  static const TerraDashboardColors light = TerraDashboardColors(
    card: Color(0xFFFFFFFF),
    cardInner: Color(0xFFF1F5F9),
    cardBorder: Color(0xFFE2E8F0),
    cardShadow: Color(0x142462EB),
    surfaceMuted: Color(0xFFF8FAFC),
    chipSurface: Color(0xFFF8FAFC),
    chipBorder: Color(0xFFE2E8F0),
    pillSurface: Color(0xFFFFFFFF),
    pillBorder: Color(0xFFE2E8F0),
    navSurface: Color(0xFFFFFFFF),
    navBorder: Color(0xFFE2E8F0),
    navActiveSurface: Color(0xFFE8F0FE),
    navInactive: Color(0xFF64748B),
    avatarSurface: Color(0xFFE8F0FE),
    avatarBorder: Color(0xFFBFDBFE),
    avatarText: Color(0xFF1D4ED8),
    logoStart: Color(0xFF3B82F6),
    logoEnd: Color(0xFF2563EB),
    safeSoft: Color(0xFFE7F7F0),
    warningSoft: Color(0xFFFEF4E2),
    dangerSoft: Color(0xFFFDE8EC),
    stale: Color(0xFF64748B),
    staleSoft: Color(0xFFEEF2F7),
    offline: Color(0xFF64748B),
    offlineSoft: Color(0xFFEEF2F7),
    waiting: Color(0xFF2563EB),
    waitingSoft: Color(0xFFE8F0FE),
    ledGreen: Color(0xFF059669),
    ledYellow: Color(0xFFD97706),
    ledRed: Color(0xFFE11D48),
    ledOff: Color(0xFFCBD5E1),
    chartTilt: Color(0xFF2563EB),
    chartMoisture: Color(0xFF0D9488),
    chartVibration: Color(0xFF7C3AED),
    airAccent: Color(0xFFEA580C),
    chartGrid: Color(0xFFE2E8F0),
    chartFill: Color(0xFFD5F5F0),
    dashedBorder: Color(0xFFCBD5E1),
    heroShadow: Color(0x142462EB),
    divider: Color(0xFFE2E8F0),
    retryButton: Color(0xFF2563EB),
    retryButtonText: Color(0xFFFFFFFF),
    onStatus: Color(0xFF0F172A),
  );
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
