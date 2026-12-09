import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../../about/domain/app_changelog.dart';

/// Footer monospace dengan versi dinamis dari [AppVersionMeta].
class TerraLoginFooter extends StatelessWidget {
  const TerraLoginFooter({super.key, required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final style = TerraTypography.monoLabel(
      palette.textMuted,
      size: 11,
      weight: FontWeight.w500,
    );

    return Column(
      children: [
        Text(
          'Politeknik Negeri Semarang',
          textAlign: TextAlign.center,
          style: style,
        ),
        const SizedBox(height: 2),
        Text(
          'Kelompok APHELION · ${AppVersionMeta.displayVersion}',
          textAlign: TextAlign.center,
          style: style,
        ),
      ],
    );
  }
}
