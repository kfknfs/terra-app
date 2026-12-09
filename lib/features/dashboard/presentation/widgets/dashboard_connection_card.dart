import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../../../core/widgets/terra_skeleton.dart';
import 'dashboard_card.dart';

/// Ringkasan status sambungan saat node belum mengirim pembacaan pertama.
class DashboardConnectionCard extends StatelessWidget {
  const DashboardConnectionCard({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;

    return TerraShimmerScope(
      child: DashboardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DashboardSectionHeader(
              icon: Icons.wifi_rounded,
              title: 'Status Koneksi',
              badge: 'Sinkronisasi',
            ),
            const SizedBox(height: 12),
            const Row(
              children: [
                Expanded(child: TerraSkeletonBox(height: 6, borderRadius: 999)),
                SizedBox(width: 10),
                TerraSkeletonBox(width: 56, height: 6, borderRadius: 999),
              ],
            ),
            const SizedBox(height: 14),
            _ConnectionRow(
              label: 'Firebase RTDB',
              value: 'Terhubung',
              color: colors.ledGreen,
            ),
            Divider(height: 16, thickness: 1, color: palette.line),
            _ConnectionRow(
              label: 'Node ESP32',
              value: 'Menunggu',
              color: colors.ledYellow,
            ),
            Divider(height: 16, thickness: 1, color: palette.line),
            _ConnectionRow(
              label: '${SensorLabels.tilt} (kemiringan)',
              value: 'Belum ada data',
              color: palette.textMuted,
            ),
            Divider(height: 16, thickness: 1, color: palette.line),
            _ConnectionRow(
              label: '${SensorLabels.vibration} (getaran)',
              value: 'Belum ada data',
              color: palette.textMuted,
            ),
            Divider(height: 16, thickness: 1, color: palette.line),
            _ConnectionRow(
              label: '${SensorLabels.moisture} (kelembapan)',
              value: 'Belum ada data',
              color: palette.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectionRow extends StatelessWidget {
  const _ConnectionRow({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TerraTypography.caption(palette.textSecondary, size: 12.5),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          maxLines: 1,
          style: TerraTypography.monoLabel(
            color,
            size: 11,
            weight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
