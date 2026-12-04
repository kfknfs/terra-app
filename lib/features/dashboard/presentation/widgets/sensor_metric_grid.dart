import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/models/reading.dart';

/// Grid 2x2 nilai sensor utama: Roll, Pitch, Kelembapan, dan Getaran.
class SensorMetricGrid extends StatelessWidget {
  const SensorMetricGrid({super.key, required this.reading});

  final Reading? reading;

  @override
  Widget build(BuildContext context) {
    final waiting = reading == null || reading?.status == null;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Roll',
                value: formatSudut(reading?.roll),
                subtitle: waiting ? 'MENUNGGU' : SensorLabels.kemiringan,
                icon: Icons.screen_rotation_alt_rounded,
                muted: waiting,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                label: 'Pitch',
                value: formatSudut(reading?.pitch),
                subtitle: waiting ? 'MENUNGGU' : SensorLabels.kemiringan,
                icon: Icons.swap_vert_rounded,
                muted: waiting,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Kelembapan',
                value: formatPersen(reading?.moisture),
                subtitle: waiting ? 'MENUNGGU' : SensorLabels.kelembapanTanah,
                icon: Icons.water_drop_outlined,
                muted: waiting,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                label: 'Getaran',
                value: formatGetaran(reading),
                subtitle: waiting ? 'MENUNGGU' : SensorLabels.getaran,
                icon: Icons.vibration_rounded,
                muted: waiting,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.muted,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(icon, size: 16, color: palette.textMuted),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: muted ? palette.textMuted : palette.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w700,
                height: 1.1,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
