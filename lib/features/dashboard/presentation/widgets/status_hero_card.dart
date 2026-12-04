import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../data/models/node_status.dart';
import '../../../../data/models/reading.dart';

/// Kartu hero utama "KETERANGAN BAHAYA" mengikuti desain Figma TERRA.
///
/// Memakai gradasi vertikal halus, badge ikon 3-cincin konsentris (76x76),
/// serta chip kapsul bertitik warna untuk indikator LED dan Buzzer.
/// Saat belum ada pembacaan valid, kartu memakai garis putus-putus dan tidak
/// pernah menampilkan status AMAN.
class StatusHeroCard extends StatelessWidget {
  const StatusHeroCard({
    super.key,
    required this.reading,
    required this.isMockMode,
  });

  final Reading? reading;
  final bool isMockMode;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final status = reading?.status;

    if (reading == null || status == null) {
      return _buildWaitingCard(palette, isDark);
    }

    final (accent, textColor, icon, topColor, bottomColor) = switch (status) {
      NodeStatus.aman => (
        palette.safe,
        palette.safeText,
        Icons.verified_user_outlined,
        isDark ? const Color(0xFF165146) : const Color(0xFFADD3CD),
        isDark ? const Color(0xFF102132) : const Color(0xFFF1F7F5),
      ),
      NodeStatus.waspada => (
        palette.warning,
        palette.warningText,
        Icons.warning_amber_rounded,
        isDark ? const Color(0xFF5C4A1D) : const Color(0xFFDECBB6),
        isDark ? const Color(0xFF1A202C) : const Color(0xFFFBF6F1),
      ),
      NodeStatus.bahaya => (
        palette.danger,
        palette.dangerText,
        Icons.error_outline_rounded,
        isDark ? const Color(0xFF5C2F3E) : const Color(0xFFE0B6C5),
        isDark ? const Color(0xFF1A1C31) : const Color(0xFFFBF2F3),
      ),
    };

    final ledText = SensorLabels.ledLabel(
      ledBlue: reading!.ledBlue,
      ledYellow: reading!.ledYellow,
      ledRed: reading!.ledRed,
    );
    final buzzerText = SensorLabels.buzzerLabel(
      buzzerActive: reading!.buzzerActive,
      status: status,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topColor, bottomColor],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.40 : 0.38),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'KETERANGAN BAHAYA',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        status.label,
                        maxLines: 1,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                          height: 1.02,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _ConcentricStatusBadge(
                accent: accent,
                icon: icon,
                isDark: isDark,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            status.deskripsiHero,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _DotPillChip(
                dotColor: _ledDotColor(reading!, palette),
                label: ledText,
                isDark: isDark,
              ),
              _DotPillChip(
                dotColor: reading!.buzzerActive ? accent : palette.safe,
                label: buzzerText,
                isDark: isDark,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWaitingCard(TerraPalette palette, bool isDark) {
    final topColor = isDark ? const Color(0xFF1F3556) : const Color(0xFFBCCCEA);
    final bottomColor = isDark
        ? const Color(0xFF1A2845)
        : const Color(0xFFE6EDF8);
    final sourceLabel = isMockMode ? 'Mode Mock: aktif' : 'Firebase: terhubung';

    return CustomPaint(
      foregroundPainter: _DashedRRectPainter(
        color: palette.accent.withValues(alpha: isDark ? 0.48 : 0.45),
        radius: 22,
        strokeWidth: 1.2,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [topColor, bottomColor],
          ),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KETERANGAN BAHAYA',
                        style: TextStyle(
                          color: palette.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'MENUNGGU DATA',
                        style: TextStyle(
                          color: palette.accent,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                          height: 1.06,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _ConcentricStatusBadge(
                  accent: palette.accent,
                  icon: Icons.hourglass_empty_rounded,
                  isDark: isDark,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Menghubungkan ke sumber data dan menunggu pembacaan sensor pertama dari node.',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _DotPillChip(
                  dotColor: palette.safe,
                  label: sourceLabel,
                  isDark: isDark,
                ),
                _DotPillChip(
                  dotColor: palette.warning,
                  label: 'Node: menunggu',
                  isDark: isDark,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _ledDotColor(Reading reading, TerraPalette palette) {
    if (reading.ledRed) {
      return palette.danger;
    }
    if (reading.ledYellow) {
      return palette.warning;
    }
    if (reading.ledBlue) {
      return palette.accent;
    }
    return palette.textMuted;
  }
}

/// Badge 3-cincin konsentris (76 / 58 / 40) dari frame Figma Dashboard.
class _ConcentricStatusBadge extends StatelessWidget {
  const _ConcentricStatusBadge({
    required this.accent,
    required this.icon,
    required this.isDark,
  });

  final Color accent;
  final IconData icon;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final iconColor = isDark ? const Color(0xFF080D1A) : Colors.white;

    return SizedBox.square(
      dimension: 76,
      child: Center(
        child: Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accent.withValues(alpha: 0.10),
          ),
          child: Center(
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.18),
              ),
              child: Center(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent,
                  ),
                  child: Icon(icon, size: 22, color: iconColor),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip kapsul dengan titik status 7px sesuai frame Figma.
class _DotPillChip extends StatelessWidget {
  const _DotPillChip({
    required this.dotColor,
    required this.label,
    required this.isDark,
  });

  final Color dotColor;
  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.07)
            : Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : Colors.black.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Menggambar tepi putus-putus membulat untuk kartu status Menunggu Data.
class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
  });

  final Color color;
  final double radius;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dashLength = 6.0;
    const dashGap = 4.0;

    for (final ui.PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashLength + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
