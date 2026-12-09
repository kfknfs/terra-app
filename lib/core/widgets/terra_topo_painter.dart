import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/terra_palette.dart';

/// Garis kontur topografi tipis ber-cache untuk layar Splash dan Login.
///
/// Menggantikan ilustrasi gunung generik dan radial orb biru agar identitas
/// geofisika TERRA terasa sejak bingkai pertama tanpa mengganggu keterbacaan.
class TerraTopoBackground extends StatelessWidget {
  const TerraTopoBackground({
    super.key,
    this.centerAlignment = const Alignment(0, -0.15),
    this.ringCount = 7,
  });

  final Alignment centerAlignment;
  final int ringCount;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final lineColor = palette.textPrimary.withValues(
      alpha: isDark ? 0.055 : 0.065,
    );
    final datumColor = palette.textPrimary.withValues(
      alpha: isDark ? 0.09 : 0.10,
    );

    return RepaintBoundary(
      child: CustomPaint(
        painter: _TerraTopoPainter(
          lineColor: lineColor,
          datumColor: datumColor,
          centerAlignment: centerAlignment,
          ringCount: ringCount,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _TerraTopoPainter extends CustomPainter {
  const _TerraTopoPainter({
    required this.lineColor,
    required this.datumColor,
    required this.centerAlignment,
    required this.ringCount,
  });

  final Color lineColor;
  final Color datumColor;
  final Alignment centerAlignment;
  final int ringCount;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final cx = size.width * (0.5 + centerAlignment.x * 0.5);
    final cy = size.height * (0.5 + centerAlignment.y * 0.5);
    final maxR = math.max(size.width, size.height) * 0.72;

    final contourPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final datumPaint = Paint()
      ..color = datumColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Garis sumbu datum halus (horizontal & vertikal melewati titik pusat).
    canvas.drawLine(Offset(0, cy), Offset(size.width, cy), contourPaint);
    canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), contourPaint);

    // Lingkaran kontur elevasi organik (elips miring bertahap seperti peta topo).
    const samples = 72;
    for (var ring = 1; ring <= ringCount; ring++) {
      final frac = ring / ringCount;
      final rx = maxR * (0.14 + frac * 0.86);
      final ry = rx * (0.58 + (ring.isEven ? 0.06 : -0.04));
      final phase = ring * 0.65;
      final path = Path();

      for (var i = 0; i <= samples; i++) {
        final theta = (i / samples) * math.pi * 2;
        final wobble =
            1.0 +
            0.09 * math.sin(theta * 2 + phase) +
            0.05 * math.cos(theta * 3 - phase * 0.7);
        final px = cx + math.cos(theta) * rx * wobble;
        final py = cy + math.sin(theta) * ry * wobble;
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      path.close();
      canvas.drawPath(path, ring == 2 || ring == 5 ? datumPaint : contourPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TerraTopoPainter oldDelegate) {
    return oldDelegate.lineColor != lineColor ||
        oldDelegate.datumColor != datumColor ||
        oldDelegate.centerAlignment != centerAlignment ||
        oldDelegate.ringCount != ringCount;
  }
}
