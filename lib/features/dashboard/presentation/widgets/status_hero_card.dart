import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../data/models/node_status.dart';
import '../../../../data/models/reading.dart';

/// Kartu hero utama "KETERANGAN BAHAYA".
///
/// Status selalu dibedakan dengan ikon, teks besar, dan warna semantik.
/// Ketika pembacaan belum tersedia atau status tidak valid, kartu menampilkan
/// "MENUNGGU DATA" dan tidak pernah menampilkan "AMAN".
class StatusHeroCard extends StatelessWidget {
  const StatusHeroCard({
    super.key,
    required this.reading,
    required this.isMockMode,
  });

  final Reading? reading;
  final bool isMockMode;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final status = reading?.status;

    if (reading == null || status == null) {
      return _buildWaitingCard(palette);
    }

    final (accent, textColor, icon) = switch (status) {
      NodeStatus.aman => (
        palette.safe,
        palette.safeText,
        Icons.check_circle_outline_rounded,
      ),
      NodeStatus.waspada => (
        palette.warning,
        palette.warningText,
        Icons.warning_amber_rounded,
      ),
      NodeStatus.bahaya => (
        palette.danger,
        palette.dangerText,
        Icons.error_outline_rounded,
      ),
    };

    final ledText = SensorLabels.ledLabel(
      ledBlue: reading!.ledBlue,
      ledYellow: reading!.ledYellow,
      ledRed: reading!.ledRed,
    );
    final buzzerText = SensorLabels.buzzerLabel(
      buzzerActive: reading!.buzzerActive,
      status: status,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark
            ? Color.alphaBlend(accent.withValues(alpha: 0.12), palette.surface)
            : Color.alphaBlend(accent.withValues(alpha: 0.08), palette.surface),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.36 : 0.30),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'KETERANGAN BAHAYA',
                      style: TextStyle(
                        color: palette.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      status.label,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        height: 1.05,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 28, color: textColor),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            status.deskripsiHero,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HardwareChip(
                icon: Icons.lightbulb_outline_rounded,
                label: ledText,
                accentColor: textColor,
              ),
              _HardwareChip(
                icon: reading!.buzzerActive
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                label: buzzerText,
                accentColor: reading!.buzzerActive
                    ? textColor
                    : palette.textSecondary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWaitingCard(TerraPalette palette) {
    final sourceLabel = isMockMode ? 'Sumber: Mode Mock' : 'Firebase RTDB';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.line, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'KETERANGAN BAHAYA',
                      style: TextStyle(
                        color: palette.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'MENUNGGU DATA',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: palette.surfaceAlt,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.sensors_outlined,
                  size: 26,
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Menghubungkan ke sumber data dan menunggu pembacaan sensor pertama dari node.',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HardwareChip(
                icon: Icons.cloud_queue_rounded,
                label: sourceLabel,
                accentColor: palette.textSecondary,
              ),
              _HardwareChip(
                icon: Icons.hourglass_top_rounded,
                label: 'Node: menunggu',
                accentColor: palette.textMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HardwareChip extends StatelessWidget {
  const _HardwareChip({
    required this.icon,
    required this.label,
    required this.accentColor,
  });

  final IconData icon;
  final String label;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: accentColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
