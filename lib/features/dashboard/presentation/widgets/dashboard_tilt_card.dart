import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_view_state.dart';
import '../dashboard_style.dart';
import 'dashboard_card.dart';

/// Nilai rata-rata dan nilai per sensor kemiringan.
class DashboardTiltCard extends StatelessWidget {
  const DashboardTiltCard({super.key, required this.state});

  final DashboardViewState state;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final condition = state.condition;
    final telemetry = state.telemetry;
    final valueColor = condition.isLive
        ? condition.textColor(palette)
        : palette.textSecondary;

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeader(
            icon: Icons.change_history_rounded,
            title: 'Sensor Kemiringan',
            badge: SensorLabels.tilt,
            color: palette.accent,
          ),
          const SizedBox(height: 12),
          Text(
            'Roll: miring kiri–kanan. Pitch: miring depan–belakang. Nilai '
            'utama adalah rata-rata dua sensor; nilai tiap sensor ada di '
            'bawah.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          _SensorRow(
            name: SensorLabels.mpu,
            value:
                '${formatAngle(telemetry?.mpuRoll)} · '
                '${formatAngle(telemetry?.mpuPitch)}',
            valueColor: valueColor,
          ),
          const SizedBox(height: 12),
          _SensorRow(
            name: SensorLabels.adxl,
            value:
                '${formatAngle(telemetry?.adxlRoll)} · '
                '${formatAngle(telemetry?.adxlPitch)}',
            valueColor: valueColor,
          ),
        ],
      ),
    );
  }
}

class _SensorRow extends StatelessWidget {
  const _SensorRow({
    required this.name,
    required this.value,
    required this.valueColor,
  });

  final String name;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Roll · Pitch',
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.2,
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              height: 1.1,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}
