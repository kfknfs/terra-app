import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';

/// Identitas logo, wordmark, dan subjudul singkat TERRA di layar masuk.
class TerraBrandBlock extends StatelessWidget {
  const TerraBrandBlock({super.key, required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final badgeDim = 74 * scale;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.line),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox.square(
              dimension: badgeDim,
              child: Builder(
                builder: (context) {
                  final cache =
                      (badgeDim * MediaQuery.devicePixelRatioOf(context))
                          .round()
                          .clamp(128, 384);
                  return Image.asset(
                    'assets/images/terra_logo_badge.png',
                    fit: BoxFit.cover,
                    cacheWidth: cache,
                    cacheHeight: cache,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.high,
                    semanticLabel: 'Logo TERRA',
                  );
                },
              ),
            ),
          ),
        ),
        SizedBox(height: 16 * scale),
        Text(
          'TERRA',
          textAlign: TextAlign.center,
          style: TerraTypography.display(
            palette.textPrimary,
            size: 26,
          ).copyWith(letterSpacing: 4.5),
        ),
        SizedBox(height: 6 * scale),
        Text(
          'Pemantau Lereng & Peringatan Dini',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TerraTypography.monoLabel(
            palette.textMuted,
            size: 11,
            weight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
