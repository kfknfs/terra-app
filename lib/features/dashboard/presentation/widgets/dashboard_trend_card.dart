import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_view_state.dart';
import 'dashboard_card.dart';
import 'dashboard_trend_chart.dart';

/// Kartu tren lima menit dengan ringkasan nilai terkini.
class DashboardTrendCard extends StatelessWidget {
  const DashboardTrendCard({super.key, required this.state});

  final DashboardViewState state;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final telemetry = state.telemetry;
    final points = state.trend;

    return DashboardCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeader(
            icon: Icons.show_chart_rounded,
            title: 'Trend Terkini',
            badge: '5 menit terakhir',
            color: palette.accent,
          ),
          const SizedBox(height: 14),
          if (state.condition.isWaiting || points.length < 2)
            _EmptyTrend(palette: palette)
          else
            Opacity(
              opacity: state.condition.isLive ? 1.0 : 0.68,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _SummaryChip(
                          label: 'Kemiringan',
                          value: formatAngle(telemetry?.effectiveTilt),
                          color: colors.chartTilt,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SummaryChip(
                          label: 'Kelembapan',
                          value: formatPercent(telemetry?.moisture),
                          color: colors.chartMoisture,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SummaryChip(
                          label: 'Getaran',
                          value: formatGram(telemetry?.vibrationGrams),
                          color: colors.chartVibration,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DashboardTrendChart(
                    points: points,
                    windowEnd: state.serverNow,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Kemiringan (°) dan kelembapan (%) memakai skala yang '
                    'sama (0–100). Getaran memakai sumbu sendiri (g); garis '
                    'menunjukkan nilai puncak per detik.',
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.45,
                      color: palette.textMuted,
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

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      decoration: BoxDecoration(
        color: palette.dashboard.cardInner,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.dashboard.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.1,
                      fontWeight: FontWeight.w600,
                      color: palette.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 16,
                height: 1,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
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
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 30),
      decoration: BoxDecoration(
        color: palette.dashboard.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.dashboard.cardBorder),
      ),
      child: Column(
        children: [
          Icon(Icons.show_chart_rounded, size: 30, color: palette.textMuted),
          const SizedBox(height: 8),
          Text(
            'Belum ada data',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Grafik muncul setelah node mengirim minimal 2 pembacaan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.4,
              color: palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
