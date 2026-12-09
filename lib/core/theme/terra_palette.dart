import 'package:flutter/material.dart';

/// Token warna instrumen TERRA: Carbon Obsidian (gelap) & Warm Field Paper (terang).
///
/// Seluruh pasangan teks/latar terverifikasi WCAG AA (>= 4.83:1). Permukaan
/// dasar sengaja netral agar warna status fisik (AMAN, WASPADA, BAHAYA) dan
/// LED perangkat tampil jelas tanpa bentrok dengan gradien latar.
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
    background: Color(0xFF0B0D0E),
    surface: Color(0xFF131619),
    surfaceAlt: Color(0xFF1A1E23),
    line: Color(0xFF252A30),
    textPrimary: Color(0xFFF3F4F6),
    textSecondary: Color(0xFFB4BCC6),
    textMuted: Color(0xFF8D97A3),
    accent: Color(0xFF6EA8FE),
    ctaBackground: Color(0xFFF3F4F6),
    ctaForeground: Color(0xFF0B0D0E),
    safe: Color(0xFF10B981),
    safeText: Color(0xFF34D399),
    onSafeSolid: Color(0xFF0B0D0E),
    warning: Color(0xFFF59E0B),
    warningText: Color(0xFFFBBF24),
    onWarningSolid: Color(0xFF0B0D0E),
    danger: Color(0xFFDC2626),
    dangerText: Color(0xFFF87171),
    onDangerSolid: Color(0xFFFFFFFF),
  );

  static const TerraPalette light = TerraPalette(
    brightness: Brightness.light,
    background: Color(0xFFF4F2EC),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFEAE7DE),
    line: Color(0xFFDDD8CC),
    textPrimary: Color(0xFF141619),
    textSecondary: Color(0xFF3F4650),
    textMuted: Color(0xFF5A626D),
    accent: Color(0xFF1D4ED8),
    ctaBackground: Color(0xFF141619),
    ctaForeground: Color(0xFFFFFFFF),
    safe: Color(0xFF06684C),
    safeText: Color(0xFF06684C),
    onSafeSolid: Color(0xFFFFFFFF),
    warning: Color(0xFFD97706),
    warningText: Color(0xFF92400E),
    onWarningSolid: Color(0xFF141619),
    danger: Color(0xFFB91C1C),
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
    card: Color(0xFF131619),
    cardInner: Color(0xFF1A1E23),
    cardBorder: Color(0xFF252A30),
    cardShadow: Color(0x40000000),
    surfaceMuted: Color(0xFF0F1215),
    chipSurface: Color(0xFF1A1E23),
    chipBorder: Color(0xFF2A3038),
    pillSurface: Color(0xFF131619),
    pillBorder: Color(0xFF2A3038),
    navSurface: Color(0xFF0E1012),
    navBorder: Color(0xFF22272D),
    navActiveSurface: Color(0xFF1C2127),
    navInactive: Color(0xFF8D97A3),
    avatarSurface: Color(0xFF1D2228),
    avatarBorder: Color(0xFF303740),
    avatarText: Color(0xFFF3F4F6),
    logoStart: Color(0xFF3B82F6),
    logoEnd: Color(0xFF1D4ED8),
    safeSoft: Color(0xFF10261E),
    warningSoft: Color(0xFF29200E),
    dangerSoft: Color(0xFF2B1418),
    stale: Color(0xFF9AA4B0),
    staleSoft: Color(0xFF1D2126),
    offline: Color(0xFF9AA4B0),
    offlineSoft: Color(0xFF1D2126),
    waiting: Color(0xFF6EA8FE),
    waitingSoft: Color(0xFF132238),
    ledGreen: Color(0xFF34D399),
    ledYellow: Color(0xFFFBBF24),
    ledRed: Color(0xFFF87171),
    ledOff: Color(0xFF4B5563),
    chartTilt: Color(0xFF6EA8FE),
    chartMoisture: Color(0xFF2DD4BF),
    chartVibration: Color(0xFFC084FC),
    airAccent: Color(0xFFFB923C),
    chartGrid: Color(0xFF23282E),
    chartFill: Color(0xFF15292A),
    dashedBorder: Color(0xFF47505A),
    heroShadow: Color(0x40000000),
    divider: Color(0xFF252A30),
    retryButton: Color(0xFFF3F4F6),
    retryButtonText: Color(0xFF0B0D0E),
    onStatus: Color(0xFFF3F4F6),
  );

  static const TerraDashboardColors light = TerraDashboardColors(
    card: Color(0xFFFFFFFF),
    cardInner: Color(0xFFF4F2EC),
    cardBorder: Color(0xFFDDD8CC),
    cardShadow: Color(0x12141619),
    surfaceMuted: Color(0xFFF0EDE5),
    chipSurface: Color(0xFFF4F2EC),
    chipBorder: Color(0xFFD9D4C7),
    pillSurface: Color(0xFFFFFFFF),
    pillBorder: Color(0xFFDDD8CC),
    navSurface: Color(0xFFFCFBF8),
    navBorder: Color(0xFFDDD8CC),
    navActiveSurface: Color(0xFFEAE7DE),
    navInactive: Color(0xFF5A626D),
    avatarSurface: Color(0xFFEAE7DE),
    avatarBorder: Color(0xFFD2CCBE),
    avatarText: Color(0xFF141619),
    logoStart: Color(0xFF2563EB),
    logoEnd: Color(0xFF1D4ED8),
    safeSoft: Color(0xFFE6F5EE),
    warningSoft: Color(0xFFFEF3DC),
    dangerSoft: Color(0xFFFCE8E8),
    stale: Color(0xFF5A626D),
    staleSoft: Color(0xFFECE9E1),
    offline: Color(0xFF5A626D),
    offlineSoft: Color(0xFFECE9E1),
    waiting: Color(0xFF1D4ED8),
    waitingSoft: Color(0xFFE8EFFC),
    ledGreen: Color(0xFF047857),
    ledYellow: Color(0xFFD97706),
    ledRed: Color(0xFFB91C1C),
    ledOff: Color(0xFFC8C3B8),
    chartTilt: Color(0xFF1D4ED8),
    chartMoisture: Color(0xFF0F766E),
    chartVibration: Color(0xFF7C3AED),
    airAccent: Color(0xFFC2410C),
    chartGrid: Color(0xFFE5E1D6),
    chartFill: Color(0xFFDFF3F0),
    dashedBorder: Color(0xFFB8B2A6),
    heroShadow: Color(0x12141619),
    divider: Color(0xFFE5E1D6),
    retryButton: Color(0xFF141619),
    retryButtonText: Color(0xFFFFFFFF),
    onStatus: Color(0xFF141619),
  );
}

/// Warna layar masuk yang selaras penuh dengan sistem Carbon Obsidian & Field Paper.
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
    backgroundTop: Color(0xFF0B0D0E),
    backgroundMiddle: Color(0xFF101316),
    mountainFar: Color(0xFF15191D),
    mountainMid: Color(0xFF111418),
    mountainNear: Color(0xFF0E1013),
    mountainRidge: Color(0x1FF3F4F6),
    surface: Color(0xFF131619),
    surfaceBorder: Color(0xFF252A30),
    divider: Color(0xFF252A30),
    heading: Color(0xFFF3F4F6),
    body: Color(0xFFB4BCC6),
    muted: Color(0xFF8D97A3),
    footer: Color(0xFF8D97A3),
    accent: Color(0xFF6EA8FE),
    accentSoft: Color(0x1A6EA8FE),
    pillSurface: Color(0xFF131619),
    pillBorder: Color(0xFF2A3038),
    pillText: Color(0xFFB4BCC6),
    pillDot: Color(0xFF8D97A3),
    iconSurface: Color(0xFF131619),
    iconBorder: Color(0xFF2A3038),
    iconColor: Color(0xFFF3F4F6),
    buttonSurface: Color(0xFFF3F4F6),
    buttonBorder: Color(0xFFF3F4F6),
    buttonText: Color(0xFF0B0D0E),
    noteSurface: Color(0xFF1A1E23),
    noteBorder: Color(0xFF252A30),
    noteText: Color(0xFF8D97A3),
    noteIcon: Color(0xFF8D97A3),
    chipSurface: Color(0xFF1A1E23),
    chipBorder: Color(0xFF252A30),
    chipText: Color(0xFFB4BCC6),
    chipIcon: Color(0xFF8D97A3),
    cardShadow: Color(0x45000000),
  );

  static const TerraLoginColors light = TerraLoginColors(
    backgroundTop: Color(0xFFF4F2EC),
    backgroundMiddle: Color(0xFFECE8DF),
    mountainFar: Color(0xFFE7E3D9),
    mountainMid: Color(0xFFE0DBD0),
    mountainNear: Color(0xFFD8D2C5),
    mountainRidge: Color(0x24141619),
    surface: Color(0xFFFFFFFF),
    surfaceBorder: Color(0xFFDDD8CC),
    divider: Color(0xFFE5E1D6),
    heading: Color(0xFF141619),
    body: Color(0xFF3F4650),
    muted: Color(0xFF5A626D),
    footer: Color(0xFF5A626D),
    accent: Color(0xFF1D4ED8),
    accentSoft: Color(0x14141619),
    pillSurface: Color(0xFFFFFFFF),
    pillBorder: Color(0xFFDDD8CC),
    pillText: Color(0xFF3F4650),
    pillDot: Color(0xFF5A626D),
    iconSurface: Color(0xFFFFFFFF),
    iconBorder: Color(0xFFDDD8CC),
    iconColor: Color(0xFF141619),
    buttonSurface: Color(0xFF141619),
    buttonBorder: Color(0xFF141619),
    buttonText: Color(0xFFFFFFFF),
    noteSurface: Color(0xFFF4F2EC),
    noteBorder: Color(0xFFDDD8CC),
    noteText: Color(0xFF5A626D),
    noteIcon: Color(0xFF5A626D),
    chipSurface: Color(0xFFF4F2EC),
    chipBorder: Color(0xFFDDD8CC),
    chipText: Color(0xFF3F4650),
    chipIcon: Color(0xFF5A626D),
    cardShadow: Color(0x14141619),
  );
}
