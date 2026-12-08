import 'package:flutter/material.dart';

import '../../features/dashboard/presentation/widgets/dashboard_card.dart';
import '../theme/terra_palette.dart';

/// Kotak shimmer ringan dengan satu ticker yang berhenti otomatis saat
/// pengurangan gerak OS aktif.
class TerraSkeletonBox extends StatefulWidget {
  const TerraSkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 10,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  State<TerraSkeletonBox> createState() => _TerraSkeletonBoxState();
}

class _TerraSkeletonBoxState extends State<TerraSkeletonBox>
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
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final dark = palette.brightness == Brightness.dark;
    final base = colors.surfaceMuted;
    final highlight = Color.alphaBlend(
      (dark ? Colors.white : palette.accent).withValues(
        alpha: dark ? 0.08 : 0.10,
      ),
      base,
    );
    final radius = BorderRadius.circular(widget.borderRadius);

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final disable = MediaQuery.disableAnimationsOf(context);
          final t = disable ? 0.5 : _controller.value;
          final slide = -1.2 + 2.4 * t;
          return Container(
            width: widget.width,
            height: widget.height,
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

/// Placeholder shimmer 3 kartu riwayat saat data Firebase belum masuk.
class TerraHistorySkeletonList extends StatelessWidget {
  const TerraHistorySkeletonList({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          const _HistorySkeletonCard(),
        ],
      ],
    );
  }
}

class _HistorySkeletonCard extends StatelessWidget {
  const _HistorySkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const DashboardCard(
      padding: EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerraSkeletonBox(width: 84, height: 15, borderRadius: 6),
              SizedBox(width: 8),
              TerraSkeletonBox(width: 58, height: 12, borderRadius: 6),
              Spacer(),
              TerraSkeletonBox(width: 68, height: 22, borderRadius: 999),
            ],
          ),
          SizedBox(height: 10),
          TerraSkeletonBox(width: 156, height: 12, borderRadius: 6),
          SizedBox(height: 12),
          TerraSkeletonBox(height: 46, borderRadius: 14),
        ],
      ),
    );
  }
}
