import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/config/threshold_config.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_view_state.dart';
import '../../domain/realtime_telemetry.dart';
import 'dashboard_card.dart';

/// Matriks telemetri tunggal berbasis garis hairline 1 px.
///
/// Menyatukan 4 pembacaan utama (`Roll`, `Pitch`, `Kelembapan`, `Getaran`),
/// zona tanah (`soilZone`), diagnostik ADXL345 (`Sudut 3D`, `Median 2 dtk`),
/// serta udara (`DHT22`) dalam satu pelat instrumen tanpa kartu duplikat dan
/// tanpa kotak ikon berwarna.
class DashboardMetricGrid extends StatelessWidget {
  const DashboardMetricGrid({super.key, required this.state});

  final DashboardViewState state;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final condition = state.condition;
    final telemetry = state.telemetry;
    final waiting = condition.isWaiting;
    final isLive = condition.isLive;
    final valueColor = isLive ? palette.textPrimary : palette.textSecondary;

    final rollAbs = waiting ? 0.0 : (telemetry?.roll?.abs() ?? 0.0);
    final pitchAbs = waiting ? 0.0 : (telemetry?.pitch?.abs() ?? 0.0);
    final moistureVal = waiting ? 0.0 : (telemetry?.moisture ?? 0.0);
    final vibVal = waiting ? 0.0 : (telemetry?.vibrationGrams ?? 0.0);
    final soilZone = waiting ? null : telemetry?.soilZone;

    final suffix = waiting
        ? 'MENUNGGU'
        : (!isLive ? 'TERAKHIR' : null);

    return DashboardCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isLive && !waiting)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: palette.surfaceAlt,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(15),
                ),
                border: Border(bottom: BorderSide(color: palette.line)),
              ),
              child: Text(
                'Pembacaan terakhir (bukan data live)',
                style: TerraTypography.monoLabel(
                  palette.textMuted,
                  size: 10.5,
                  weight: FontWeight.w500,
                ),
              ),
            ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _InstrumentCell(
                    label: 'Roll',
                    sensorTag: SensorLabels.tilt,
                    value: waiting ? '-' : formatAngle(telemetry?.roll),
                    valueColor: valueColor,
                    progress: (rollAbs / ThresholdConfig.tiltBahayaNormal).clamp(
                      0.0,
                      1.0,
                    ),
                    barColor: _tiltBarColor(palette, rollAbs, isLive),
                    meta: suffix,
                  ),
                ),
                VerticalDivider(width: 1, thickness: 1, color: palette.line),
                Expanded(
                  child: _InstrumentCell(
                    label: 'Pitch',
                    sensorTag: SensorLabels.tilt,
                    value: waiting ? '-' : formatAngle(telemetry?.pitch),
                    valueColor: valueColor,
                    progress: (pitchAbs / ThresholdConfig.tiltBahayaNormal)
                        .clamp(0.0, 1.0),
                    barColor: _tiltBarColor(palette, pitchAbs, isLive),
                    meta: suffix,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: palette.line),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _InstrumentCell(
                    label: isLive ? 'Kelembapan' : 'Kadar air tanah terakhir',
                    sensorTag: SensorLabels.moisture,
                    value: waiting ? '-' : formatPercent(telemetry?.moisture),
                    valueColor: valueColor,
                    progress: (moistureVal / 100.0).clamp(0.0, 1.0),
                    barColor: isLive
                        ? (soilZone == TerraSoilZone.basah
                              ? palette.warning
                              : colors.chartMoisture)
                        : palette.textMuted,
                    meta: soilZone != null
                        ? 'Zona: ${soilZone.label}'
                        : suffix,
                    metaColor: soilZone == TerraSoilZone.basah
                        ? palette.warningText
                        : palette.textMuted,
                  ),
                ),
                VerticalDivider(width: 1, thickness: 1, color: palette.line),
                Expanded(
                  child: _InstrumentCell(
                    label: 'Getaran',
                    sensorTag: SensorLabels.vibration,
                    value: waiting
                        ? '-'
                        : formatGram(telemetry?.vibrationGrams),
                    valueColor: valueColor,
                    progress: (vibVal / ThresholdConfig.vibrationMax).clamp(
                      0.0,
                      1.0,
                    ),
                    barColor: isLive
                        ? (vibVal >= ThresholdConfig.vibrationEventThreshold
                              ? palette.warning
                              : colors.chartVibration)
                        : palette.textMuted,
                    meta: suffix,
                  ),
                ),
              ],
            ),
          ),
          if (!waiting) ...[
            Divider(height: 1, thickness: 1, color: palette.line),
            _SecondaryTelemetryRow(telemetry: telemetry),
          ],
        ],
      ),
    );
  }

  Color _tiltBarColor(TerraPalette palette, double absDeg, bool isLive) {
    if (!isLive) {
      return palette.textMuted;
    }
    if (absDeg >= ThresholdConfig.tiltBahaya) {
      return palette.danger;
    }
    if (absDeg >= ThresholdConfig.tiltWaspada) {
      return palette.warning;
    }
    return palette.safe;
  }
}

class _InstrumentCell extends StatelessWidget {
  const _InstrumentCell({
    required this.label,
    required this.sensorTag,
    required this.value,
    required this.valueColor,
    required this.progress,
    required this.barColor,
    this.meta,
    this.metaColor,
  });

  final String label;
  final String sensorTag;
  final String value;
  final Color valueColor;
  final double progress;
  final Color barColor;
  final String? meta;
  final Color? metaColor;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TerraTypography.caption(palette.textMuted, size: 11.5),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                sensorTag,
                maxLines: 1,
                style: TerraTypography.monoLabel(
                  palette.textMuted,
                  size: 9.5,
                  weight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TerraTypography.monoValue(valueColor, size: 21),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: palette.surfaceAlt),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress.clamp(0.0, 1.0),
                    child: ColoredBox(color: barColor),
                  ),
                ],
              ),
            ),
          ),
          if (meta != null) ...[
            const SizedBox(height: 6),
            Text(
              meta!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TerraTypography.monoLabel(
                metaColor ?? palette.textMuted,
                size: 10.5,
                weight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Baris ringkas terintegrasi untuk diagnostik ADXL345 (`3D` / `Med 2d`) dan
/// sensor udara `DHT22` tanpa menambah kartu baru.
class _SecondaryTelemetryRow extends StatelessWidget {
  const _SecondaryTelemetryRow({required this.telemetry});

  final RealtimeTelemetry? telemetry;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final hasTiltDiag =
        telemetry?.tilt3d != null || telemetry?.tiltMed2s != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.thermostat_outlined,
                size: 15,
                color: palette.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Udara ${SensorLabels.air}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TerraTypography.caption(palette.textMuted, size: 11.5),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${formatTemperature(telemetry?.airTemp)} · '
                  '${formatRelativeHumidity(telemetry?.airHumidity)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TerraTypography.monoBody(
                    palette.textPrimary,
                    size: 12,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (hasTiltDiag) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                if (telemetry?.tilt3d != null)
                  Text(
                    'Sudut 3D: ${formatAngle(telemetry!.tilt3d)}',
                    style: TerraTypography.monoLabel(
                      palette.textSecondary,
                      size: 10.5,
                      weight: FontWeight.w500,
                    ),
                  ),
                if (telemetry?.tiltMed2s != null)
                  Text(
                    'Median 2 dtk: ${formatAngle(telemetry!.tiltMed2s)}',
                    style: TerraTypography.monoLabel(
                      palette.textSecondary,
                      size: 10.5,
                      weight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
