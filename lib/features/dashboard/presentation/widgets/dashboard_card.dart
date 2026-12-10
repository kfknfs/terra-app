import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';

/// Pelat instrumen dasar TERRA bertepi hairline `1 px` dengan radius `16 px`.
class DashboardCard extends StatelessWidget {
  const DashboardCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.cardBorder),
        boxShadow: palette.brightness == Brightness.dark
            ? null
            : [
                BoxShadow(
                  color: colors.cardShadow,
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Header bagian instrumen bersih tanpa kotak ikon berwarna (`icon squircle`).
class DashboardSectionHeader extends StatelessWidget {
  const DashboardSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.badge,
    this.color,
    this.badgeColor,
    this.leadingIcon,
  });

  final IconData icon;
  final String title;
  final String? badge;
  final Color? color;
  final Color? badgeColor;
  final Widget? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final iconColor = color ?? palette.textMuted;

    return Row(
      children: [
        leadingIcon ?? Icon(icon, size: 17, color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TerraTypography.section(palette.textPrimary, size: 15),
          ),
        ),
        if (badge != null) ...[
          const SizedBox(width: 8),
          Text(
            badge!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TerraTypography.monoLabel(
              badgeColor ?? palette.textMuted,
              size: 11,
              weight: badgeColor != null ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

/// Garis putus-putus untuk status non-live.
class DashedRoundedBorderPainter extends CustomPainter {
  const DashedRoundedBorderPainter({
    required this.color,
    this.radius = 16,
    this.dash = 6,
    this.gap = 4,
    this.strokeWidth = 1.2,
  });

  final Color color;
  final double radius;
  final double dash;
  final double gap;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      math.max(0, size.width - strokeWidth),
      math.max(0, size.height - strokeWidth),
    );
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant DashedRoundedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.dash != dash ||
        oldDelegate.gap != gap ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
