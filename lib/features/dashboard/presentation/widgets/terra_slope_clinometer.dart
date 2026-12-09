import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/config/threshold_config.dart';
import '../../../../core/motion/terra_motion.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_condition.dart';
import '../../domain/realtime_telemetry.dart';
import '../dashboard_style.dart';

/// Instrumen utama TERRA: Penampang Lintang Klinometer Lereng Real-Time.
///
/// Menampilkan bidang lereng miring sesuai bacaan sensor ADXL345, tinggi muka
/// air tanah (`moisture %`), tanda getaran (`vibrationGrams`), serta garis
/// ambang ML ESP32 dinamis (`3°` WASPADA; `14°` BAHAYA saat tanah `BASAH` vs
/// `16°` saat `LEMBAP`/`KERING`).
class TerraSlopeClinometer extends StatelessWidget {
  const TerraSlopeClinometer({
    super.key,
    required this.condition,
    required this.telemetry,
  });

  final DashboardCondition condition;
  final RealtimeTelemetry? telemetry;

  /// Batas BAHAYA aktif sesuai logika kalibrasi ML ESP32.
  static double activeDangerThreshold(TerraSoilZone? zone) {
    return zone == TerraSoilZone.basah
        ? ThresholdConfig.tiltBahaya
        : ThresholdConfig.tiltBahayaNormal;
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final isLive = condition.isLive;
    final isWaiting = condition.isWaiting;
    final effectiveTilt = isWaiting ? null : telemetry?.effectiveTilt;
    final moisture = isWaiting ? null : telemetry?.moisture;
    final vibration = isWaiting ? null : telemetry?.vibrationGrams;
    final soilZone = isWaiting ? null : telemetry?.soilZone;
    final dangerDeg = activeDangerThreshold(soilZone);
    final accent = condition.accent(palette);

    final tiltTarget = (effectiveTilt ?? 0.0).clamp(0.0, 35.0).toDouble();
    final moistureTarget = (moisture ?? 0.0).clamp(0.0, 100.0).toDouble();
    final vibTarget = (vibration ?? 0.0).clamp(0.0, 0.5).toDouble();
    final duration = TerraMotion.duration(context, TerraMotion.medium);

    final angleLabel = effectiveTilt == null ? '-' : formatAngle(effectiveTilt);
    final thresholdNote = soilZone == TerraSoilZone.basah
        ? 'BAHAYA >= ${formatAngle(dangerDeg)} (Basah)'
        : 'BAHAYA >= ${formatAngle(dangerDeg)}';

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: SizedBox(
              height: 92,
              child: RepaintBoundary(
                child: duration == Duration.zero
                    ? CustomPaint(
                        painter: _SlopeClinometerPainter(
                          tiltDegrees: tiltTarget,
                          moisturePercent: moistureTarget,
                          vibrationGrams: vibTarget,
                          dangerThresholdDeg: dangerDeg,
                          isLive: isLive,
                          hasReading: effectiveTilt != null,
                          accent: accent,
                          warningColor: palette.warningText,
                          dangerColor: palette.dangerText,
                          moistureColor: colors.chartMoisture,
                          lineColor: palette.line,
                          inkColor: palette.textPrimary,
                          mutedColor: palette.textMuted,
                        ),
                      )
                    : TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: tiltTarget),
                        duration: duration,
                        curve: TerraMotion.curveOut,
                        builder: (_, animTilt, _) {
                          return CustomPaint(
                            painter: _SlopeClinometerPainter(
                              tiltDegrees: animTilt,
                              moisturePercent: moistureTarget,
                              vibrationGrams: vibTarget,
                              dangerThresholdDeg: dangerDeg,
                              isLive: isLive,
                              hasReading: effectiveTilt != null,
                              accent: accent,
                              warningColor: palette.warningText,
                              dangerColor: palette.dangerText,
                              moistureColor: colors.chartMoisture,
                              lineColor: palette.line,
                              inkColor: palette.textPrimary,
                              mutedColor: palette.textMuted,
                            ),
                          );
                        },
                      ),
              ),
            ),
          ),
          Container(
            width: 1,
            height: 76,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            color: palette.line,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 96, maxWidth: 126),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'SUDUT LERENG',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TerraTypography.monoLabel(
                    palette.textMuted,
                    size: 10.5,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  angleLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TerraTypography.monoHero(
                    isLive ? palette.textPrimary : palette.textSecondary,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  thresholdNote,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TerraTypography.monoLabel(
                    soilZone == TerraSoilZone.basah
                        ? palette.warningText
                        : palette.textMuted,
                    size: 10.5,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SlopeClinometerPainter extends CustomPainter {
  const _SlopeClinometerPainter({
    required this.tiltDegrees,
    required this.moisturePercent,
    required this.vibrationGrams,
    required this.dangerThresholdDeg,
    required this.isLive,
    required this.hasReading,
    required this.accent,
    required this.warningColor,
    required this.dangerColor,
    required this.moistureColor,
    required this.lineColor,
    required this.inkColor,
    required this.mutedColor,
  });

  final double tiltDegrees;
  final double moisturePercent;
  final double vibrationGrams;
  final double dangerThresholdDeg;
  final bool isLive;
  final bool hasReading;
  final Color accent;
  final Color warningColor;
  final Color dangerColor;
  final Color moistureColor;
  final Color lineColor;
  final Color inkColor;
  final Color mutedColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final pivot = Offset(12, size.height - 14);
    final armLen = math
        .min(size.width - 46, size.height * 1.38)
        .clamp(50.0, 120.0);
    final arcRadius = armLen + 3.0;

    // 1. Garis datum horizontal 0 derajat (putus-putus).
    final datumPaint = Paint()
      ..color = mutedColor.withValues(alpha: 0.45)
      ..strokeWidth = 1.0;
    _drawDashedLine(
      canvas,
      pivot,
      Offset(pivot.dx + armLen, pivot.dy),
      datumPaint,
      dash: 4,
      gap: 3,
    );

    // 2. Busur skala kalibrasi 0..30 derajat.
    final arcRect = Rect.fromCircle(center: pivot, radius: arcRadius);
    const maxVisualDeg = 32.0;
    const maxVisualRad = maxVisualDeg * math.pi / 180.0;
    canvas.drawArc(
      arcRect,
      -maxVisualRad,
      maxVisualRad,
      false,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // 3. Tanda ambang WASPADA (3°) dan BAHAYA dinamis (14°/16°).
    _drawThresholdTick(
      canvas,
      size,
      pivot,
      arcRadius,
      ThresholdConfig.tiltWaspada,
      warningColor,
      '3°',
    );
    _drawThresholdTick(
      canvas,
      size,
      pivot,
      arcRadius,
      dangerThresholdDeg,
      dangerColor,
      '${dangerThresholdDeg.round()}°',
    );

    // 4. Penampang tanah miring & muka air bawah permukaan (moisture %).
    final visualDeg = hasReading ? tiltDegrees.clamp(0.0, maxVisualDeg) : 0.0;
    final rad = visualDeg * math.pi / 180.0;
    final slopeEnd = Offset(
      pivot.dx + math.cos(rad) * armLen,
      pivot.dy - math.sin(rad) * armLen,
    );

    if (hasReading) {
      final wedge = Path()
        ..moveTo(pivot.dx, pivot.dy)
        ..lineTo(slopeEnd.dx, slopeEnd.dy)
        ..lineTo(slopeEnd.dx, pivot.dy)
        ..close();

      canvas.drawPath(
        wedge,
        Paint()..color = accent.withValues(alpha: isLive ? 0.14 : 0.07),
      );

      // Lapisan kelembapan tanah naik dari dasar penampang sesuai moisture %.
      final waterFrac = (moisturePercent / 100.0).clamp(0.0, 1.0);
      if (waterFrac > 0.02 && visualDeg > 0.6) {
        final wedgeTopY = slopeEnd.dy;
        final waterY = pivot.dy - (pivot.dy - wedgeTopY) * waterFrac;
        canvas.save();
        canvas.clipPath(wedge);
        canvas.drawRect(
          Rect.fromLTRB(pivot.dx, waterY, slopeEnd.dx, pivot.dy),
          Paint()..color = moistureColor.withValues(alpha: isLive ? 0.24 : 0.12),
        );
        canvas.drawLine(
          Offset(pivot.dx, waterY),
          Offset(slopeEnd.dx, waterY),
          Paint()
            ..color = moistureColor.withValues(alpha: isLive ? 0.72 : 0.35)
            ..strokeWidth = 1.2,
        );
        canvas.restore();
      }
    }

    // 5. Garis bidang miring aktif (solid saat live, putus-putus saat stale/offline).
    final slopePaint = Paint()
      ..color = isLive ? accent : mutedColor
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    if (isLive && hasReading) {
      canvas.drawLine(pivot, slopeEnd, slopePaint);
      // Tanda micro-tremor bila getaran terdeteksi (>= 0.05 g).
      if (vibrationGrams >= 0.05) {
        final mid = Offset.lerp(pivot, slopeEnd, 0.55)!;
        final amp = (vibrationGrams * 10).clamp(2.0, 6.0);
        final pulse = Path()
          ..moveTo(mid.dx - 7, mid.dy - 5)
          ..lineTo(mid.dx - 3, mid.dy - 5 - amp)
          ..lineTo(mid.dx + 1, mid.dy - 5 + amp * 0.6)
          ..lineTo(mid.dx + 5, mid.dy - 5);
        canvas.drawPath(
          pulse,
          Paint()
            ..color = accent.withValues(alpha: 0.9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    } else {
      _drawDashedLine(canvas, pivot, slopeEnd, slopePaint, dash: 5, gap: 4);
    }

    // Titik tumpu & ujung vektor.
    canvas.drawCircle(pivot, 3.2, Paint()..color = inkColor);
    canvas.drawCircle(
      slopeEnd,
      3.4,
      Paint()..color = isLive ? accent : mutedColor,
    );
  }

  void _drawThresholdTick(
    Canvas canvas,
    Size size,
    Offset pivot,
    double radius,
    double deg,
    Color color,
    String label,
  ) {
    final rad = deg * math.pi / 180.0;
    final inner = Offset(
      pivot.dx + math.cos(rad) * (radius - 3),
      pivot.dy - math.sin(rad) * (radius - 3),
    );
    final outer = Offset(
      pivot.dx + math.cos(rad) * (radius + 4),
      pivot.dy - math.sin(rad) * (radius + 4),
    );
    canvas.drawLine(
      inner,
      outer,
      Paint()
        ..color = color
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: TerraTypography.monoFamily,
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = (outer.dx + 4.0)
        .clamp(0.0, math.max(0.0, size.width - tp.width))
        .toDouble();
    final dy = (outer.dy - tp.height / 2)
        .clamp(0.0, math.max(0.0, size.height - tp.height))
        .toDouble();
    tp.paint(canvas, Offset(dx, dy));
    tp.dispose();
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    final total = (end - start).distance;
    if (total <= 0) {
      return;
    }
    final dir = (end - start) / total;
    var dist = 0.0;
    while (dist < total) {
      final next = math.min(dist + dash, total);
      canvas.drawLine(start + dir * dist, start + dir * next, paint);
      dist = next + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _SlopeClinometerPainter oldDelegate) {
    return oldDelegate.tiltDegrees != tiltDegrees ||
        oldDelegate.moisturePercent != moisturePercent ||
        oldDelegate.vibrationGrams != vibrationGrams ||
        oldDelegate.dangerThresholdDeg != dangerThresholdDeg ||
        oldDelegate.isLive != isLive ||
        oldDelegate.hasReading != hasReading ||
        oldDelegate.accent != accent ||
        oldDelegate.lineColor != lineColor;
  }
}
