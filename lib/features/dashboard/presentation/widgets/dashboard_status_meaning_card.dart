import 'package:flutter/material.dart';

import '../../../../core/motion/terra_motion.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../domain/dashboard_condition.dart';
import '../../domain/terra_status.dart';
import '../dashboard_style.dart';
import 'dashboard_card.dart';

/// Penjelasan tiga status dan penanda status yang sedang aktif.
class DashboardStatusMeaningCard extends StatelessWidget {
  const DashboardStatusMeaningCard({super.key, required this.activeStatus});

  final TerraStatus? activeStatus;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeader(
            icon: Icons.info_outline_rounded,
            title: 'Arti Status',
            color: palette.accent,
          ),
          const SizedBox(height: 12),
          _StatusRow(
            status: TerraStatus.aman,
            description: 'Lereng dalam kondisi stabil.',
            active: activeStatus == TerraStatus.aman,
          ),
          const SizedBox(height: 8),
          _StatusRow(
            status: TerraStatus.waspada,
            description:
                'Ada tanda perubahan pada lereng. Pantau dan siap evakuasi.',
            active: activeStatus == TerraStatus.waspada,
          ),
          const SizedBox(height: 8),
          _StatusRow(
            status: TerraStatus.bahaya,
            description: 'Kondisi berbahaya. Segera jauhi area lereng.',
            active: activeStatus == TerraStatus.bahaya,
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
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
    final accent = condition.accent(palette);
    final soft = condition.soft(palette);
    final duration = TerraMotion.duration(context, TerraMotion.tab);
    final opticalDy = condition == DashboardCondition.waspada ? -1.0 : 0.0;

    return AnimatedContainer(
      duration: duration,
      curve: TerraMotion.curveOut,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: active
            ? soft
            : palette.dashboard.cardInner.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active
              ? accent.withValues(alpha: 0.45)
              : palette.dashboard.cardBorder,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3.5,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(width: 10),
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: (1 + opticalDy).clamp(0.0, 4.0)),
                child: Icon(condition.icon, size: 17, color: accent),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          status.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            color: accent,
                          ),
                        ),
                      ),
                      if (active) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Saat ini',
                            style: TextStyle(
                              fontSize: 9.5,
                              height: 1.1,
                              fontWeight: FontWeight.w700,
                              color: palette.brightness == Brightness.dark
                                  ? palette.background
                                  : Theme.of(context).colorScheme.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.35,
                      color: palette.textSecondary,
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
