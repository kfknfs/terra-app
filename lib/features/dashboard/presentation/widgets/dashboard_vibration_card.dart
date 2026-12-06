import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_view_state.dart';
import '../dashboard_style.dart';
import 'dashboard_card.dart';

/// Intensitas getaran terkini dari ADXL345.
class DashboardVibrationCard extends StatelessWidget {
  const DashboardVibrationCard({super.key, required this.state});

  final DashboardViewState state;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final condition = state.condition;
    final accent = condition.textColor(palette);
    final colors = palette.dashboard;

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeader(
            icon: Icons.vibration_rounded,
            title: 'Sensor Getaran',
            badge: SensorLabels.vibration,
            color: colors.chartVibration,
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: colors.cardInner,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Intensitas getaran',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.25,
                    color: palette.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatGram(state.telemetry?.vibrationGrams),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 22,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: accent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
