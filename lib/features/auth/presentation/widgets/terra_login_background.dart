import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';

/// Latar area hero: glow di balik logo dan pegunungan berlapis seperti pada
/// frame Figma.
///
/// Gradien langit digambar oleh halaman agar tetap selebar layar. Widget ini
/// ditempatkan tepat pada area hero di atas kartu, sehingga dasar pegunungan
/// selalu mengikuti posisi atas kartu di semua tinggi layar.
class TerraLoginBackground extends StatelessWidget {
  const TerraLoginBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _TerraLoginBackgroundPainter(
        colors: TerraPalette.of(context).login,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _TerraLoginBackgroundPainter extends CustomPainter {
  const _TerraLoginBackgroundPainter({required this.colors});

  final TerraLoginColors colors;

  /// Titik ridge memakai x pada kanvas 390 dan y sebagai fraksi tinggi area.
  static const _farRidge = [
    Offset(0, 0.48),
    Offset(110, 0.41),
    Offset(205, 0.50),
    Offset(300, 0.43),
    Offset(390, 0.48),
  ];

  static const _midRidge = [
    Offset(0, 0.55),
    Offset(84, 0.45),
    Offset(150, 0.55),
    Offset(286, 0.36),
    Offset(390, 0.52),
  ];

  static const _nearRidge = [
    Offset(0, 0.64),
    Offset(70, 0.56),
    Offset(143, 0.64),
    Offset(216, 0.55),
    Offset(296, 0.66),
    Offset(352, 0.59),
    Offset(390, 0.64),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final contentScale = (math.min(size.width, 430) / 390)
        .clamp(0.9, 1.12)
        .toDouble();
    final glowCenter = Offset(size.width / 2, size.height * 0.32);
    final glowRadius = 110 * contentScale;
    final glowRect = Rect.fromCircle(center: glowCenter, radius: glowRadius);
    canvas.drawCircle(
      glowCenter,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [colors.accentSoft, colors.accentSoft.withValues(alpha: 0)],
        ).createShader(glowRect),
    );

    final scaleX = size.width / 390;
    _drawRidge(canvas, scaleX, size.height, _farRidge, colors.mountainFar);
    _drawRidge(canvas, scaleX, size.height, _midRidge, colors.mountainMid);
    _drawRidge(canvas, scaleX, size.height, _nearRidge, colors.mountainNear);
  }

  void _drawRidge(
    Canvas canvas,
    double scaleX,
    double height,
    List<Offset> points,
    Color color,
  ) {
    final path = Path()
      ..moveTo(points.first.dx * scaleX, points.first.dy * height);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx * scaleX, point.dy * height);
    }
    path
      ..lineTo(points.last.dx * scaleX, height)
      ..lineTo(points.first.dx * scaleX, height)
      ..close();

    canvas.drawPath(path, Paint()..color = color);

    final ridge = Path()
      ..moveTo(points.first.dx * scaleX, points.first.dy * height);
    for (final point in points.skip(1)) {
      ridge.lineTo(point.dx * scaleX, point.dy * height);
    }
    canvas.drawPath(
      ridge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeJoin = StrokeJoin.round
        ..color = colors.mountainRidge,
    );
  }

  @override
  bool shouldRepaint(covariant _TerraLoginBackgroundPainter oldDelegate) {
    return oldDelegate.colors != colors;
  }
}
