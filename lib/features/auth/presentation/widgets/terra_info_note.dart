import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';

/// Kotak informasi kecil di bawah tombol Google.
class TerraInfoNote extends StatelessWidget {
  const TerraInfoNote({super.key, required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    final colors = TerraPalette.of(context).login;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 14 * scale,
        vertical: 12 * scale,
      ),
      decoration: BoxDecoration(
        color: colors.noteSurface,
        borderRadius: BorderRadius.circular(14 * scale),
        border: Border.all(color: colors.noteBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 1 * scale),
            child: Icon(
              Icons.lock_outline_rounded,
              size: 15 * scale,
              color: colors.noteIcon,
            ),
          ),
          SizedBox(width: 10 * scale),
          Expanded(
            child: Text(
              'Autentikasi lewat Firebase. Data sensor hanya bisa dilihat oleh '
              'akun yang sudah masuk.',
              style: TextStyle(
                fontSize: 11.5,
                height: 1.5,
                color: colors.noteText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
