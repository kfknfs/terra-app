import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_view_state.dart';
import '../dashboard_style.dart';

/// Dua kartu kecil di bawah: latensi dan waktu update terakhir.
class DashboardFooterInfo extends StatelessWidget {
  const DashboardFooterInfo({super.key, required this.state});

  final DashboardViewState state;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final condition = state.condition;
    final accent = condition.accent(palette);
    final latency = condition.isLive ? formatLatency(state.latency) : '-';
    final updated = formatClock(state.displayedUpdatedAt);

    final subLabel = switch (condition) {
      _ when condition.isLive => formatRelative(state.dataAge),
      _ when condition.isStale => formatRelative(state.dataAge),
      _ when condition.isOffline => 'Data tersimpan',
      _ => 'Menunggu data',
    };
    final subColor = switch (condition) {
      _ when condition.isLive => condition.textColor(palette),
      _ when condition.isOffline => palette.textMuted,
      _ when condition.isStale => palette.dashboard.stale,
      _ => palette.dashboard.waiting,
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _FooterCard(
              icon: Icons.bolt_rounded,
              label: 'Latensi',
              value: latency,
              color: accent,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _FooterCard(
              icon: Icons.schedule_rounded,
              label: 'Update terakhir',
              value: updated,
              color: accent,
              subLabel: subLabel,
              subColor: subColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterCard extends StatelessWidget {
  const _FooterCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.subLabel,
    this.subColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final String? subLabel;
  final Color? subColor;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: color.withValues(alpha: 0.20)),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.1,
                    color: palette.textMuted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (subLabel != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subLabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.15,
                      fontWeight: FontWeight.w600,
                      color: subColor ?? palette.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
