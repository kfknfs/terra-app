import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';

/// Footer monospace di bagian bawah kartu login.
class TerraLoginFooter extends StatelessWidget {
  const TerraLoginFooter({super.key, required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    final colors = TerraPalette.of(context).login;

    final style = TextStyle(
      fontFamily: 'monospace',
      fontSize: 11.8,
      height: 1.25,
      letterSpacing: 0.3,
      color: colors.footer,
    );

    return Column(
      children: [
        Text(
          'Politeknik Negeri Semarang',
          textAlign: TextAlign.center,
          style: style,
        ),
        Text(
          '\u00b7 Kelompok APHELION \u00b7 v1.0',
          textAlign: TextAlign.center,
          style: style,
        ),
      ],
    );
  }
}
