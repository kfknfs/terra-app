import 'package:flutter/material.dart';

import '../../../../core/motion/terra_motion.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../dashboard/domain/dashboard_condition.dart';
import '../../../dashboard/presentation/dashboard_style.dart';

/// Avatar maskot Geo dengan bingkai netral dan ring tipis penanda status.
class GeoMascotAvatar extends StatelessWidget {
  const GeoMascotAvatar({
    super.key,
    required this.condition,
    this.isSensorFault = false,
    this.size = 40,
    this.showStatusTint = true,
  });

  final DashboardCondition condition;
  final bool isSensorFault;
  final double size;
  final bool showStatusTint;

  static String assetFor(
    DashboardCondition condition, {
    bool isSensorFault = false,
  }) {
    if (isSensorFault) {
      return 'assets/images/geo_waspada.png';
    }
    return switch (condition) {
      DashboardCondition.aman => 'assets/images/geo_aman.png',
      DashboardCondition.waspada => 'assets/images/geo_waspada.png',
      DashboardCondition.bahaya => 'assets/images/geo_bahaya.png',
      DashboardCondition.menungguData ||
      DashboardCondition.dataUsang ||
      DashboardCondition.koneksiTerputus => 'assets/images/geo_idle.png',
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final accent = isSensorFault ? palette.warning : condition.accent(palette);
    final assetPath = assetFor(condition, isSensorFault: isSensorFault);
    final duration = TerraMotion.duration(context, TerraMotion.medium);

    final cacheSize = (size * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(48, 256);

    final image = Image.asset(
      assetPath,
      key: ValueKey<String>(assetPath),
      fit: BoxFit.contain,
      cacheWidth: cacheSize,
      cacheHeight: cacheSize,
      gaplessPlayback: true,
      filterQuality: FilterQuality.high,
      semanticLabel: 'Maskot AI Geo (${condition.heroTitle})',
    );

    return AnimatedContainer(
      duration: duration,
      curve: TerraMotion.curveOut,
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.08),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        shape: BoxShape.circle,
        border: Border.all(
          color: showStatusTint
              ? accent.withValues(alpha: 0.45)
              : palette.line,
          width: 1.2,
        ),
      ),
      child: duration == Duration.zero
          ? image
          : AnimatedSwitcher(
              duration: duration,
              switchInCurve: TerraMotion.curveOut,
              switchOutCurve: TerraMotion.curveIn,
              child: image,
            ),
    );
  }
}
