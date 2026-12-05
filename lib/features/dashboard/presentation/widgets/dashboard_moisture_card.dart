import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_view_state.dart';
import '../dashboard_style.dart';
import 'dashboard_card.dart';

/// Kelembapan tanah terkini dari sensor Soil v1.2.
class DashboardMoistureCard extends StatelessWidget {
  const DashboardMoistureCard({super.key, required this.state});

  final DashboardViewState state;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final condition = state.condition;
    final colors = palette.dashboard;
    final valueColor = condition.isLive
        ? condition.textColor(palette)
        : palette.textSecondary;

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeader(
            icon: Icons.water_drop_outlined,
            title: 'Kelembapan Tanah',
            badge: SensorLabels.moisture,
            color: condition.isLive ? colors.chartMoisture : colors.stale,
          ),
          const SizedBox(height: 12),
          Text(
            formatPercent(state.telemetry?.moisture),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 30,
              height: 1,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            condition.isLive
                ? 'Kelembapan tanah terkini (Soil v1.2)'
                : 'Kelembapan tanah terakhir (Soil v1.2)',
            style: TextStyle(
              fontSize: 11,
              height: 1.3,
              color: palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
