import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/widgets/terra_skeleton.dart';
import 'dashboard_card.dart';

/// Ringkasan status sambungan saat node belum mengirim data.
class DashboardConnectionCard extends StatelessWidget {
  const DashboardConnectionCard({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeader(
            icon: Icons.wifi_rounded,
            title: 'Status Koneksi',
            color: palette.accent,
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Expanded(child: TerraSkeletonBox(height: 8, borderRadius: 999)),
              SizedBox(width: 10),
              TerraSkeletonBox(width: 64, height: 8, borderRadius: 999),
            ],
          ),
          const SizedBox(height: 12),
          _ConnectionRow(
            label: 'Firebase RTDB',
            value: 'Terhubung',
            color: colors.ledGreen,
          ),
          const SizedBox(height: 10),
          _ConnectionRow(
            label: 'Node ESP32',
            value: 'Menunggu',
            color: colors.ledYellow,
          ),
          const SizedBox(height: 10),
          _ConnectionRow(
            label: '${SensorLabels.tilt} (kemiringan)',
            value: 'Belum ada data',
            color: palette.textMuted,
          ),
          const SizedBox(height: 10),
          _ConnectionRow(
            label: '${SensorLabels.vibration} (getaran)',
            value: 'Belum ada data',
            color: palette.textMuted,
          ),
          const SizedBox(height: 10),
          _ConnectionRow(
            label: '${SensorLabels.moisture} (kelembapan)',
            value: 'Belum ada data',
            color: palette.textMuted,
          ),
        ],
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
          width: 7,
          height: 7,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              height: 1.2,
              color: palette.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          maxLines: 1,
          style: TextStyle(
            fontSize: 11,
            height: 1.2,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
