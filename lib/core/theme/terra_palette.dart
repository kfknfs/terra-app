import 'package:flutter/material.dart';

/// Token warna hybrid TERRA: Navy/Slate nyaman dipandang dengan aksen Biru
/// serta permukaan instrumen kontras tinggi terverifikasi WCAG AA (>= 4.83:1).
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
    required this.ctaBackground,
    required this.ctaForeground,
    required this.safe,
    required this.safeText,
    required this.onSafeSolid,
    required this.warning,
    required this.warningText,
    required this.onWarningSolid,
    required this.danger,
    required this.dangerText,
    required this.onDangerSolid,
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
  final Color ctaBackground;
  final Color ctaForeground;
  final Color safe;
  final Color safeText;
  final Color onSafeSolid;
  final Color warning;
  final Color warningText;
  final Color onWarningSolid;
  final Color danger;
  final Color dangerText;
  final Color onDangerSolid;

  static const TerraPalette dark = TerraPalette(
    brightness: Brightness.dark,
    background: Color(0xFF080D1A),
    surface: Color(0xFF111A2F),
    surfaceAlt: Color(0xFF17223D),
    line: Color(0xFF243252),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFFB8C5DF),
    textMuted: Color(0xFF91A0BE),
    accent: Color(0xFF60A5FA),
    ctaBackground: Color(0xFF2563EB),
    ctaForeground: Color(0xFFFFFFFF),
    safe: Color(0xFF10B981),
    safeText: Color(0xFF34D399),
    onSafeSolid: Color(0xFF06131A),
    warning: Color(0xFFF59E0B),
    warningText: Color(0xFFFBBF24),
    onWarningSolid: Color(0xFF080D1A),
    danger: Color(0xFFDC2626),
    dangerText: Color(0xFFFCA5A5),
    onDangerSolid: Color(0xFFFFFFFF),
  );

  static const TerraPalette light = TerraPalette(
    brightness: Brightness.light,
    background: Color(0xFFF1F5F9),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFEDF2F8),
    line: Color(0xFFD8E1EE),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF334155),
    textMuted: Color(0xFF475569),
    accent: Color(0xFF2563EB),
    ctaBackground: Color(0xFF2563EB),
    ctaForeground: Color(0xFFFFFFFF),
    safe: Color(0xFF047857),
    safeText: Color(0xFF047857),
    onSafeSolid: Color(0xFFFFFFFF),
    warning: Color(0xFFD97706),
    warningText: Color(0xFF92400E),
    onWarningSolid: Color(0xFF0F172A),
    danger: Color(0xFFC81E1E),
    dangerText: Color(0xFFB91C1C),
    onDangerSolid: Color(0xFFFFFFFF),
  );

  TerraLoginColors get login => brightness == Brightness.dark
      ? TerraLoginColors.dark
      : TerraLoginColors.light;

  TerraDashboardColors get dashboard => brightness == Brightness.dark
      ? TerraDashboardColors.dark
      : TerraDashboardColors.light;

  static TerraPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

/// Warna pendukung permukaan instrumen Dashboard, Riwayat, Asisten, dan Tentang.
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
  final Color onStatus;

  static const TerraDashboardColors dark = TerraDashboardColors(
    card: Color(0xFF111A2F),
    cardInner: Color(0xFF17223D),
    cardBorder: Color(0xFF243252),
    cardShadow: Color(0x40040814),
    surfaceMuted: Color(0xFF0D1527),
    chipSurface: Color(0xFF17223D),
    chipBorder: Color(0xFF273759),
    pillSurface: Color(0xFF111A2F),
    pillBorder: Color(0xFF273759),
    navSurface: Color(0xFF0C1324),
    navBorder: Color(0xFF1E2B47),
    navActiveSurface: Color(0xFF182542),
    navInactive: Color(0xFF8E9DBB),
    avatarSurface: Color(0xFF1A2847),
    avatarBorder: Color(0xFF2D406B),
    avatarText: Color(0xFFF1F5F9),
    logoStart: Color(0xFF3B82F6),
    logoEnd: Color(0xFF1D4ED8),
    safeSoft: Color(0xFF0E2926),
    warningSoft: Color(0xFF2B2111),
    dangerSoft: Color(0xFF2D1520),
    stale: Color(0xFF94A3B8),
    staleSoft: Color(0xFF1A2438),
    offline: Color(0xFF94A3B8),
    offlineSoft: Color(0xFF1A2438),
    waiting: Color(0xFF93C5FD),
    waitingSoft: Color(0xFF162749),
    ledGreen: Color(0xFF34D399),
    ledYellow: Color(0xFFFBBF24),
    ledRed: Color(0xFFF87171),
    ledOff: Color(0xFF475569),
    chartTilt: Color(0xFF60A5FA),
    chartMoisture: Color(0xFF2DD4BF),
    chartVibration: Color(0xFFC084FC),
    airAccent: Color(0xFFFB923C),
    chartGrid: Color(0xFF1F2D4A),
    chartFill: Color(0xFF14283D),
    dashedBorder: Color(0xFF43567A),
    heroShadow: Color(0x45040814),
    divider: Color(0xFF243252),
    retryButton: Color(0xFF2563EB),
    retryButtonText: Color(0xFFFFFFFF),
    onStatus: Color(0xFFF1F5F9),
  );

  static const TerraDashboardColors light = TerraDashboardColors(
    card: Color(0xFFFFFFFF),
    cardInner: Color(0xFFEDF2F8),
    cardBorder: Color(0xFFD8E1EE),
    cardShadow: Color(0x120F172A),
    surfaceMuted: Color(0xFFE8EEF6),
    chipSurface: Color(0xFFEDF2F8),
    chipBorder: Color(0xFFCBD5E1),
    pillSurface: Color(0xFFFFFFFF),
    pillBorder: Color(0xFFD8E1EE),
    navSurface: Color(0xFFFFFFFF),
    navBorder: Color(0xFFE2E8F0),
    navActiveSurface: Color(0xFFE8F0FE),
    navInactive: Color(0xFF64748B),
    avatarSurface: Color(0xFFE8F0FE),
    avatarBorder: Color(0xFFBFDBFE),
    avatarText: Color(0xFF1D4ED8),
    logoStart: Color(0xFF2563EB),
    logoEnd: Color(0xFF1D4ED8),
    safeSoft: Color(0xFFE6F6EF),
    warningSoft: Color(0xFFFEF3DC),
    dangerSoft: Color(0xFFFDE8E8),
    stale: Color(0xFF475569),
    staleSoft: Color(0xFFE8EEF6),
    offline: Color(0xFF475569),
    offlineSoft: Color(0xFFE8EEF6),
    waiting: Color(0xFF1D4ED8),
    waitingSoft: Color(0xFFE6F0FE),
    ledGreen: Color(0xFF047857),
    ledYellow: Color(0xFFD97706),
    ledRed: Color(0xFFC81E1E),
    ledOff: Color(0xFFCBD5E1),
    chartTilt: Color(0xFF2563EB),
    chartMoisture: Color(0xFF0F766E),
    chartVibration: Color(0xFF7C3AED),
    airAccent: Color(0xFFC2410C),
    chartGrid: Color(0xFFE2E8F0),
    chartFill: Color(0xFFDCF2F0),
    dashedBorder: Color(0xFF94A3B8),
    heroShadow: Color(0x140F172A),
    divider: Color(0xFFE2E8F0),
    retryButton: Color(0xFF2563EB),
    retryButtonText: Color(0xFFFFFFFF),
    onStatus: Color(0xFF0F172A),
  );
}

/// Warna layar masuk bertema Navy/Slate + Biru desain awal TERRA.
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
    backgroundTop: Color(0xFF080D1A),
    backgroundMiddle: Color(0xFF0C152B),
    mountainFar: Color(0xFF132245),
    mountainMid: Color(0xFF101D3D),
    mountainNear: Color(0xFF0C1630),
    mountainRidge: Color(0x3360A5FA),
    surface: Color(0xFF111A2F),
    surfaceBorder: Color(0xFF243252),
    divider: Color(0xFF243252),
    heading: Color(0xFFF1F5F9),
    body: Color(0xFFB8C5DF),
    muted: Color(0xFF91A0BE),
    footer: Color(0xFF91A0BE),
    accent: Color(0xFF60A5FA),
    accentSoft: Color(0x2660A5FA),
    pillSurface: Color(0xFF101D3E),
    pillBorder: Color(0xFF243252),
    pillText: Color(0xFFF1F5F9),
    pillDot: Color(0xFF60A5FA),
    iconSurface: Color(0xFF101C3D),
    iconBorder: Color(0xFF243252),
    iconColor: Color(0xFFF1F5F9),
    buttonSurface: Color(0xFF1A2850),
    buttonBorder: Color(0xFF2D406B),
    buttonText: Color(0xFFF1F5F9),
    noteSurface: Color(0xFF162650),
    noteBorder: Color(0xFF243252),
    noteText: Color(0xFFB8C5DF),
    noteIcon: Color(0xFF60A5FA),
    chipSurface: Color(0xFF111D3A),
    chipBorder: Color(0xFF243252),
    chipText: Color(0xFFB8C5DF),
    chipIcon: Color(0xFF60A5FA),
    cardShadow: Color(0x33040814),
  );

  static const TerraLoginColors light = TerraLoginColors(
    backgroundTop: Color(0xFFEAF1FF),
    backgroundMiddle: Color(0xFFDFEAFD),
    mountainFar: Color(0xFFE3EEFE),
    mountainMid: Color(0xFFCFE1FB),
    mountainNear: Color(0xFFC6DBFA),
    mountainRidge: Color(0x66FFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceBorder: Color(0xFFD8E1EE),
    divider: Color(0xFFE2E8F0),
    heading: Color(0xFF0F172A),
    body: Color(0xFF334155),
    muted: Color(0xFF475569),
    footer: Color(0xFF475569),
    accent: Color(0xFF2563EB),
    accentSoft: Color(0x1F2563EB),
    pillSurface: Color(0xFFFFFFFF),
    pillBorder: Color(0xFFD6E2FF),
    pillText: Color(0xFF0F172A),
    pillDot: Color(0xFF2563EB),
    iconSurface: Color(0xFFFFFFFF),
    iconBorder: Color(0xFFD6E2FF),
    iconColor: Color(0xFF0F172A),
    buttonSurface: Color(0xFFFFFFFF),
    buttonBorder: Color(0xFFD6E2FF),
    buttonText: Color(0xFF0F172A),
    noteSurface: Color(0xFFF2F5FD),
    noteBorder: Color(0xFFE1E9FE),
    noteText: Color(0xFF475569),
    noteIcon: Color(0xFF2563EB),
    chipSurface: Color(0xFFF4F8FF),
    chipBorder: Color(0xFFD6E2FF),
    chipText: Color(0xFF334155),
    chipIcon: Color(0xFF2563EB),
    cardShadow: Color(0x142563EB),
  );
}
