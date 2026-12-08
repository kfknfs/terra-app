import 'package:flutter/material.dart';

import '../../../../core/motion/terra_motion.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../dashboard/domain/dashboard_condition.dart';
import '../../../dashboard/presentation/dashboard_style.dart';

/// Avatar maskot Geo yang ekspresi dan cahayanya mengikuti status lereng.
///
/// Aset PNG di-render dengan `BoxFit.contain` di dalam wadah kotak membulat
/// agar cincin halo di atas kepala Geo tidak terpotong oleh clipping lingkaran.
class GeoMascotAvatar extends StatelessWidget {
  const GeoMascotAvatar({
    super.key,
    required this.condition,
    this.isSensorFault = false,
    this.size = 44,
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
    final colors = palette.dashboard;
    final accent = isSensorFault ? palette.warning : condition.accent(palette);
    final assetPath = assetFor(condition, isSensorFault: isSensorFault);
    final duration = TerraMotion.duration(context, TerraMotion.medium);
    final radius = (size * 0.30).clamp(8.0, 16.0).toDouble();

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
      padding: EdgeInsets.all(size * 0.06),
      decoration: BoxDecoration(
        color: showStatusTint
            ? accent.withValues(alpha: 0.10)
            : colors.cardInner,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: showStatusTint
              ? accent.withValues(alpha: 0.24)
              : colors.cardBorder,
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
