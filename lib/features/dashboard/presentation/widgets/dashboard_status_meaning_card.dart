import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../domain/dashboard_condition.dart';
import '../../domain/terra_status.dart';
import '../dashboard_style.dart';
import 'dashboard_card.dart';

/// Panduan ringkas tiga tingkat status lereng, ditampilkan di modal bottom
/// sheet lewat tombol info `(i)` pada Hero agar layar utama tetap bersih.
class DashboardStatusMeaningCard extends StatelessWidget {
  const DashboardStatusMeaningCard({
    super.key,
    required this.activeStatus,
    this.framed = true,
  });

  final TerraStatus? activeStatus;
  final bool framed;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const DashboardSectionHeader(
          icon: Icons.info_outline_rounded,
          title: 'Arti Status',
        ),
        const SizedBox(height: 12),
        _StatusGuideRow(
          status: TerraStatus.aman,
          description: 'Lereng dalam kondisi stabil.',
          active: activeStatus == TerraStatus.aman,
        ),
        Divider(height: 16, thickness: 1, color: palette.line),
        _StatusGuideRow(
          status: TerraStatus.waspada,
          description:
              'Ada tanda perubahan pada lereng. Pantau dan siap evakuasi.',
          active: activeStatus == TerraStatus.waspada,
        ),
        Divider(height: 16, thickness: 1, color: palette.line),
        _StatusGuideRow(
          status: TerraStatus.bahaya,
          description: 'Kondisi berbahaya. Segera jauhi area lereng.',
          active: activeStatus == TerraStatus.bahaya,
        ),
      ],
    );

    return framed ? DashboardCard(child: content) : content;
  }
}

class _StatusGuideRow extends StatelessWidget {
  const _StatusGuideRow({
    required this.status,
    required this.description,
    required this.active,
  });

  final TerraStatus status;
  final String description;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final condition = switch (status) {
      TerraStatus.aman => DashboardCondition.aman,
      TerraStatus.waspada => DashboardCondition.waspada,
      TerraStatus.bahaya => DashboardCondition.bahaya,
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 3,
          height: 36,
          decoration: BoxDecoration(
            color: condition.accent(palette),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    status.label,
                    style: TerraTypography.monoLabel(
                      condition.textColor(palette),
                      size: 12,
                      weight: FontWeight.w700,
                    ),
                  ),
                  if (active) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: condition.solidBadgeBg(palette),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Saat ini',
                        style: TerraTypography.monoLabel(
                          condition.solidBadgeFg(palette),
                          size: 10,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: TerraTypography.body(palette.textSecondary, size: 12.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
