import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';

/// Kartu dasar Dashboard dengan latar, garis, dan bayangan sesuai tema.
class DashboardCard extends StatelessWidget {
  const DashboardCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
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
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.cardBorder),
        boxShadow: palette.brightness == Brightness.dark
            ? null
            : [
                BoxShadow(
                  color: colors.cardShadow,
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Judul bagian dengan ikon dan badge opsional.
class DashboardSectionHeader extends StatelessWidget {
  const DashboardSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.badge,
    this.color,
    this.leadingIcon,
  });

  final IconData icon;
  final String title;
  final String? badge;
  final Color? color;
  final Widget? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final accent = color ?? palette.accent;

    return Row(
      children: [
        DashboardIconBadge(
          icon: icon,
          color: accent,
          child: leadingIcon,
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
            ),
          ),
        ),
        if (badge != null) ...[
          const SizedBox(width: 8),
          DashboardSmallBadge(label: badge!),
        ],
      ],
    );
  }
}

/// Kotak ikon kecil dengan latar lembut.
class DashboardIconBadge extends StatelessWidget {
  const DashboardIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.background,
    this.size = 36,
    this.iconSize = 19,
    this.radius = 11,
    this.child,
  });

  final IconData icon;
  final Color color;
  final Color? background;
  final double size;
  final double iconSize;
  final double radius;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: child ?? Icon(icon, size: iconSize, color: color),
    );
  }
}

/// Badge kecil di kanan judul bagian.
class DashboardSmallBadge extends StatelessWidget {
  const DashboardSmallBadge({super.key, required this.label, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: palette.dashboard.cardInner,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.dashboard.cardBorder),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10.5,
          height: 1,
          fontWeight: FontWeight.w600,
          color: color ?? palette.textMuted,
        ),
      ),
    );
  }
}

/// Garis putus-putus untuk hero dan grafik kosong.
class DashedRoundedBorderPainter extends CustomPainter {
  const DashedRoundedBorderPainter({
    required this.color,
    this.radius = 24,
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
