import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/number_format.dart';
import '../../../dashboard/domain/terra_status.dart';
import '../../../dashboard/presentation/widgets/dashboard_card.dart';
import '../../domain/history_entry.dart';

/// Kartu satu catatan perubahan status mengikuti frame Figma `Riwayat.pdf`.
class HistoryEntryCard extends StatelessWidget {
  const HistoryEntryCard({
    super.key,
    required this.entry,
    this.isLatest = false,
  });

  final HistoryEntry entry;
  final bool isLatest;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final (accent, statusText, statusSoft) = _statusColors(
      palette,
      entry.statusBaru,
    );

    final timestamp = entry.timestampDate;
    final secondaryTime = isLatest ? 'Terbaru' : formatDateShortId(timestamp);

    return Semantics(
      container: true,
      child: DashboardCard(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        formatClock(timestamp),
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          secondaryTime,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.1,
                            fontWeight: isLatest
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isLatest
                                ? palette.accent
                                : palette.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4.5,
                  ),
                  decoration: BoxDecoration(
                    color: statusSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: accent.withValues(alpha: 0.20)),
                  ),
                  child: Text(
                    entry.statusBaru.label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: statusText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              entry.transitionLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                height: 1.3,
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: palette.dashboard.cardInner,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _MetricColumn(
                      label: 'Roll',
                      value: formatAngle(entry.roll),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricColumn(
                      label: 'Pitch',
                      value: formatAngle(entry.pitch),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricColumn(
                      label: 'Lembap',
                      value: formatPercent(entry.moisture),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricColumn(
                      label: 'Getar',
                      value: formatGram(entry.vibrationGrams),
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

  (Color, Color, Color) _statusColors(
    TerraPalette palette,
    TerraStatus status,
  ) {
    return switch (status) {
      TerraStatus.aman => (
        palette.safe,
        palette.safeText,
        palette.dashboard.safeSoft,
      ),
      TerraStatus.waspada => (
        palette.warning,
        palette.warningText,
        palette.dashboard.warningSoft,
      ),
      TerraStatus.bahaya => (
        palette.danger,
        palette.dangerText,
        palette.dashboard.dangerSoft,
      ),
    };
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({required this.label, required this.value});

  final String label;
  final String value;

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
            fontSize: 10.5,
            height: 1.2,
            fontWeight: FontWeight.w500,
            color: palette.textMuted,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.15,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
