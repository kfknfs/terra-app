import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/models/node_status.dart';
import '../../../../data/models/reading.dart';

/// Grid 2x2 nilai sensor utama mengikuti layout horizontal frame Figma.
///
/// Roll dan Pitch menampilkan dial kemiringan langsung (diputar sesuai sudut
/// terbaca), sedangkan Kelembapan dan Getaran memakai ikon semantik dalam
/// kotak membulat 40x40.
class SensorMetricGrid extends StatelessWidget {
  const SensorMetricGrid({super.key, required this.reading});

  final Reading? reading;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final status = reading?.status;
    final waiting = reading == null || status == null;
    final accent = switch (status) {
      NodeStatus.aman => palette.safe,
      NodeStatus.waspada => palette.warning,
      NodeStatus.bahaya => palette.danger,
      null => palette.textMuted,
    };

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _HorizontalMetricCard(
                leading: _TiltDialGauge(
                  angleDeg: waiting ? null : reading?.roll,
                  accent: accent,
                  waiting: waiting,
                ),
                label: 'Roll',
                value: formatSudut(reading?.roll),
                waiting: waiting,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _HorizontalMetricCard(
                leading: _TiltDialGauge(
                  angleDeg: waiting ? null : reading?.pitch,
                  accent: accent,
                  waiting: waiting,
                ),
                label: 'Pitch',
                value: formatSudut(reading?.pitch),
                waiting: waiting,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _HorizontalMetricCard(
                leading: _TintedIconBox(
                  accent: accent,
                  waiting: waiting,
                  child: Icon(
                    Icons.water_drop_outlined,
                    size: 20,
                    color: waiting ? palette.textMuted : accent,
                  ),
                ),
                label: 'Kelembapan',
                value: formatPersen(reading?.moisture),
                waiting: waiting,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _HorizontalMetricCard(
                leading: _TintedIconBox(
                  accent: accent,
                  waiting: waiting,
                  child: CustomPaint(
                    size: const Size(20, 20),
                    painter: _PulseIconPainter(
                      color: waiting ? palette.textMuted : accent,
                    ),
                  ),
                ),
                label: 'Getaran',
                value: formatGetaran(reading),
                waiting: waiting,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HorizontalMetricCard extends StatelessWidget {
  const _HorizontalMetricCard({
    required this.leading,
    required this.label,
    required this.value,
    required this.waiting,
  });

  final Widget leading;
  final String label;
  final String value;
  final bool waiting;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.line),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          leading,
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: TextStyle(
                      color: waiting ? palette.textMuted : palette.textPrimary,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (waiting) ...[
                  const SizedBox(height: 4),
                  Text(
                    'MENUNGGU',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.textMuted,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dial kemiringan 40x40 yang memutar garis horizon sesuai sudut sensor.
class _TiltDialGauge extends StatelessWidget {
  const _TiltDialGauge({
    required this.angleDeg,
    required this.accent,
    required this.waiting,
  });

  final double? angleDeg;
  final Color accent;
  final bool waiting;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final clampedDeg = (angleDeg ?? 0).clamp(-45.0, 45.0);

    return SizedBox.square(
      dimension: 40,
      child: CustomPaint(
        painter: _TiltDialPainter(
          angleRad: clampedDeg * math.pi / 180,
          fillColor: isDark ? palette.background : palette.surface,
          ringColor: waiting
              ? palette.textMuted.withValues(alpha: 0.45)
              : accent.withValues(alpha: 0.60),
          barColor: waiting ? palette.textMuted : accent,
        ),
      ),
    );
  }
}

class _TiltDialPainter extends CustomPainter {
  const _TiltDialPainter({
    required this.angleRad,
    required this.fillColor,
    required this.ringColor,
    required this.barColor,
  });

  final double angleRad;
  final Color fillColor;
  final Color ringColor;
  final Color barColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 1;

    canvas.drawCircle(center, radius, Paint()..color = fillColor);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angleRad);

    final halfBar = radius * 0.62;
    canvas.drawLine(
      Offset(-halfBar, 0),
      Offset(halfBar, 0),
      Paint()
        ..color = barColor
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TiltDialPainter oldDelegate) {
    return oldDelegate.angleRad != angleRad ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.ringColor != ringColor ||
        oldDelegate.barColor != barColor;
  }
}

class _TintedIconBox extends StatelessWidget {
  const _TintedIconBox({
    required this.accent,
    required this.waiting,
    required this.child,
  });

  final Color accent;
  final bool waiting;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: waiting
            ? palette.surfaceAlt
            : accent.withValues(alpha: isDark ? 0.14 : 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(child: child),
    );
  }
}

/// Ikon gelombang getaran 20x20 mengikuti motif pulse pada frame Figma.
class _PulseIconPainter extends CustomPainter {
  const _PulseIconPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.08, h * 0.52)
      ..lineTo(w * 0.30, h * 0.52)
      ..lineTo(w * 0.42, h * 0.22)
      ..lineTo(w * 0.58, h * 0.78)
      ..lineTo(w * 0.70, h * 0.52)
      ..lineTo(w * 0.92, h * 0.52);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PulseIconPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
