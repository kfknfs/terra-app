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
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.cardInner,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                DashboardIconBadge(
                  icon: Icons.vibration_rounded,
                  color: accent,
                  size: 44,
                  iconSize: 22,
                  radius: 14,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatGram(state.telemetry?.vibrationGrams),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 23,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: accent,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Intensitas getaran terkini (ADXL345)',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.3,
                          color: palette.textMuted,
                        ),
                      ),
                    ],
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
