import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';

/// Headline dua baris. Subjudul hanya muncul pada tema terang sesuai desain.
class TerraLoginHeroText extends StatelessWidget {
  const TerraLoginHeroText({
    super.key,
    required this.showSubtitle,
    required this.scale,
  });

  final bool showSubtitle;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final colors = TerraPalette.of(context).login;

    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Pantau lereng,',
            maxLines: 1,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 27.5,
              height: 1.14,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: colors.heading,
            ),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'waspada lebih dini.',
            maxLines: 1,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 27.5,
              height: 1.14,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: colors.accent,
            ),
          ),
        ),
        if (showSubtitle) ...[
          SizedBox(height: 11 * scale),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 26 * scale),
            child: Text(
              'Masuk untuk memantau kondisi lereng secara\nreal-time.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, height: 1.35, color: colors.body),
            ),
          ),
        ],
      ],
    );
  }
}
