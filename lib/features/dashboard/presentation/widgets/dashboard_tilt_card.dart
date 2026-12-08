import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_view_state.dart';
import '../dashboard_style.dart';
import 'dashboard_card.dart';

/// Detail pembacaan kemiringan dari sensor ADXL345.
class DashboardTiltCard extends StatelessWidget {
  const DashboardTiltCard({super.key, required this.state});

  final DashboardViewState state;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final condition = state.condition;
    final telemetry = state.telemetry;
    final headerColor = condition.isLive ? palette.accent : colors.stale;
    final valueColor = condition.isLive
        ? condition.textColor(palette)
        : palette.textSecondary;

    return Opacity(
      opacity: condition.isLive ? 1.0 : 0.72,
      child: DashboardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DashboardSectionHeader(
              icon: Icons.architecture_rounded,
              title: 'Sensor Kemiringan',
              badge: SensorLabels.tilt,
              color: headerColor,
              leadingIcon: _SlopeAngleIcon(color: headerColor),
            ),
            const SizedBox(height: 14),
            Text(
              'Roll: miring kiri-kanan. Pitch: miring depan-belakang. '
              'Diukur langsung oleh sensor ADXL345.',
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: colors.cardInner,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TiltAxisTile(
                      label: 'Roll',
                      value: formatAngle(telemetry?.roll),
                      valueColor: valueColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _TiltAxisTile(
                      label: 'Pitch',
                      value: formatAngle(telemetry?.pitch),
                      valueColor: valueColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _TiltAxisTile(
                      label: 'Sudut efektif',
                      value: formatAngle(telemetry?.effectiveTilt),
                      valueColor: valueColor,
                    ),
                  ),
                ],
              ),
            ),
            if (telemetry?.tilt3d != null || telemetry?.tiltMed2s != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (telemetry?.tilt3d != null)
                    _TiltInfoChip(
                      label: 'Sudut 3D: ${formatAngle(telemetry!.tilt3d)}',
                    ),
                  if (telemetry?.tiltMed2s != null)
                    _TiltInfoChip(
                      label: 'Median 2 dtk: ${formatAngle(telemetry!.tiltMed2s)}',
                    ),
                ],
              ),
            ],
            if (!condition.isLive) ...[
              const SizedBox(height: 8),
              Text(
                'Data kemiringan terakhir (bukan pembacaan terkini)',
                style: TextStyle(
                  fontSize: 11,
                  height: 1.3,
                  color: palette.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TiltAxisTile extends StatelessWidget {
  const _TiltAxisTile({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            height: 1.25,
            color: palette.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontSize: 22,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _TiltInfoChip extends StatelessWidget {
  const _TiltInfoChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.chipSurface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.chipBorder),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          height: 1.15,
          fontWeight: FontWeight.w600,
          color: palette.textSecondary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Ikon sudut lereng: garis alas + bidang miring + busur derajat.
class _SlopeAngleIcon extends StatelessWidget {
  const _SlopeAngleIcon({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 19,
      height: 19,
      child: CustomPaint(painter: _SlopeAnglePainter(color: color)),
    );
  }
}

class _SlopeAnglePainter extends CustomPainter {
  const _SlopeAnglePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final baseLeft = Offset(size.width * 0.14, size.height * 0.78);
    final baseRight = Offset(size.width * 0.88, size.height * 0.78);
    final slopeTop = Offset(size.width * 0.78, size.height * 0.24);

    canvas.drawLine(baseLeft, baseRight, stroke);
    canvas.drawLine(baseLeft, slopeTop, stroke);

    final arcPaint = Paint()
      ..color = color.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final arcRect = Rect.fromCircle(center: baseLeft, radius: size.width * 0.36);
    canvas.drawArc(arcRect, -math.pi * 0.24, math.pi * 0.24, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _SlopeAnglePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
