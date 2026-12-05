import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_view_state.dart';
import '../dashboard_style.dart';

/// Grid 2×2 nilai sensor utama.
class DashboardMetricGrid extends StatelessWidget {
  const DashboardMetricGrid({super.key, required this.state});

  final DashboardViewState state;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final condition = state.condition;
    final telemetry = state.telemetry;
    final accent = condition.accent(palette);
    final valueColor = condition.isLive
        ? palette.textPrimary
        : palette.textSecondary;
    final suffix = condition.isWaiting
        ? 'MENUNGGU'
        : (condition.isStale || condition.isOffline ? 'TERAKHIR' : null);
    final waiting = condition.isWaiting;

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _MetricCard(
                  label: 'Roll',
                  value: waiting ? '-' : formatAngle(telemetry?.roll),
                  suffix: suffix,
                  accent: accent,
                  valueColor: valueColor,
                  icon: _TiltGlyph(angle: 0, color: accent),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  label: 'Pitch',
                  value: waiting ? '-' : formatAngle(telemetry?.pitch),
                  suffix: suffix,
                  accent: accent,
                  valueColor: valueColor,
                  icon: _TiltGlyph(angle: -0.42, color: accent),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _MetricCard(
                  label: 'Kelembapan',
                  value: waiting ? '-' : formatPercent(telemetry?.moisture),
                  suffix: suffix,
                  accent: accent,
                  valueColor: valueColor,
                  icon: Icon(
                    Icons.water_drop_outlined,
                    size: 20,
                    color: accent,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  label: 'Getaran',
                  value: waiting ? '-' : formatGram(telemetry?.vibrationGrams),
                  suffix: suffix,
                  accent: accent,
                  valueColor: valueColor,
                  icon: Icon(Icons.vibration_rounded, size: 20, color: accent),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.suffix,
    required this.accent,
    required this.valueColor,
    required this.icon,
  });

  final String label;
  final String value;
  final String? suffix;
  final Color accent;
  final Color valueColor;
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.10),
                  border: Border.all(color: accent.withValues(alpha: 0.45)),
                ),
                child: icon,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.15,
                        fontWeight: FontWeight.w500,
                        color: palette.textMuted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 21,
                          height: 1,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: valueColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (suffix != null) ...[
            const SizedBox(height: 5),
            Padding(
              padding: const EdgeInsets.only(left: 49),
              child: Text(
                suffix!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: palette.textMuted,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Ikon lingkaran dengan garis miring untuk Roll/Pitch.
class _TiltGlyph extends StatelessWidget {
  const _TiltGlyph({required this.angle, required this.color});

  final double angle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(
        painter: _TiltGlyphPainter(angle: angle, color: color),
      ),
    );
  }
}

class _TiltGlyphPainter extends CustomPainter {
  const _TiltGlyphPainter({required this.angle, required this.color});

  final double angle;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 1.2;
    final ring = Paint()
      ..color = color.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(center, radius, ring);

    final line = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final dx = math.cos(angle) * radius * 0.62;
    final dy = math.sin(angle) * radius * 0.62;
    canvas.drawLine(center.translate(-dx, -dy), center.translate(dx, dy), line);
  }

  @override
  bool shouldRepaint(covariant _TiltGlyphPainter oldDelegate) {
    return oldDelegate.angle != angle || oldDelegate.color != color;
  }
}
