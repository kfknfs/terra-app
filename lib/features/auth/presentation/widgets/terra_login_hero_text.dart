import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';

/// Judul singkat dua baris pada kanvas hero layar masuk.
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
    final palette = TerraPalette.of(context);

    return Column(
      children: [
        Text(
          'Pantau lereng,',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TerraTypography.display(palette.textPrimary, size: 24),
        ),
        const SizedBox(height: 2),
        Text(
          'waspada lebih dini.',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TerraTypography.display(palette.textSecondary, size: 24),
        ),
        if (showSubtitle) ...[
          SizedBox(height: 10 * scale),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20 * scale),
            child: Text(
              'Pantau kondisi lereng secara real-time.',
              textAlign: TextAlign.center,
              style: TerraTypography.body(palette.textMuted, size: 13),
            ),
          ),
        ],
      ],
    );
  }
}
