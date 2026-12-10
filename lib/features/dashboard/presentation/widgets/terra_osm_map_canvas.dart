import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../domain/terra_geo_math.dart';
import '../../domain/terra_status.dart';

/// Kanvas peta OpenStreetMap ringan tanpa paket eksternal.
///
/// Merender tile OSM (`tile.openstreetmap.org`) secara langsung dengan fallback
/// grid topografi instrumen bila offline atau dalam lingkungan unit/widget test.
/// Mendukung pin status Node-01, pin Posisi Anda, garis jarak putus-putus,
/// serta interaksi geser dan zoom saat [interactive] aktif.
class TerraOsmMapCanvas extends StatefulWidget {
  const TerraOsmMapCanvas({
    super.key,
    required this.center,
    required this.zoom,
    this.nodePoint,
    this.userPoint,
    this.nodeStatus,
    this.interactive = false,
    this.onCameraChanged,
  });

  final LatLngPoint center;
  final double zoom;
  final LatLngPoint? nodePoint;
  final LatLngPoint? userPoint;
  final TerraStatus? nodeStatus;
  final bool interactive;
  final void Function(LatLngPoint center, double zoom)? onCameraChanged;

  @override
  State<TerraOsmMapCanvas> createState() => _TerraOsmMapCanvasState();
}

class _TerraOsmMapCanvasState extends State<TerraOsmMapCanvas> {
  static const Map<String, String> _osmHeaders = <String, String>{
    'User-Agent': 'TERRA-LEWS/1.7.0 (https://github.com/kfknfs/terra-app)',
  };

  /// Matriks peredup halus agar tile OSM terang menyatu nyaman pada tema Gelap.
  static const List<double> _darkTileMatrix = <double>[
    -0.84, 0, 0, 0, 232,
    0, -0.82, 0, 0, 234,
    0, 0, -0.74, 0, 240,
    0, 0, 0, 1, 0,
  ];

  double _scaleStartZoom = 15.0;
  LatLngPoint? _focalStartPoint;
  Offset? _lastFocalPoint;

  bool get _allowNetworkTiles =>
      !Platform.environment.containsKey('FLUTTER_TEST');

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final nodeColor = switch (widget.nodeStatus) {
      TerraStatus.bahaya => palette.danger,
      TerraStatus.waspada => const Color(0xFFF59E0B),
      TerraStatus.aman => palette.safe,
      null => palette.accent,
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320.0;
        final height = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 140.0;
        final zoom = widget.zoom.clamp(5.0, 18.0);
        final tileZoom = zoom.floor().clamp(5, 18);
        final zoomScale = math.pow(2.0, zoom - tileZoom).toDouble();
        final scaledTilePx = TerraGeoMath.tileSize * zoomScale;

        final (centerWorldX, centerWorldY) = TerraGeoMath.latLngToWorldPx(
          widget.center,
          zoom,
        );
        final originWorldX = centerWorldX - width / 2.0;
        final originWorldY = centerWorldY - height / 2.0;

        Offset project(LatLngPoint p) {
          final (wx, wy) = TerraGeoMath.latLngToWorldPx(p, zoom);
          return Offset(wx - originWorldX, wy - originWorldY);
        }

        final nodeOffset = widget.nodePoint != null
            ? project(widget.nodePoint!)
            : null;
        final userOffset = widget.userPoint != null
            ? project(widget.userPoint!)
            : null;

        final distanceMeters =
            (widget.nodePoint != null && widget.userPoint != null)
            ? TerraGeoMath.haversineMeters(
                widget.userPoint!,
                widget.nodePoint!,
              )
            : null;

        final tiles = <Widget>[];
        if (_allowNetworkTiles) {
          final maxTileIdx = (1 << tileZoom) - 1;
          final minTx = (originWorldX / scaledTilePx).floor();
          final maxTx = ((originWorldX + width) / scaledTilePx).floor();
          final minTy = (originWorldY / scaledTilePx).floor().clamp(
            0,
            maxTileIdx,
          );
          final maxTy = ((originWorldY + height) / scaledTilePx).floor().clamp(
            0,
            maxTileIdx,
          );

          for (var ty = minTy; ty <= maxTy; ty++) {
            for (var tx = minTx; tx <= maxTx; tx++) {
              final wrappedX = ((tx % (maxTileIdx + 1)) + (maxTileIdx + 1)) %
                  (maxTileIdx + 1);
              final left = tx * scaledTilePx - originWorldX;
              final top = ty * scaledTilePx - originWorldY;
              final url =
                  'https://tile.openstreetmap.org/$tileZoom/$wrappedX/$ty.png';
              tiles.add(
                Positioned(
                  left: left,
                  top: top,
                  width: scaledTilePx + 0.6,
                  height: scaledTilePx + 0.6,
                  child: Image.network(
                    url,
                    headers: _osmHeaders,
                    fit: BoxFit.fill,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.low,
                    cacheWidth: 256,
                    cacheHeight: 256,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              );
            }
          }
        }

        Widget tileLayer = Stack(children: tiles);
        if (isDark && tiles.isNotEmpty) {
          tileLayer = ColorFiltered(
            colorFilter: const ColorFilter.matrix(_darkTileMatrix),
            child: tileLayer,
          );
        }

        final mapContent = ClipRect(
          child: ColoredBox(
            color: isDark
                ? const Color(0xFF0E172B)
                : const Color(0xFFE7EEF6),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Latar kontur topografi halus sebagai dasar & fallback offline.
                CustomPaint(
                  painter: _TopoGridBackdropPainter(
                    isDark: isDark,
                    originWorldX: originWorldX,
                    originWorldY: originWorldY,
                  ),
                ),
                if (tiles.isNotEmpty) tileLayer,
                // Garis jarak putus-putus antara Posisi Anda dan Node-01.
                if (nodeOffset != null && userOffset != null)
                  CustomPaint(
                    painter: _DistanceVectorPainter(
                      from: userOffset,
                      to: nodeOffset,
                      color: nodeColor,
                      isDark: isDark,
                    ),
                  ),
                if (nodeOffset != null &&
                    userOffset != null &&
                    distanceMeters != null)
                  _DistancePillOverlay(
                    midpoint: Offset(
                      (nodeOffset.dx + userOffset.dx) / 2.0,
                      (nodeOffset.dy + userOffset.dy) / 2.0,
                    ),
                    label: TerraGeoMath.formatDistance(distanceMeters),
                    maxWidth: width,
                    maxHeight: height,
                  ),
                if (userOffset != null)
                  _MapPinOverlay(
                    position: userOffset,
                    label: 'Anda',
                    color: const Color(0xFF2563EB),
                    isNode: false,
                    labelBelow:
                        nodeOffset != null && userOffset.dy >= nodeOffset.dy,
                  ),
                if (nodeOffset != null)
                  _MapPinOverlay(
                    position: nodeOffset,
                    label: 'Node-01',
                    color: nodeColor,
                    isNode: true,
                    labelBelow:
                        userOffset != null && nodeOffset.dy > userOffset.dy,
                  ),
                // Indikator arah Utara + atribusi OpenStreetMap.
                Positioned(
                  right: 6,
                  bottom: 5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: (isDark ? const Color(0xFF080D1A) : Colors.white)
                          .withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '© OpenStreetMap',
                      style: TerraTypography.caption(
                        palette.textMuted,
                        size: 9,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

        if (!widget.interactive) {
          return mapContent;
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: (details) {
            _scaleStartZoom = zoom;
            _focalStartPoint = widget.center;
            _lastFocalPoint = details.localFocalPoint;
          },
          onScaleUpdate: (details) {
            final callback = widget.onCameraChanged;
            if (callback == null || _lastFocalPoint == null) {
              return;
            }
            final nextZoom =
                (_scaleStartZoom + math.log(details.scale) / math.ln2)
                    .clamp(5.0, 18.0);
            final delta = details.localFocalPoint - _lastFocalPoint!;
            _lastFocalPoint = details.localFocalPoint;
            final baseCenter = _focalStartPoint ?? widget.center;
            final (cx, cy) = TerraGeoMath.latLngToWorldPx(baseCenter, nextZoom);
            final nextCenter = TerraGeoMath.worldPxToLatLng(
              cx - delta.dx,
              cy - delta.dy,
              nextZoom,
            );
            _focalStartPoint = nextCenter;
            callback(nextCenter, nextZoom);
          },
          onScaleEnd: (_) {
            _focalStartPoint = null;
            _lastFocalPoint = null;
          },
          child: mapContent,
        );
      },
    );
  }
}

class _MapPinOverlay extends StatelessWidget {
  const _MapPinOverlay({
    required this.position,
    required this.label,
    required this.color,
    required this.isNode,
    this.labelBelow = false,
  });

  final Offset position;
  final String label;
  final Color color;
  final bool isNode;
  final bool labelBelow;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final tagBg = isDark ? const Color(0xEE0F172A) : const Color(0xF0FFFFFF);
    final dotRadius = isNode ? 11.0 : 7.0;

    final tagWidget = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: tagBg,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: color.withValues(alpha: 0.7),
          width: 1,
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TerraTypography.monoLabel(
          palette.textPrimary,
          size: 9.5,
          weight: FontWeight.w700,
        ),
      ),
    );

    final dotWidget = isNode
        ? Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.24),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          )
        : Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.2),
            ),
          );

    return Positioned(
      left: position.dx - 44,
      top: labelBelow
          ? position.dy - dotRadius
          : position.dy - (isNode ? 34 : 28),
      width: 88,
      child: IgnorePointer(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: labelBelow
              ? [dotWidget, const SizedBox(height: 3), tagWidget]
              : [tagWidget, const SizedBox(height: 2), dotWidget],
        ),
      ),
    );
  }
}

class _DistancePillOverlay extends StatelessWidget {
  const _DistancePillOverlay({
    required this.midpoint,
    required this.label,
    required this.maxWidth,
    required this.maxHeight,
  });

  final Offset midpoint;
  final String label;
  final double maxWidth;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final left = (midpoint.dx - 34)
        .clamp(6.0, math.max(6.0, maxWidth - 74))
        .toDouble();
    final top = (midpoint.dy - 11)
        .clamp(6.0, math.max(6.0, maxHeight - 28))
        .toDouble();

    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: (isDark ? const Color(0xFF080D1A) : Colors.white)
                .withValues(alpha: 0.90),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: palette.line),
          ),
          child: Text(
            label,
            maxLines: 1,
            style: TerraTypography.monoLabel(
              palette.textPrimary,
              size: 10,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _TopoGridBackdropPainter extends CustomPainter {
  const _TopoGridBackdropPainter({
    required this.isDark,
    required this.originWorldX,
    required this.originWorldY,
  });

  final bool isDark;
  final double originWorldX;
  final double originWorldY;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = (isDark ? const Color(0xFF1E293B) : const Color(0xFFCBD5E1))
          .withValues(alpha: 0.55)
      ..strokeWidth = 0.8;

    const step = 36.0;
    final startX = -(originWorldX % step);
    final startY = -(originWorldY % step);
    for (var x = startX; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = startY; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Garis kontur lereng dekoratif halus agar fallback offline tetap informatif.
    final contourPaint = Paint()
      ..color = (isDark ? const Color(0xFF334155) : const Color(0xFF94A3B8))
          .withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (var i = 0; i < 3; i++) {
      final path = Path();
      final baseY = size.height * (0.24 + i * 0.25);
      path.moveTo(0, baseY);
      path.quadraticBezierTo(
        size.width * 0.35,
        baseY - 16 + i * 6,
        size.width * 0.68,
        baseY + 10 - i * 4,
      );
      path.quadraticBezierTo(
        size.width * 0.85,
        baseY + 18,
        size.width,
        baseY - 4,
      );
      canvas.drawPath(path, contourPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TopoGridBackdropPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.originWorldX != originWorldX ||
        oldDelegate.originWorldY != originWorldY;
  }
}

class _DistanceVectorPainter extends CustomPainter {
  const _DistanceVectorPainter({
    required this.from,
    required this.to,
    required this.color,
    required this.isDark,
  });

  final Offset from;
  final Offset to;
  final Color color;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final total = (to - from).distance;
    if (total < 6) {
      return;
    }
    final dir = (to - from) / total;
    final outlinePaint = Paint()
      ..color = (isDark ? const Color(0xFF080D1A) : Colors.white)
          .withValues(alpha: 0.72)
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;
    final dashPaint = Paint()
      ..color = color
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    const dashLen = 7.0;
    const gapLen = 5.0;
    var cursor = 0.0;
    while (cursor < total) {
      final end = math.min(cursor + dashLen, total);
      final p1 = from + dir * cursor;
      final p2 = from + dir * end;
      canvas.drawLine(p1, p2, outlinePaint);
      canvas.drawLine(p1, p2, dashPaint);
      cursor += dashLen + gapLen;
    }
  }

  @override
  bool shouldRepaint(covariant _DistanceVectorPainter oldDelegate) {
    return oldDelegate.from != from ||
        oldDelegate.to != to ||
        oldDelegate.color != color ||
        oldDelegate.isDark != isDark;
  }
}
