import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../domain/dashboard_view_state.dart';
import 'dashboard_card.dart';
import 'dashboard_trend_chart.dart';
import 'terra_slope_clinometer.dart';

/// Kartu seismograf 5 menit berskala terpisah tanpa duplikasi kartu angka
/// ringkasan di atas grafik.
class DashboardTrendCard extends StatelessWidget {
  const DashboardTrendCard({super.key, required this.state});

  final DashboardViewState state;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final points = state.trend;

    return DashboardCard(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DashboardSectionHeader(
            icon: Icons.show_chart_rounded,
            title: 'Tren 5 Menit',
            badge: 'Skala terpisah',
          ),
          const SizedBox(height: 12),
          if (state.condition.isWaiting || points.length < 2)
            _EmptyTrend(palette: palette)
          else
            DashboardTrendChart(
              points: points,
              windowEnd: state.serverNow,
              isLive: state.condition.isLive,
              dangerTiltThreshold: TerraSlopeClinometer.activeDangerThreshold(
                state.telemetry?.soilZone,
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyTrend extends StatelessWidget {
  const _EmptyTrend({required this.palette});

  final TerraPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        children: [
          Icon(Icons.show_chart_rounded, size: 26, color: palette.textMuted),
          const SizedBox(height: 8),
          Text(
            'Belum ada data tren',
            style: TerraTypography.bodyStrong(palette.textSecondary, size: 13.5),
          ),
          const SizedBox(height: 4),
          Text(
            'Grafik mulai tergambar setelah node mengirim minimal 2 pembacaan.',
            textAlign: TextAlign.center,
            style: TerraTypography.caption(palette.textMuted, size: 12),
          ),
        ],
      ),
    );
  }
}
