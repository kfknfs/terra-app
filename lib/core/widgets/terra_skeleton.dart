import 'package:flutter/material.dart';

import '../theme/terra_palette.dart';

/// Pengontrol shimmer tunggal (`InheritedNotifier`) agar seluruh kotak skeleton
/// dalam satu subtree berbagi tepat 1 ticker dan langsung berhenti saat
/// pengurangan gerak OS aktif.
class TerraShimmerScope extends StatefulWidget {
  const TerraShimmerScope({super.key, required this.child});

  final Widget child;

  static Animation<double>? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_TerraShimmerInherited>()
        ?.notifier;
  }

  @override
  State<TerraShimmerScope> createState() => _TerraShimmerScopeState();
}

class _TerraShimmerScopeState extends State<TerraShimmerScope>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _TerraShimmerInherited(
      notifier: _controller,
      child: widget.child,
    );
  }
}

class _TerraShimmerInherited extends InheritedNotifier<AnimationController> {
  const _TerraShimmerInherited({
    required super.notifier,
    required super.child,
  });
}

/// Kotak placeholder shimmer ringan yang otomatis memakai ticker milik
/// [TerraShimmerScope] terdekat (atau tampil statis bila di luar scope).
class TerraSkeletonBox extends StatelessWidget {
  const TerraSkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 8,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final dark = palette.brightness == Brightness.dark;
    final base = palette.surfaceAlt;
    final highlight = Color.alphaBlend(
      (dark ? Colors.white : palette.textPrimary).withValues(
        alpha: dark ? 0.07 : 0.06,
      ),
      base,
    );
    final radius = BorderRadius.circular(borderRadius);
    final sharedAnimation = TerraShimmerScope.maybeOf(context);
    final disable = MediaQuery.disableAnimationsOf(context);

    if (sharedAnimation == null || disable) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: base, borderRadius: radius),
      );
    }

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: sharedAnimation,
        builder: (_, _) {
          final slide = -1.2 + 2.4 * sharedAnimation.value;
          return Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment(slide - 0.8, 0),
                end: Alignment(slide + 0.8, 0),
                colors: [base, highlight, base],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Placeholder shimmer daftar riwayat dengan 1 ticker bersama (`TerraShimmerScope`).
class TerraHistorySkeletonList extends StatelessWidget {
  const TerraHistorySkeletonList({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return TerraShimmerScope(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.line),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: palette.line),
              const _HistorySkeletonRow(),
            ],
          ],
        ),
      ),
    );
  }
}

class _HistorySkeletonRow extends StatelessWidget {
  const _HistorySkeletonRow();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerraSkeletonBox(width: 82, height: 14, borderRadius: 4),
              SizedBox(width: 8),
              TerraSkeletonBox(width: 56, height: 12, borderRadius: 4),
              Spacer(),
              TerraSkeletonBox(width: 72, height: 22, borderRadius: 6),
            ],
          ),
          SizedBox(height: 10),
          TerraSkeletonBox(width: 148, height: 12, borderRadius: 4),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: TerraSkeletonBox(height: 30, borderRadius: 6)),
              SizedBox(width: 10),
              Expanded(child: TerraSkeletonBox(height: 30, borderRadius: 6)),
              SizedBox(width: 10),
              Expanded(child: TerraSkeletonBox(height: 30, borderRadius: 6)),
              SizedBox(width: 10),
              Expanded(child: TerraSkeletonBox(height: 30, borderRadius: 6)),
            ],
          ),
        ],
      ),
    );
  }
}
