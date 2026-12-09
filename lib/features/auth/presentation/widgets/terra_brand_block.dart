import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';

/// Logo, wordmark, dan tagline TERRA.
///
/// Logo memakai aset `assets/images/Logo.png` yang sudah memuat badge biru,
/// ikon gunung, dan glow, sehingga tidak perlu digambar ulang.
class TerraBrandBlock extends StatelessWidget {
  const TerraBrandBlock({super.key, required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    final colors = TerraPalette.of(context).login;

    return Column(
      children: [
        SizedBox.square(
          dimension: 100 * scale,
          child: Builder(
            builder: (context) {
              final cache =
                  (100 * scale * MediaQuery.devicePixelRatioOf(context))
                      .round()
                      .clamp(128, 512);
              return Image.asset(
                'assets/images/Logo.png',
                fit: BoxFit.contain,
                cacheWidth: cache,
                cacheHeight: cache,
                gaplessPlayback: true,
                filterQuality: FilterQuality.high,
                semanticLabel: 'Logo TERRA',
              );
            },
          ),
        ),
        Text(
          'TERRA',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 30,
            height: 1,
            fontWeight: FontWeight.w800,
            letterSpacing: 5,
            color: colors.heading,
          ),
        ),
        SizedBox(height: 7 * scale),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Landslide Early Warning System',
            maxLines: 1,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              height: 1,
              letterSpacing: 0.1,
              color: colors.body,
            ),
          ),
        ),
      ],
    );
  }
}
