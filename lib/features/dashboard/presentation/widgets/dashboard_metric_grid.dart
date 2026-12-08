import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/motion/terra_motion.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_view_state.dart';
import '../dashboard_style.dart';

/// Grid 2x2 nilai sensor utama dengan keselarasan ikon dan transisi halus.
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
                  icon: _TiltDialGlyph(
                    angleDegrees: waiting ? null : telemetry?.roll,
                    isPitch: false,
                    color: accent,
                  ),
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
                  icon: _TiltDialGlyph(
                    angleDegrees: waiting ? null : telemetry?.pitch,
                    isPitch: true,
                    color: accent,
                  ),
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
                    Icons.water_drop_rounded,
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
    final duration = TerraMotion.duration(context, TerraMotion.tab);

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              AnimatedContainer(
                duration: duration,
                curve: TerraMotion.curveOut,
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  color: accent.withValues(alpha: 0.12),
                  border: Border.all(color: accent.withValues(alpha: 0.24)),
                ),
                child: icon,
              ),
              const SizedBox(width: 10),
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
              padding: const EdgeInsets.only(left: 50),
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

/// Ikon inklinometer presisi untuk Roll (horisontal) & Pitch (longitudinal).
class _TiltDialGlyph extends StatelessWidget {
  const _TiltDialGlyph({
    required this.angleDegrees,
    required this.isPitch,
    required this.color,
  });

  final double? angleDegrees;
  final bool isPitch;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final targetDeg = (angleDegrees ?? (isPitch ? -18.0 : 0.0))
        .clamp(-45.0, 45.0)
        .toDouble();
    final targetRad = targetDeg * math.pi / 180.0;
    final duration = TerraMotion.duration(context, TerraMotion.medium);

    if (duration == Duration.zero) {
      return SizedBox(
        width: 21,
        height: 21,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _TiltDialPainter(
              angleRad: targetRad,
              isPitch: isPitch,
              color: color,
            ),
          ),
        ),
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: targetRad),
      duration: duration,
      curve: TerraMotion.curveOut,
      builder: (_, animatedRad, _) {
        return SizedBox(
          width: 21,
          height: 21,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _TiltDialPainter(
                angleRad: animatedRad,
                isPitch: isPitch,
                color: color,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TiltDialPainter extends CustomPainter {
  const _TiltDialPainter({
    required this.angleRad,
    required this.isPitch,
    required this.color,
  });

  final double angleRad;
  final bool isPitch;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 1.2;

    final ringPaint = Paint()
      ..color = color.withValues(alpha: 0.36)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, radius, ringPaint);

    // Tanda horizon (Roll) atau busur atas-bawah (Pitch) agar mudah dibedakan.
    final refPaint = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;

    if (isPitch) {
      canvas.drawLine(
        Offset(center.dx, center.dy - radius),
        Offset(center.dx, center.dy - radius + 2.2),
        refPaint,
      );
      canvas.drawLine(
        Offset(center.dx, center.dy + radius - 2.2),
        Offset(center.dx, center.dy + radius),
        refPaint,
      );
    } else {
      canvas.drawLine(
        Offset(center.dx - radius, center.dy),
        Offset(center.dx - radius + 2.2, center.dy),
        refPaint,
      );
      canvas.drawLine(
        Offset(center.dx + radius - 2.2, center.dy),
        Offset(center.dx + radius, center.dy),
        refPaint,
      );
    }

    final barHalf = radius * 0.68;
    final dx = math.cos(angleRad) * barHalf;
    final dy = math.sin(angleRad) * barHalf;
    final barPaint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      center.translate(-dx, -dy),
      center.translate(dx, dy),
      barPaint,
    );

    final pivotPaint = Paint()..color = color;
    canvas.drawCircle(center, 2.0, pivotPaint);
  }

  @override
  bool shouldRepaint(covariant _TiltDialPainter oldDelegate) {
    return oldDelegate.angleRad != angleRad ||
        oldDelegate.isPitch != isPitch ||
        oldDelegate.color != color;
  }
}
