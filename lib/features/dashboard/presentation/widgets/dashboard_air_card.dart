import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_view_state.dart';
import 'dashboard_card.dart';

/// Suhu dan kelembapan udara terkini dari sensor DHT22.
class DashboardAirCard extends StatelessWidget {
  const DashboardAirCard({super.key, required this.state});

  final DashboardViewState state;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final condition = state.condition;
    final telemetry = state.telemetry;
    final valueColor = condition.isLive
        ? palette.textPrimary
        : palette.textSecondary;

    return Opacity(
      opacity: condition.isLive ? 1.0 : 0.72,
      child: DashboardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DashboardSectionHeader(
              icon: Icons.thermostat_rounded,
              title: 'Kondisi Udara',
              badge: SensorLabels.air,
              color: condition.isLive ? colors.airAccent : colors.stale,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: colors.cardInner,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _AirMetricTile(
                      label: 'Suhu',
                      value: formatTemperature(telemetry?.airTemp),
                      valueColor: valueColor,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _AirMetricTile(
                      label: 'Kelembapan udara',
                      value: formatRelativeHumidity(telemetry?.airHumidity),
                      valueColor: valueColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AirMetricTile extends StatelessWidget {
  const _AirMetricTile({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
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
            value,
            maxLines: 1,
            style: TextStyle(
              fontSize: 22,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
