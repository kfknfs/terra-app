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
/// Menampilkan animasi vektor penampang lapisan tanah, vegetasi tipis, tiang
/// sensor Node-01, kedalaman kelembapan air tanah, retakan saat waspada/bahaya,
/// serta busur kalibrasi ML ESP32 (`3°` WASPADA; `14°` BAHAYA saat tanah
/// `BASAH` vs `16°` saat `LEMBAP`/`KERING`).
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
    final isDark = palette.brightness == Brightness.dark;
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

    Widget paintStage(double tiltDeg, double moisturePct) {
      return CustomPaint(
        painter: _SlopeClinometerPainter(
          tiltDegrees: tiltDeg,
          moisturePercent: moisturePct,
          vibrationGrams: vibTarget,
          dangerThresholdDeg: dangerDeg,
          condition: condition,
          isDark: isDark,
          isLive: isLive,
          hasReading: effectiveTilt != null,
          accent: accent,
          warningColor: palette.warning,
          warningTextColor: palette.warningText,
          dangerColor: palette.danger,
          dangerTextColor: palette.dangerText,
          moistureColor: colors.chartMoisture,
          lineColor: palette.line,
          surfaceColor: palette.surface,
          inkColor: palette.textPrimary,
          mutedColor: palette.textMuted,
        ),
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.line),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 11,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 102),
                child: RepaintBoundary(
                  child: duration == Duration.zero
                      ? paintStage(tiltTarget, moistureTarget)
                      : TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: tiltTarget),
                          duration: duration,
                          curve: TerraMotion.curveOut,
                          builder: (_, animTilt, _) {
                            return TweenAnimationBuilder<double>(
                              tween: Tween<double>(end: moistureTarget),
                              duration: duration,
                              curve: TerraMotion.curveOut,
                              builder: (_, animMoisture, _) {
                                return paintStage(animTilt, animMoisture);
                              },
                            );
                          },
                        ),
                ),
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, color: palette.line),
            Expanded(
              flex: 11,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'SUDUT LERENG',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TerraTypography.eyebrow(
                            palette.textMuted,
                            size: 10,
                          ),
                        ),
                        const SizedBox(height: 3),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            angleLabel,
                            maxLines: 1,
                            style: TerraTypography.monoHero(
                              isLive
                                  ? palette.textPrimary
                                  : palette.textSecondary,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            thresholdNote,
                            maxLines: 1,
                            style: TerraTypography.monoLabel(
                              soilZone == TerraSoilZone.basah
                                  ? palette.warningText
                                  : palette.textSecondary,
                              size: 10,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'WASPADA >= ${formatAngle(ThresholdConfig.tiltWaspada)}',
                            maxLines: 1,
                            style: TerraTypography.monoLabel(
                              palette.textMuted,
                              size: 9.5,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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
    required this.condition,
    required this.isDark,
    required this.isLive,
    required this.hasReading,
    required this.accent,
    required this.warningColor,
    required this.warningTextColor,
    required this.dangerColor,
    required this.dangerTextColor,
    required this.moistureColor,
    required this.lineColor,
    required this.surfaceColor,
    required this.inkColor,
    required this.mutedColor,
  });

  final double tiltDegrees;
  final double moisturePercent;
  final double vibrationGrams;
  final double dangerThresholdDeg;
  final DashboardCondition condition;
  final bool isDark;
  final bool isLive;
  final bool hasReading;
  final Color accent;
  final Color warningColor;
  final Color warningTextColor;
  final Color dangerColor;
  final Color dangerTextColor;
  final Color moistureColor;
  final Color lineColor;
  final Color surfaceColor;
  final Color inkColor;
  final Color mutedColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    const maxVisualDeg = 32.0;
    const maxVisualRad = maxVisualDeg * math.pi / 180.0;
    final visualDeg = hasReading ? tiltDegrees.clamp(0.0, maxVisualDeg) : 0.0;
    final rad = visualDeg * math.pi / 180.0;

    final isCompact = size.width < 185;
    final pivot = Offset(isCompact ? 12 : 18, size.height - (isCompact ? 18 : 22));
    final rampLen = isCompact
        ? (size.width * 0.42).clamp(48.0, 76.0)
        : math.min(size.width * 0.36, 102.0).clamp(72.0, 102.0);
    final crest = Offset(
      pivot.dx + math.cos(rad) * rampLen,
      pivot.dy - math.sin(rad) * rampLen,
    );
    final arcRadius = isCompact
        ? (rampLen + 3.0).clamp(51.0, 79.0)
        : (rampLen + 4.0).clamp(76.0, 106.0);

    // 1. Latar langit halus sesuai status tanpa gradien neon mencolok.
    if (isLive) {
      final skyTint = switch (condition) {
        DashboardCondition.aman => accent.withValues(alpha: isDark ? 0.09 : 0.06),
        DashboardCondition.waspada =>
          warningColor.withValues(alpha: isDark ? 0.11 : 0.08),
        DashboardCondition.bahaya =>
          dangerColor.withValues(alpha: isDark ? 0.13 : 0.08),
        _ => Colors.transparent,
      };
      if (skyTint != Colors.transparent) {
        final skyRect = Offset.zero & size;
        canvas.drawRect(
          skyRect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, skyTint],
            ).createShader(skyRect),
        );
      }
    }

    // 2. Penampang tanah berlapis mengikuti sudut miring aktual lereng.
    final terrainPolygon = Path()
      ..moveTo(0, pivot.dy)
      ..lineTo(pivot.dx, pivot.dy)
      ..lineTo(crest.dx, crest.dy)
      ..lineTo(size.width, crest.dy)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final subsoilColor = !isLive
        ? (isDark ? const Color(0xFF1E293B) : const Color(0xFFCBD5E1))
        : (isDark ? const Color(0xFF3E2D24) : const Color(0xFF9C7254));
    final topsoilColor = !isLive
        ? (isDark ? const Color(0xFF283548) : const Color(0xFFDCE3ED))
        : (isDark ? const Color(0xFF563E30) : const Color(0xFFB78A68));
    final crustColor = !isLive
        ? (isDark ? const Color(0xFF475569) : const Color(0xFF94A3B8))
        : switch (condition) {
            DashboardCondition.aman =>
              isDark ? const Color(0xFF10B981) : const Color(0xFF15803D),
            DashboardCondition.waspada =>
              isDark ? const Color(0xFF84A93C) : const Color(0xFF65A30D),
            DashboardCondition.bahaya =>
              isDark ? const Color(0xFFD97706) : const Color(0xFFB45309),
            _ => mutedColor,
          };

    canvas.save();
    canvas.clipPath(terrainPolygon);

    // Lapisan tanah dasar (subsoil) + lapisan atas (topsoil).
    canvas.drawRect(Offset.zero & size, Paint()..color = subsoilColor);
    final topsoilStrip = Path()
      ..moveTo(0, pivot.dy)
      ..lineTo(pivot.dx, pivot.dy)
      ..lineTo(crest.dx, crest.dy)
      ..lineTo(size.width, crest.dy)
      ..lineTo(size.width, crest.dy + 13)
      ..lineTo(crest.dx, crest.dy + 13)
      ..lineTo(pivot.dx, pivot.dy + 12)
      ..lineTo(0, pivot.dy + 12)
      ..close();
    canvas.drawPath(topsoilStrip, Paint()..color = topsoilColor);

    // Muka air tanah dari bacaan kelembapan (%) naik dari dasar penampang.
    if (hasReading && moisturePercent > 2.0) {
      final waterFrac = (moisturePercent / 100.0).clamp(0.0, 1.0);
      final topMostY = math.min(pivot.dy, crest.dy + 4.0);
      final waterY =
          size.height - (size.height - topMostY) * (waterFrac * 0.78);
      canvas.drawRect(
        Rect.fromLTRB(0, waterY, size.width, size.height),
        Paint()..color = moistureColor.withValues(alpha: isLive ? 0.28 : 0.14),
      );
      _drawDashedLine(
        canvas,
        Offset(0, waterY),
        Offset(size.width, waterY),
        Paint()
          ..color = moistureColor.withValues(alpha: isLive ? 0.80 : 0.35)
          ..strokeWidth = 1.2,
        dash: 5,
        gap: 3,
      );
    }

    // Garis vegetasi/rumput atas (4.5 px).
    final grassPath = Path()
      ..moveTo(0, pivot.dy)
      ..lineTo(pivot.dx, pivot.dy)
      ..lineTo(crest.dx, crest.dy)
      ..lineTo(size.width, crest.dy)
      ..lineTo(size.width, crest.dy + 4.5)
      ..lineTo(crest.dx, crest.dy + 4.5)
      ..lineTo(pivot.dx, pivot.dy + 4.5)
      ..lineTo(0, pivot.dy + 4.5)
      ..close();
    canvas.drawPath(grassPath, Paint()..color = crustColor);

    // Retakan tanah halus saat WASPADA atau BAHAYA.
    if (isLive &&
        (condition == DashboardCondition.waspada ||
            condition == DashboardCondition.bahaya)) {
      final isDanger = condition == DashboardCondition.bahaya;
      final crackColor = (isDanger ? dangerColor : warningColor).withValues(
        alpha: 0.75,
      );
      final crackPaint = Paint()
        ..color = crackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = isDanger ? 1.5 : 1.15
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final crackAnchorX = (crest.dx + (isCompact ? 12.0 : 18.0)).clamp(
        crest.dx + 6.0,
        size.width - 8.0,
      );
      final crackAnchorY = crest.dy + 4.0;
      final crack1 = Path()
        ..moveTo(crackAnchorX, crackAnchorY)
        ..lineTo(crackAnchorX - 4, crackAnchorY + 8)
        ..lineTo(crackAnchorX + 2, crackAnchorY + 15)
        ..lineTo(crackAnchorX - 3, crackAnchorY + 23);
      canvas.drawPath(crack1, crackPaint);

      final crack2Y = pivot.dy + (crest.dy - pivot.dy) * 0.80;
      final crack2 = Path()
        ..moveTo(crest.dx - 12, crack2Y + 5)
        ..lineTo(crest.dx - 17, crack2Y + 13)
        ..lineTo(crest.dx - 11, crack2Y + 20);
      canvas.drawPath(crack2, crackPaint);

      // Panah arah geser tanah & partikel batu saat kondisi BAHAYA.
      if (isDanger) {
        final midSlope = Offset.lerp(pivot, crest, 0.56)!;
        final slipEnd = midSlope + Offset(-math.cos(rad) * 20, math.sin(rad) * 20 + 10);
        final slipStart = midSlope + const Offset(2, 10);
        canvas.drawLine(slipStart, slipEnd, crackPaint..strokeWidth = 1.6);
        final headDir = (slipEnd - slipStart);
        final headLen = headDir.distance;
        if (headLen > 0) {
          final ux = headDir.dx / headLen;
          final uy = headDir.dy / headLen;
          canvas.drawLine(
            slipEnd,
            Offset(slipEnd.dx - ux * 5 - uy * 3.5, slipEnd.dy - uy * 5 + ux * 3.5),
            crackPaint,
          );
          canvas.drawLine(
            slipEnd,
            Offset(slipEnd.dx - ux * 5 + uy * 3.5, slipEnd.dy - uy * 5 - ux * 3.5),
            crackPaint,
          );
        }
      }
    }

    canvas.restore();

    // Partikel longsor kecil di kaki lereng saat BAHAYA atau getaran tinggi.
    if (isLive &&
        (condition == DashboardCondition.bahaya || vibrationGrams >= 0.15)) {
      final pebbleColor = isDark
          ? const Color(0xFFB8C5DF)
          : const Color(0xFF475569);
      canvas.drawCircle(Offset(pivot.dx + 10, pivot.dy - 2), 2.2, Paint()..color = pebbleColor);
      canvas.drawCircle(Offset(pivot.dx + 17, pivot.dy - 1.5), 1.6, Paint()..color = pebbleColor);
    }

    // 3. Elemen minimal di atas puncak lereng (tiang sensor Node-01 & pohon kecil).
    final nodeX = isCompact
        ? (size.width - 17.0).clamp(crest.dx + 22.0, size.width - 12.0)
        : (crest.dx + (size.width - crest.dx) * 0.42).clamp(
            crest.dx + 16,
            size.width - 28,
          );
    _drawSensorNode(canvas, Offset(nodeX, crest.dy), compact: isCompact);

    if (!isCompact && size.width - nodeX > 46) {
      final treeX = (nodeX + (size.width - nodeX) * 0.55).clamp(
        nodeX + 24,
        size.width - 14,
      );
      _drawMinimalTree(canvas, Offset(treeX, crest.dy));
    }

    // 4. Garis datum horizontal 0 derajat (putus-putus).
    _drawDashedLine(
      canvas,
      pivot,
      Offset(pivot.dx + arcRadius, pivot.dy),
      Paint()
        ..color = mutedColor.withValues(alpha: 0.65)
        ..strokeWidth = 1.1,
      dash: 4,
      gap: 3,
    );

    // 5. Busur protractor kalibrasi 0..32 derajat dan sektor sudut aktif.
    final arcRect = Rect.fromCircle(center: pivot, radius: arcRadius);
    if (hasReading && rad > 0.005) {
      canvas.drawArc(
        arcRect,
        -rad,
        rad,
        true,
        Paint()..color = (isLive ? accent : mutedColor).withValues(alpha: 0.15),
      );
    }

    canvas.drawArc(
      arcRect,
      -maxVisualRad,
      maxVisualRad,
      false,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Tick minor setiap 10 derajat untuk orientasi visual cepat.
    for (final deg in const [10.0, 20.0, 30.0]) {
      final tickRad = deg * math.pi / 180.0;
      canvas.drawLine(
        Offset(
          pivot.dx + math.cos(tickRad) * (arcRadius - 3),
          pivot.dy - math.sin(tickRad) * (arcRadius - 3),
        ),
        Offset(
          pivot.dx + math.cos(tickRad) * (arcRadius + 2.5),
          pivot.dy - math.sin(tickRad) * (arcRadius + 2.5),
        ),
        Paint()
          ..color = mutedColor.withValues(alpha: 0.55)
          ..strokeWidth = 1.0,
      );
    }

    // Garis bidang miring aktif & sektor sudut aktif pada busur.
    final slopePaint = Paint()
      ..color = isLive ? accent : mutedColor
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    if (isLive && hasReading) {
      canvas.drawLine(pivot, crest, slopePaint);
      canvas.drawArc(
        arcRect,
        -rad,
        rad,
        false,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    } else {
      _drawDashedLine(canvas, pivot, crest, slopePaint, dash: 5, gap: 4);
    }

    // Titik tumpu & titik puncak lereng.
    canvas.drawCircle(pivot, 3.4, Paint()..color = inkColor);
    canvas.drawCircle(
      crest,
      3.5,
      Paint()..color = isLive ? accent : mutedColor,
    );

    // 6. Penanda ambang ML ESP32: WASPADA (3 deg) & BAHAYA dinamis (14/16 deg).
    _drawThresholdTick(
      canvas: canvas,
      size: size,
      pivot: pivot,
      radius: arcRadius,
      deg: ThresholdConfig.tiltWaspada,
      tickColor: warningColor,
      textColor: warningTextColor,
      label: '3°',
      yNudge: isCompact ? 3.8 : 0.0,
      compact: isCompact,
    );
    _drawThresholdTick(
      canvas: canvas,
      size: size,
      pivot: pivot,
      radius: arcRadius,
      deg: dangerThresholdDeg,
      tickColor: dangerColor,
      textColor: dangerTextColor,
      label: '${dangerThresholdDeg.round()}°',
      yNudge: isCompact ? -4.2 : 0.0,
      compact: isCompact,
    );
  }

  void _drawSensorNode(Canvas canvas, Offset base, {bool compact = false}) {
    final mastColor = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155);
    final boxColor = isDark ? const Color(0xFF1E293B) : const Color(0xFF1E293B);
    final mastH = compact ? 16.0 : 20.0;
    final boxW = compact ? 9.5 : 11.0;
    final boxH = compact ? 7.0 : 8.0;

    // Tiang penyangga Node-01.
    canvas.drawLine(
      base,
      Offset(base.dx, base.dy - mastH),
      Paint()
        ..color = mastColor
        ..strokeWidth = compact ? 1.7 : 2.0
        ..strokeCap = StrokeCap.round,
    );

    // Boks sensor ESP32 + LoRa/WiFi.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(base.dx, base.dy - mastH + 1),
          width: boxW,
          height: boxH,
        ),
        const Radius.circular(2),
      ),
      Paint()..color = boxColor,
    );

    // LED status di puncak tiang + gelombang sinyal kecil saat live.
    final tipCenter = Offset(base.dx, base.dy - mastH - 6);
    canvas.drawLine(
      Offset(base.dx, base.dy - mastH - 3),
      tipCenter,
      Paint()
        ..color = mastColor
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(
      tipCenter,
      compact ? 2.0 : 2.3,
      Paint()..color = isLive ? accent : mutedColor,
    );

    if (isLive) {
      for (final r in compact ? const [4.5, 7.2] : const [5.5, 8.5]) {
        canvas.drawArc(
          Rect.fromCircle(center: tipCenter, radius: r),
          -math.pi * 0.80,
          math.pi * 0.60,
          false,
          Paint()
            ..color = accent.withValues(alpha: 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  void _drawMinimalTree(Canvas canvas, Offset base) {
    final trunkColor = isLive
        ? (isDark ? const Color(0xFF785A46) : const Color(0xFF6B4C35))
        : mutedColor;
    final crownColor = !isLive
        ? mutedColor.withValues(alpha: 0.55)
        : condition == DashboardCondition.bahaya
        ? (isDark ? const Color(0xFFB45309) : const Color(0xFFD97706))
        : (isDark ? const Color(0xFF059669) : const Color(0xFF16A34A));

    canvas.drawLine(
      base,
      Offset(base.dx, base.dy - 9),
      Paint()
        ..color = trunkColor
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(base.dx, base.dy - 14),
      6.2,
      Paint()..color = crownColor,
    );
  }

  void _drawThresholdTick({
    required Canvas canvas,
    required Size size,
    required Offset pivot,
    required double radius,
    required double deg,
    required Color tickColor,
    required Color textColor,
    required String label,
    double yNudge = 0.0,
    bool compact = false,
  }) {
    final rad = deg * math.pi / 180.0;
    final inner = Offset(
      pivot.dx + math.cos(rad) * (radius - 3.0),
      pivot.dy - math.sin(rad) * (radius - 3.0),
    );
    final outer = Offset(
      pivot.dx + math.cos(rad) * (radius + 3.5),
      pivot.dy - math.sin(rad) * (radius + 3.5),
    );
    canvas.drawLine(
      inner,
      outer,
      Paint()
        ..color = tickColor
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.round,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: TerraTypography.monoFamily,
          fontSize: compact ? 8.8 : 9.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final padX = compact ? 3.2 : 4.0;
    final pillW = tp.width + padX * 2;
    final pillH = tp.height + (compact ? 2.4 : 3.0);
    final dx = (outer.dx + (compact ? 3.0 : 4.0))
        .clamp(0.0, math.max(0.0, size.width - pillW - 2.0))
        .toDouble();
    final dy = (outer.dy - pillH / 2 + yNudge)
        .clamp(2.0, math.max(2.0, size.height - pillH - 2.0))
        .toDouble();

    final pillRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(dx, dy, pillW, pillH),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      pillRect,
      Paint()..color = surfaceColor.withValues(alpha: 0.92),
    );
    canvas.drawRRect(
      pillRect,
      Paint()
        ..color = tickColor.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    tp.paint(canvas, Offset(dx + padX, dy + (compact ? 1.2 : 1.5)));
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
        oldDelegate.condition != condition ||
        oldDelegate.isDark != isDark ||
        oldDelegate.isLive != isLive ||
        oldDelegate.hasReading != hasReading ||
        oldDelegate.accent != accent ||
        oldDelegate.surfaceColor != surfaceColor ||
        oldDelegate.lineColor != lineColor;
  }
}
