import 'dart:io' show Platform;

import 'package:flutter/material.dart';

import '../../../../core/motion/terra_motion.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../dashboard/domain/dashboard_condition.dart';

/// Avatar maskot Geo tanpa bingkai lingkaran, opsional dengan bayangan melayang.
class GeoMascotAvatar extends StatelessWidget {
  const GeoMascotAvatar({
    super.key,
    required this.condition,
    this.isSensorFault = false,
    this.size = 40,
    this.showStatusTint = true,
    this.showFloatingShadow = false,
    this.hoverFraction = 0,
    this.animated = true,
    this.floatingScaleBlend,
    this.assetOverride,
  });

  final DashboardCondition condition;
  final bool isSensorFault;
  final double size;
  final bool showStatusTint;
  final bool showFloatingShadow;

  /// Posisi napas vertikal dalam rentang [-1, 1] untuk membesarkan/mengecilkan bayangan.
  final double hoverFraction;

  /// Aktifkan klip WebP animasi di perangkat nyata (fallback PNG statis di test/reduce motion).
  final bool animated;

  /// Campuran [0..1] antara ukuran biasa (header/bubble) dan skala headroom
  /// melayang untuk `geo_aman.webp`, agar transisi dock <-> header mulus tanpa loncat.
  final double? floatingScaleBlend;

  /// Jalur aset khusus (mis. Animated WebP transparan dari Kling) bila tersedia.
  final String? assetOverride;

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

  /// Jalur aset WebP animasi transparan per kondisi pada perangkat nyata.
  static String animatedAssetFor(
    DashboardCondition condition, {
    bool isSensorFault = false,
  }) {
    if (isSensorFault) {
      return 'assets/animations/geo_waspada.webp';
    }
    return switch (condition) {
      DashboardCondition.aman => 'assets/animations/geo_aman.webp',
      DashboardCondition.waspada => 'assets/animations/geo_waspada.webp',
      DashboardCondition.bahaya => 'assets/animations/geo_bahaya.webp',
      DashboardCondition.menungguData ||
      DashboardCondition.dataUsang ||
      DashboardCondition.koneksiTerputus => 'assets/animations/geo_idle.webp',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = TerraPalette.of(context).brightness == Brightness.dark;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final tickerEnabled = TickerMode.valuesOf(context).enabled;
    final isTest = Platform.environment.containsKey('FLUTTER_TEST');
    final useAnimated = animated && !disableAnim && tickerEnabled && !isTest;
    final assetPath = assetOverride ??
        (useAnimated
            ? animatedAssetFor(condition, isSensorFault: isSensorFault)
            : assetFor(condition, isSensorFault: isSensorFault));
    final isAnimatedWebp = assetPath.toLowerCase().endsWith('.webp');
    final isAmanLoop = assetPath == 'assets/animations/geo_aman.webp';
    final blend = (floatingScaleBlend ?? (showFloatingShadow ? 1.0 : 0.0))
        .clamp(0.0, 1.0);
    final scaleAmanHeadroom = isAmanLoop && blend > 0.001;
    final renderSize =
        scaleAmanHeadroom ? size * (1.0 + 0.429 * blend) : size;
    final duration = TerraMotion.duration(context, TerraMotion.medium);

    final cacheSize = (size * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(48, 256);

    final image = Image.asset(
      assetPath,
      key: ValueKey<String>(assetPath),
      width: renderSize,
      height: renderSize,
      fit: BoxFit.contain,
      cacheWidth: isAnimatedWebp ? null : cacheSize,
      cacheHeight: isAnimatedWebp ? null : cacheSize,
      gaplessPlayback: true,
      filterQuality: FilterQuality.high,
      semanticLabel: 'Maskot AI Geo (${condition.heroTitle})',
    );

    final body = duration == Duration.zero || isAnimatedWebp
        ? image
        : AnimatedSwitcher(
            duration: duration,
            switchInCurve: TerraMotion.curveOut,
            switchOutCurve: TerraMotion.curveIn,
            child: image,
          );

    final shapedBody = scaleAmanHeadroom
        ? OverflowBox(
            maxWidth: renderSize,
            maxHeight: renderSize,
            alignment: Alignment(0, 0.42 * blend),
            child: SizedBox(width: renderSize, height: renderSize, child: body),
          )
        : SizedBox(width: size, height: size, child: body);

    if (!showFloatingShadow) {
      return SizedBox(width: size, height: size, child: shapedBody);
    }

    final factor = hoverFraction.clamp(-1.0, 1.0);
    final shadowWidth = size * (0.50 + factor * 0.06);
    final shadowHeight = size * 0.14;
    final intensity = 1.0 + factor * 0.22;
    final shadowBase = isDark
        ? Colors.black.withValues(alpha: (0.44 * intensity).clamp(0.18, 0.56))
        : const Color(0xFF0F172A)
            .withValues(alpha: (0.22 * intensity).clamp(0.10, 0.30));

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            bottom: -size * 0.10,
            child: IgnorePointer(
              child: Container(
                width: shadowWidth,
                height: shadowHeight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: RadialGradient(
                    colors: [shadowBase, shadowBase.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          ),
          shapedBody,
        ],
      ),
    );
  }
}
