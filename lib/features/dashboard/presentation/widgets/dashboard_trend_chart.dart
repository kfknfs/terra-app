import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/config/threshold_config.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_view_state.dart';

/// Grafik seismograf 3 panel berskala terpisah (Kemiringan 0-40°, Kelembapan
/// 0-100%, Getaran 0-0,5 g) dengan garis ambang kalibrasi ML dinamis dan
/// crosshair sentuh yang terisolasi via [ValueNotifier].
class DashboardTrendChart extends StatefulWidget {
  const DashboardTrendChart({
    super.key,
    required this.points,
    required this.windowEnd,
    this.isLive = true,
    this.dangerTiltThreshold = ThresholdConfig.tiltBahayaNormal,
  });

  final List<TrendPoint> points;
  final DateTime windowEnd;
  final bool isLive;
  final double dangerTiltThreshold;

  @override
  State<DashboardTrendChart> createState() => _DashboardTrendChartState();
}

class _DashboardTrendChartState extends State<DashboardTrendChart> {
  final ValueNotifier<int?> _scrubIndex = ValueNotifier<int?>(null);

  @override
  void dispose() {
    _scrubIndex.dispose();
    super.dispose();
  }

  void _updateScrub(double localDx, double width) {
    if (widget.points.isEmpty || width <= 46) {
      return;
    }
    const left = 36.0;
    const right = 8.0;
    final plotWidth = math.max(1.0, width - left - right);
    final ratio = ((localDx - left) / plotWidth).clamp(0.0, 1.0);
    final windowStart = widget.windowEnd.subtract(ThresholdConfig.trendWindow);
    final totalMs = widget.windowEnd.difference(windowStart).inMilliseconds;
    final targetMs =
        windowStart.millisecondsSinceEpoch + (totalMs * ratio).round();

    var bestIdx = 0;
    var bestDiff = 1 << 62;
    for (var i = 0; i < widget.points.length; i++) {
      final diff = (widget.points[i].timestamp.millisecondsSinceEpoch - targetMs)
          .abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        bestIdx = i;
      }
    }
    _scrubIndex.value = bestIdx;
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final windowStart = widget.windowEnd.subtract(ThresholdConfig.trendWindow);
    final labelStyle = TextStyle(
      fontFamily: TerraTypography.monoFamily,
      fontSize: 9.5,
      height: 1.1,
      fontWeight: FontWeight.w500,
      color: palette.textMuted,
      fontFeatures: TerraTypography.tabular,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _updateScrub(d.localPosition.dx, width),
          onHorizontalDragStart: (d) => _updateScrub(d.localPosition.dx, width),
          onHorizontalDragUpdate: (d) =>
              _updateScrub(d.localPosition.dx, width),
          onHorizontalDragEnd: (_) => _scrubIndex.value = null,
          onHorizontalDragCancel: () => _scrubIndex.value = null,
          child: ValueListenableBuilder<int?>(
            valueListenable: _scrubIndex,
            builder: (_, idx, _) {
              final scrubbed =
                  (idx != null && idx >= 0 && idx < widget.points.length)
                  ? widget.points[idx]
                  : null;
              final scrubTime = scrubbed?.timestamp;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ScrubBanner(
                    scrubbed: scrubbed,
                    palette: palette,
                    colors: colors,
                  ),
                  const SizedBox(height: 10),
                  _PanelTitleRow(
                    title: 'Kemiringan (°)',
                    color: colors.chartTilt,
                    thresholdHint:
                        'WASPADA ${ThresholdConfig.tiltWaspada.round()}° · '
                        'BAHAYA ${widget.dangerTiltThreshold.round()}°',
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 102,
                    width: double.infinity,
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _SeriesPanelPainter(
                          points: widget.points,
                          windowStart: windowStart,
                          windowEnd: widget.windowEnd,
                          selector: (p) => p.tilt,
                          maxValue: 40,
                          gridLabels: const ['0°', '20°', '40°'],
                          gridFractions: const [0, 0.5, 1],
                          color: colors.chartTilt,
                          gridColor: colors.chartGrid,
                          labelStyle: labelStyle,
                          fill: true,
                          showTimeAxis: false,
                          scrubTime: scrubTime,
                          scrubLineColor: palette.textPrimary,
                          referenceLines: [
                            _RefLine(
                              value: ThresholdConfig.tiltWaspada,
                              color: palette.warning,
                            ),
                            _RefLine(
                              value: widget.dangerTiltThreshold,
                              color: palette.danger,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _PanelTitleRow(
                    title: 'Kelembapan Tanah (%)',
                    color: colors.chartMoisture,
                    thresholdHint: 'BASAH >= 69%',
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 76,
                    width: double.infinity,
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _SeriesPanelPainter(
                          points: widget.points,
                          windowStart: windowStart,
                          windowEnd: widget.windowEnd,
                          selector: (p) => p.moisture,
                          maxValue: 100,
                          gridLabels: const ['0%', '50%', '100%'],
                          gridFractions: const [0, 0.5, 1],
                          color: colors.chartMoisture,
                          gridColor: colors.chartGrid,
                          labelStyle: labelStyle,
                          fill: true,
                          showTimeAxis: false,
                          scrubTime: scrubTime,
                          scrubLineColor: palette.textPrimary,
                          referenceLines: [
                            _RefLine(
                              value: ThresholdConfig.moistureBahaya,
                              color: palette.warning,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _PanelTitleRow(
                    title: 'Getaran (g)',
                    color: colors.chartVibration,
                    thresholdHint: 'Pemicu 0,1 g',
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 82,
                    width: double.infinity,
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _SeriesPanelPainter(
                          points: widget.points,
                          windowStart: windowStart,
                          windowEnd: widget.windowEnd,
                          selector: (p) => p.vibration,
                          maxValue: ThresholdConfig.vibrationMax,
                          gridLabels: const ['0', '0,25', '0,5'],
                          gridFractions: const [0, 0.5, 1],
                          color: colors.chartVibration,
                          gridColor: colors.chartGrid,
                          labelStyle: labelStyle,
                          fill: true,
                          showTimeAxis: true,
                          scrubTime: scrubTime,
                          scrubLineColor: palette.textPrimary,
                          referenceLines: [
                            _RefLine(
                              value: ThresholdConfig.vibrationEventThreshold,
                              color: palette.warning,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _ScrubBanner extends StatelessWidget {
  const _ScrubBanner({
    required this.scrubbed,
    required this.palette,
    required this.colors,
  });

  final TrendPoint? scrubbed;
  final TerraPalette palette;
  final TerraDashboardColors colors;

  @override
  Widget build(BuildContext context) {
    if (scrubbed == null) {
      return Text(
        'Sentuh atau geser grafik untuk detail waktu',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TerraTypography.caption(
          palette.textMuted,
          size: 11,
          height: 1.3,
        ),
      );
    }

    final p = scrubbed!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.line),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 4,
        children: [
          Text(
            formatClock(p.timestamp),
            style: TerraTypography.monoLabel(
              palette.textPrimary,
              size: 11,
              weight: FontWeight.w700,
            ),
          ),
          Text(
            'Miring ${formatAngle(p.tilt)}',
            style: TerraTypography.monoLabel(colors.chartTilt, size: 11),
          ),
          Text(
            'Tanah ${formatPercent(p.moisture)}',
            style: TerraTypography.monoLabel(colors.chartMoisture, size: 11),
          ),
          Text(
            'Getar ${formatGram(p.vibration)}',
            style: TerraTypography.monoLabel(colors.chartVibration, size: 11),
          ),
        ],
      ),
    );
  }
}

class _PanelTitleRow extends StatelessWidget {
  const _PanelTitleRow({
    required this.title,
    required this.color,
    required this.thresholdHint,
  });

  final String title;
  final Color color;
  final String thresholdHint;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TerraTypography.caption(palette.textSecondary, size: 11.5),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          thresholdHint,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TerraTypography.monoLabel(
            palette.textMuted,
            size: 10,
            weight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _RefLine {
  const _RefLine({required this.value, required this.color});

  final double value;
  final Color color;
}

class _SeriesPanelPainter extends CustomPainter {
  const _SeriesPanelPainter({
    required this.points,
    required this.windowStart,
    required this.windowEnd,
    required this.selector,
    required this.maxValue,
    required this.gridLabels,
    required this.gridFractions,
    required this.color,
    required this.gridColor,
    required this.labelStyle,
    required this.fill,
    required this.showTimeAxis,
    required this.scrubTime,
    required this.scrubLineColor,
    required this.referenceLines,
  });

  final List<TrendPoint> points;
  final DateTime windowStart;
  final DateTime windowEnd;
  final double? Function(TrendPoint point) selector;
  final double maxValue;
  final List<String> gridLabels;
  final List<double> gridFractions;
  final Color color;
  final Color gridColor;
  final TextStyle labelStyle;
  final bool fill;
  final bool showTimeAxis;
  final DateTime? scrubTime;
  final Color scrubLineColor;
  final List<_RefLine> referenceLines;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 36.0;
    const right = 8.0;
    const top = 6.0;
    final bottom = showTimeAxis ? 22.0 : 6.0;
    final plot = Rect.fromLTRB(
      left,
      top,
      math.max(left, size.width - right),
      math.max(top, size.height - bottom),
    );

    double xFor(DateTime time) {
      final total = windowEnd.difference(windowStart).inMilliseconds;
      if (total <= 0) {
        return plot.right;
      }
      final elapsed = time.difference(windowStart).inMilliseconds;
      return plot.left + plot.width * (elapsed / total).clamp(0.0, 1.0);
    }

    double yFor(double value) {
      return plot.bottom - plot.height * (value / maxValue).clamp(0.0, 1.0);
    }

    // Garis grid horizontal.
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i < gridFractions.length; i++) {
      final y = plot.bottom - plot.height * gridFractions[i];
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      _drawText(
        canvas,
        gridLabels[i],
        Offset(plot.left - 5, y),
        labelStyle,
        alignment: Alignment.centerRight,
      );
    }

    // Garis referensi ambang putus-putus.
    for (final ref in referenceLines) {
      final y = yFor(ref.value);
      final refPaint = Paint()
        ..color = ref.color.withValues(alpha: 0.55)
        ..strokeWidth = 1.0;
      var x = plot.left;
      while (x < plot.right) {
        final next = math.min(x + 4.0, plot.right);
        canvas.drawLine(Offset(x, y), Offset(next, y), refPaint);
        x = next + 3.5;
      }
    }

    // Sumbu waktu di panel paling bawah.
    if (showTimeAxis) {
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
        final x = xFor(tick);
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
    }

    // Garis seri data.
    Path? line;
    Path? area;
    double? lastX;
    double? lastY;
    for (final point in points) {
      final v = selector(point);
      if (v == null) {
        continue;
      }
      final x = xFor(point.timestamp);
      final y = yFor(v);
      if (line == null) {
        line = Path()..moveTo(x, y);
        if (fill) {
          area = Path()
            ..moveTo(x, plot.bottom)
            ..lineTo(x, y);
        }
      } else {
        line.lineTo(x, y);
        area?.lineTo(x, y);
      }
      lastX = x;
      lastY = y;
    }

    if (line != null && lastX != null && lastY != null) {
      if (fill && area != null) {
        area
          ..lineTo(lastX, plot.bottom)
          ..close();
        final shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.18),
            color.withValues(alpha: 0.01),
          ],
        ).createShader(plot);
        canvas.drawPath(area, Paint()..shader = shader);
      }

      canvas.drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      canvas.drawCircle(Offset(lastX, lastY), 3.0, Paint()..color = color);
    }

    // Crosshair scrub bila disentuh.
    if (scrubTime != null) {
      final sx = xFor(scrubTime!);
      canvas.drawLine(
        Offset(sx, plot.top),
        Offset(sx, plot.bottom),
        Paint()
          ..color = scrubLineColor.withValues(alpha: 0.65)
          ..strokeWidth = 1.2,
      );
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
      dx = dx.clamp(0.0, math.max(0.0, maxWidth - painter.width));
    }
    final dy = anchor.dy - painter.height * (alignment.y + 1) / 2;
    painter.paint(canvas, Offset(dx, dy));
    painter.dispose();
  }

  @override
  bool shouldRepaint(covariant _SeriesPanelPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.windowEnd != windowEnd ||
        oldDelegate.maxValue != maxValue ||
        oldDelegate.color != color ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.scrubTime != scrubTime ||
        oldDelegate.referenceLines.length != referenceLines.length;
  }
}
