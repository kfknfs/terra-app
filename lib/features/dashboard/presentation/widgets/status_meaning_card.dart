import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../data/models/node_status.dart';

/// Kartu penjelasan tiga level status bahaya tanpa angka ambang batas.
class StatusMeaningCard extends StatelessWidget {
  const StatusMeaningCard({super.key, required this.activeStatus});

  final NodeStatus? activeStatus;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Arti Status',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _StatusMeaningRow(
            status: NodeStatus.aman,
            accent: palette.safe,
            textColor: palette.safeText,
            isActive: activeStatus == NodeStatus.aman,
          ),
          Divider(height: 20, color: palette.line),
          _StatusMeaningRow(
            status: NodeStatus.waspada,
            accent: palette.warning,
            textColor: palette.warningText,
            isActive: activeStatus == NodeStatus.waspada,
          ),
          Divider(height: 20, color: palette.line),
          _StatusMeaningRow(
            status: NodeStatus.bahaya,
            accent: palette.danger,
            textColor: palette.dangerText,
            isActive: activeStatus == NodeStatus.bahaya,
          ),
        ],
      ),
    );
  }
}

class _StatusMeaningRow extends StatelessWidget {
  const _StatusMeaningRow({
    required this.status,
    required this.accent,
    required this.textColor,
    required this.isActive,
  });

  final NodeStatus status;
  final Color accent;
  final Color textColor;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    status.label,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                  if (isActive) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.16 : 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Saat ini',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 3),
              Text(
                status.artiSingkat,
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
