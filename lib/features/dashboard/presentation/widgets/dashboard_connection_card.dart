import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../../../core/widgets/terra_skeleton.dart';
import '../../domain/realtime_telemetry.dart';
import 'dashboard_card.dart';

/// Ringkasan status sambungan saat node menunggu pembacaan pertama atau saat
/// sensor melaporkan gangguan perangkat keras.
class DashboardConnectionCard extends StatelessWidget {
  const DashboardConnectionCard({super.key, this.telemetry});

  final RealtimeTelemetry? telemetry;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final isFault = telemetry?.isSensorFault ?? false;
    final hasTilt = telemetry?.roll != null || telemetry?.pitch != null;
    final hasVibration = telemetry?.vibrationGrams != null;
    final hasMoisture = telemetry?.moisture != null;
    final hasAir =
        telemetry?.airTemp != null || telemetry?.airHumidity != null;

    (String, Color) sensorState(bool hasReading) {
      if (hasReading) {
        return ('Terbaca', colors.ledGreen);
      }
      if (isFault) {
        return ('Gangguan', palette.dangerText);
      }
      return ('Belum ada data', palette.textMuted);
    }

    final tiltState = sensorState(hasTilt);
    final vibState = sensorState(hasVibration);
    final soilState = sensorState(hasMoisture);
    final airState = sensorState(hasAir);

    final card = DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeader(
            icon: isFault ? Icons.sensors_off_rounded : Icons.wifi_rounded,
            title: 'Status Koneksi',
            badge: isFault ? 'Gangguan' : 'Sinkronisasi',
            color: isFault ? palette.danger : null,
            badgeColor: isFault ? palette.dangerText : null,
          ),
          const SizedBox(height: 12),
          if (!isFault) ...[
            const Row(
              children: [
                Expanded(
                  child: TerraSkeletonBox(height: 6, borderRadius: 999),
                ),
                SizedBox(width: 10),
                TerraSkeletonBox(width: 56, height: 6, borderRadius: 999),
              ],
            ),
            const SizedBox(height: 14),
          ],
          _ConnectionRow(
            label: 'Firebase RTDB',
            value: 'Terhubung',
            color: colors.ledGreen,
          ),
          Divider(height: 16, thickness: 1, color: palette.line),
          _ConnectionRow(
            label: 'Node ESP32',
            value: isFault ? 'Terhubung' : 'Menunggu',
            color: isFault ? colors.ledGreen : colors.ledYellow,
          ),
          Divider(height: 16, thickness: 1, color: palette.line),
          _ConnectionRow(
            label: '${SensorLabels.tilt} (kemiringan)',
            value: tiltState.$1,
            color: tiltState.$2,
          ),
          Divider(height: 16, thickness: 1, color: palette.line),
          _ConnectionRow(
            label: '${SensorLabels.vibration} (getaran)',
            value: vibState.$1,
            color: vibState.$2,
          ),
          Divider(height: 16, thickness: 1, color: palette.line),
          _ConnectionRow(
            label: '${SensorLabels.moisture} (kadar air)',
            value: soilState.$1,
            color: soilState.$2,
          ),
          Divider(height: 16, thickness: 1, color: palette.line),
          _ConnectionRow(
            label: '${SensorLabels.air} (suhu & udara)',
            value: airState.$1,
            color: airState.$2,
          ),
        ],
      ),
    );

    return isFault ? card : TerraShimmerScope(child: card);
  }
}

class _ConnectionRow extends StatelessWidget {
  const _ConnectionRow({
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

    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TerraTypography.caption(palette.textSecondary, size: 12.5),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          maxLines: 1,
          style: TerraTypography.monoLabel(
            color,
            size: 11,
            weight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
