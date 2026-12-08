import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_view_state.dart';
import '../../domain/realtime_telemetry.dart';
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
    final soilZone = state.telemetry?.soilZone;
    final valueColor = condition.isLive
        ? condition.textColor(palette)
        : palette.textSecondary;

    return Opacity(
      opacity: condition.isLive ? 1.0 : 0.72,
      child: DashboardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DashboardSectionHeader(
              icon: Icons.water_drop_outlined,
              title: 'Sensor Kelembapan Tanah',
              badge: SensorLabels.moisture,
              color: condition.isLive ? colors.chartMoisture : colors.stale,
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: colors.cardInner,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          condition.isLive
                              ? 'Kadar air tanah'
                              : 'Kadar air tanah terakhir',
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
                            formatPercent(state.telemetry?.moisture),
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 22,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                              color: valueColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (soilZone != null) ...[
                    const SizedBox(width: 10),
                    Flexible(child: _SoilZonePill(zone: soilZone)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoilZonePill extends StatelessWidget {
  const _SoilZonePill({required this.zone});

  final TerraSoilZone zone;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final isDark = palette.brightness == Brightness.dark;

    final (textColor, surface, borderColor) = switch (zone) {
      TerraSoilZone.basah => (
        isDark ? palette.warning : TerraPalette.light.warningText,
        colors.warningSoft,
        palette.warning.withValues(alpha: 0.35),
      ),
      TerraSoilZone.lembap => (
        isDark ? colors.chartMoisture : const Color(0xFF0F766E),
        colors.chipSurface,
        colors.chipBorder,
      ),
      TerraSoilZone.kering => (
        palette.textMuted,
        colors.chipSurface,
        colors.chipBorder,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        'Zona: ${zone.label}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          height: 1.1,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
