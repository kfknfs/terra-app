import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../../../core/utils/number_format.dart';
import '../../../dashboard/domain/terra_status.dart';
import '../../domain/history_entry.dart';

/// Baris log kejadian stratigrafi dengan tulang tepi kiri penanda tingkat
/// status dan kolom angka JetBrains Mono tanpa kotak berlapis.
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
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: palette.line),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Tulang status di sisi kiri membawa informasi semantik tingkat bahaya.
                Container(width: 3.5, color: accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              formatClock(timestamp),
                              maxLines: 1,
                              style: TerraTypography.monoBody(
                                palette.textPrimary,
                                size: 13.5,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                secondaryTime,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TerraTypography.monoLabel(
                                  isLatest
                                      ? palette.textPrimary
                                      : palette.textMuted,
                                  size: 11,
                                  weight: isLatest
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: statusSoft,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.30),
                                ),
                              ),
                              child: Text(
                                entry.statusBaru.label,
                                maxLines: 1,
                                style: TerraTypography.monoLabel(
                                  statusText,
                                  size: 10.5,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          entry.transitionLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TerraTypography.caption(
                            palette.textSecondary,
                            size: 12,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Divider(height: 1, thickness: 1, color: palette.line),
                        const SizedBox(height: 9),
                        Row(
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
                                label: 'Kadar Air',
                                value: formatPercent(entry.moisture),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _MetricColumn(
                                label: 'Getaran',
                                value: formatGram(entry.vibrationGrams),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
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
          style: TerraTypography.caption(palette.textMuted, size: 11),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TerraTypography.monoBody(
            palette.textPrimary,
            size: 12.5,
            weight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
