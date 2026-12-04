import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';

/// Tiga chip fitur: Real-time, Notifikasi, dan Multi-sensor.
///
/// Baris dibungkus [FittedBox] agar tetap satu baris dan tidak meluber pada
/// layar sempit (mis. 360 px).
class TerraFeatureChips extends StatelessWidget {
  const TerraFeatureChips({super.key, required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TerraFeatureChip(
              icon: Icons.bolt_rounded,
              label: 'Real-time',
              scale: scale,
            ),
            SizedBox(width: 8 * scale),
            TerraFeatureChip(
              icon: Icons.notifications_none_rounded,
              label: 'Notifikasi',
              scale: scale,
            ),
            SizedBox(width: 8 * scale),
            TerraFeatureChip(
              icon: Icons.wifi_tethering_rounded,
              label: 'Multi-sensor',
              scale: scale,
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu chip fitur.
class TerraFeatureChip extends StatelessWidget {
  const TerraFeatureChip({
    super.key,
    required this.icon,
    required this.label,
    required this.scale,
  });

  final IconData icon;
  final String label;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final colors = TerraPalette.of(context).login;

    return Container(
      height: 31 * scale,
      padding: EdgeInsets.symmetric(horizontal: 14 * scale),
      decoration: BoxDecoration(
        color: colors.chipSurface,
        borderRadius: BorderRadius.circular(16 * scale),
        border: Border.all(color: colors.chipBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14 * scale, color: colors.chipIcon),
          SizedBox(width: 7 * scale),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: colors.chipText,
            ),
          ),
        ],
      ),
    );
  }
}
