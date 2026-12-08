import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/config/threshold_config.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_view_state.dart';

/// Grafik tren dua panel: kemiringan + kelembapan, lalu getaran.
class DashboardTrendChart extends StatelessWidget {
  const DashboardTrendChart({
    super.key,
    required this.points,
    required this.windowEnd,
  });

  final List<TrendPoint> points;
  final DateTime windowEnd;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final windowStart = windowEnd.subtract(ThresholdConfig.trendWindow);
    final labelStyle = DefaultTextStyle.of(context).style.copyWith(
      fontSize: 9.5,
      height: 1.1,
      fontWeight: FontWeight.w400,
      color: palette.textMuted,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 178,
          width: double.infinity,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _UpperTrendPainter(
                points: points,
                windowStart: windowStart,
                windowEnd: windowEnd,
                tiltColor: colors.chartTilt,
                moistureColor: colors.chartMoisture,
                gridColor: colors.chartGrid,
                labelStyle: labelStyle,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Getaran (g)',
          style: TextStyle(
            fontSize: 11,
            height: 1.2,
            fontWeight: FontWeight.w600,
            color: colors.chartVibration,
          ),
        ),
        const SizedBox(height: 2),
        SizedBox(
          height: 84,
          width: double.infinity,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _LowerTrendPainter(
                points: points,
                windowStart: windowStart,
                windowEnd: windowEnd,
                color: colors.chartVibration,
                gridColor: colors.chartGrid,
                labelStyle: labelStyle,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Geometry {
  const _Geometry({
    required this.plot,
    required this.windowStart,
    required this.windowEnd,
  });

  final Rect plot;
  final DateTime windowStart;
  final DateTime windowEnd;

  double xFor(DateTime time) {
    final total = windowEnd.difference(windowStart).inMilliseconds;
    if (total <= 0) {
      return plot.right;
    }
    final elapsed = time.difference(windowStart).inMilliseconds;
    final ratio = (elapsed / total).clamp(0.0, 1.0);
    return plot.left + plot.width * ratio;
  }

  double yFor(double value, double max) {
    final ratio = (value / max).clamp(0.0, 1.0);
    return plot.bottom - plot.height * ratio;
  }
}

void _drawText(
  Canvas canvas,
  String text,
  Offset anchor,
  TextStyle style, {
  Alignment alignment = Alignment.center,
  double? maxWidth,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  var dx = anchor.dx - painter.width * (alignment.x + 1) / 2;
  if (maxWidth != null) {
    final maxDx = math.max(0.0, maxWidth - painter.width);
    dx = dx.clamp(0.0, maxDx);
  }
  final dy = anchor.dy - painter.height * (alignment.y + 1) / 2;
  painter.paint(canvas, Offset(dx, dy));
}

void _drawGrid(
  Canvas canvas,
  _Geometry geometry,
  List<String> labels,
  List<double> fractions,
  Color gridColor,
  TextStyle labelStyle,
) {
  final paint = Paint()
    ..color = gridColor
    ..strokeWidth = 1;

  for (var i = 0; i < fractions.length; i++) {
    final fraction = fractions[i];
    final y = geometry.plot.bottom - geometry.plot.height * fraction;
    canvas.drawLine(
      Offset(geometry.plot.left, y),
      Offset(geometry.plot.right, y),
      paint,
    );
    _drawText(
      canvas,
      labels[i],
      Offset(geometry.plot.left - 5, y),
      labelStyle,
      alignment: Alignment.centerRight,
    );
  }
}

void _drawSeries({
  required Canvas canvas,
  required _Geometry geometry,
  required List<TrendPoint> points,
  required double? Function(TrendPoint point) selector,
  required double max,
  required Color color,
  required bool fill,
  required double strokeWidth,
}) {
  Path? line;
  Path? area;
  double? lastX;
  double? lastY;

  for (final point in points) {
    final value = selector(point);
    if (value == null) {
      continue;
    }
    final x = geometry.xFor(point.timestamp);
    final y = geometry.yFor(value, max);

    if (line == null) {
      line = Path()..moveTo(x, y);
      if (fill) {
        area = Path()
          ..moveTo(x, geometry.plot.bottom)
          ..lineTo(x, y);
      }
    } else {
      line.lineTo(x, y);
      area?.lineTo(x, y);
    }

    lastX = x;
    lastY = y;
  }

  if (line == null || lastX == null || lastY == null) {
    return;
  }

  if (fill && area != null) {
    area
      ..lineTo(lastX, geometry.plot.bottom)
      ..close();
    final shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [color.withValues(alpha: 0.24), color.withValues(alpha: 0.03)],
    ).createShader(geometry.plot);
    canvas.drawPath(area, Paint()..shader = shader);
  }

  canvas.drawPath(
    line,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );

  canvas.drawCircle(Offset(lastX, lastY), 3.4, Paint()..color = color);
  canvas.drawCircle(
    Offset(lastX, lastY),
    1.4,
    Paint()..color = Colors.white.withValues(alpha: 0.85),
  );
}

class _UpperTrendPainter extends CustomPainter {
  const _UpperTrendPainter({
    required this.points,
    required this.windowStart,
    required this.windowEnd,
    required this.tiltColor,
    required this.moistureColor,
    required this.gridColor,
    required this.labelStyle,
  });

  final List<TrendPoint> points;
  final DateTime windowStart;
  final DateTime windowEnd;
  final Color tiltColor;
  final Color moistureColor;
  final Color gridColor;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 33.0;
    const right = 8.0;
    const top = 8.0;
    const bottom = 22.0;
    final plot = Rect.fromLTRB(
      left,
      top,
      math.max(left, size.width - right),
      math.max(top, size.height - bottom),
    );
    final geometry = _Geometry(
      plot: plot,
      windowStart: windowStart,
      windowEnd: windowEnd,
    );

    _drawGrid(
      canvas,
      geometry,
      const ['0', '25', '50', '75', '100'],
      const [0, 0.25, 0.5, 0.75, 1],
      gridColor,
      labelStyle,
    );

    // Label waktu pada menit bulat agar urut (tanpa menit yang terlewati).
    final localStart = windowStart.toLocal();
    final localEnd = windowEnd.toLocal();
    var tick = DateTime(
      localStart.year,
      localStart.month,
      localStart.day,
      localStart.hour,
      localStart.minute,
    );
    if (tick.isBefore(localStart)) {
      tick = tick.add(const Duration(minutes: 1));
    }
    while (!tick.isAfter(localEnd)) {
      final x = geometry.xFor(tick);
      _drawText(
        canvas,
        formatClock(tick, withSeconds: false),
        Offset(x, plot.bottom + 6),
        labelStyle,
        alignment: Alignment.topCenter,
        maxWidth: size.width,
      );
      tick = tick.add(const Duration(minutes: 1));
    }

    _drawSeries(
      canvas: canvas,
      geometry: geometry,
      points: points,
      selector: (point) => point.moisture,
      max: 100,
      color: moistureColor,
      fill: true,
      strokeWidth: 2.2,
    );
    _drawSeries(
      canvas: canvas,
      geometry: geometry,
      points: points,
      selector: (point) => point.tilt,
      max: 100,
      color: tiltColor,
      fill: false,
      strokeWidth: 2,
    );
  }

  @override
  bool shouldRepaint(covariant _UpperTrendPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.windowEnd != windowEnd ||
        oldDelegate.tiltColor != tiltColor ||
        oldDelegate.moistureColor != moistureColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.labelStyle != labelStyle;
  }
}

class _LowerTrendPainter extends CustomPainter {
  const _LowerTrendPainter({
    required this.points,
    required this.windowStart,
    required this.windowEnd,
    required this.color,
    required this.gridColor,
    required this.labelStyle,
  });

  final List<TrendPoint> points;
  final DateTime windowStart;
  final DateTime windowEnd;
  final Color color;
  final Color gridColor;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 33.0;
    const right = 8.0;
    const top = 4.0;
    const bottom = 6.0;
    final plot = Rect.fromLTRB(
      left,
      top,
      math.max(left, size.width - right),
      math.max(top, size.height - bottom),
    );
    final geometry = _Geometry(
      plot: plot,
      windowStart: windowStart,
      windowEnd: windowEnd,
    );

    _drawGrid(
      canvas,
      geometry,
      const ['0', '0,25', '0,5'],
      const [0, 0.5, 1],
      gridColor,
      labelStyle,
    );

    _drawSeries(
      canvas: canvas,
      geometry: geometry,
      points: points,
      selector: (point) => point.vibration,
      max: ThresholdConfig.vibrationMax,
      color: color,
      fill: true,
      strokeWidth: 2,
    );
  }

  @override
  bool shouldRepaint(covariant _LowerTrendPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.windowEnd != windowEnd ||
        oldDelegate.color != color ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.labelStyle != labelStyle;
  }
}
