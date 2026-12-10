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
/// Menyatukan 4 pembacaan utama (`Roll`, `Pitch`, `Kadar Air`, `Getaran`),
/// baris sensor lingkungan `DHT22` (`Suhu Udara` & `Kelembapan Udara`) beserta
/// penjelasan kondisi lingkungan, serta diagnostik ADXL345 (`Sudut 3D`,
/// `Median 2 dtk`) dalam satu pelat instrumen yang rapi.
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
    final airTemp = waiting ? null : telemetry?.airTemp;
    final airHumidity = waiting ? null : telemetry?.airHumidity;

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
                    label: 'Kadar Air',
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
          Divider(height: 1, thickness: 1, color: palette.line),
          _AirEnvironmentSection(
            airTemp: airTemp,
            airHumidity: airHumidity,
            waiting: waiting,
            isLive: isLive,
            isSensorFault: telemetry?.isSensorFault ?? false,
            valueColor: valueColor,
            suffix: suffix,
            tilt3d: waiting ? null : telemetry?.tilt3d,
            tiltMed2s: waiting ? null : telemetry?.tiltMed2s,
          ),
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
    this.sensorTag,
    required this.value,
    required this.valueColor,
    required this.progress,
    required this.barColor,
    this.meta,
    this.metaColor,
  });

  final String label;
  final String? sensorTag;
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
              if (sensorTag != null) ...[
                const SizedBox(width: 4),
                Text(
                  sensorTag!,
                  maxLines: 1,
                  style: TerraTypography.monoLabel(
                    palette.textMuted,
                    size: 9.5,
                    weight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TerraTypography.monoValue(valueColor, size: 21),
            ),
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

/// Baris ke-3 terintegrasi untuk sensor lingkungan DHT22 (`Suhu Udara` dan
/// `Kelembapan Udara`) ukuran penuh, lengkap dengan penjelasan kondisi udara
/// terhadap risiko hujan/lereng serta diagnostik ADXL345 (`Sudut 3D`/`Median 2 dtk`).
class _AirEnvironmentSection extends StatelessWidget {
  const _AirEnvironmentSection({
    required this.airTemp,
    required this.airHumidity,
    required this.waiting,
    required this.isLive,
    required this.isSensorFault,
    required this.valueColor,
    required this.suffix,
    required this.tilt3d,
    required this.tiltMed2s,
  });

  final double? airTemp;
  final double? airHumidity;
  final bool waiting;
  final bool isLive;
  final bool isSensorFault;
  final Color valueColor;
  final String? suffix;
  final double? tilt3d;
  final double? tiltMed2s;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final hasAirReading = !waiting && (airTemp != null || airHumidity != null);
    final highHumidity = airHumidity != null && airHumidity! >= 80.0;
    final tempProgress = airTemp == null
        ? 0.0
        : ((airTemp! - 15.0) / 30.0).clamp(0.0, 1.0);
    final humProgress = airHumidity == null
        ? 0.0
        : (airHumidity! / 100.0).clamp(0.0, 1.0);

    final (String badgeText, Color badgeFg, Color badgeBg) = _airStatusBadge(
      palette: palette,
      hasAirReading: hasAirReading,
      isLive: isLive,
      airHumidity: airHumidity,
      airTemp: airTemp,
    );

    final tempMeta = waiting
        ? 'MENUNGGU'
        : (!isLive
              ? 'TERAKHIR'
              : (airTemp == null ? 'BELUM TERBACA' : _tempLabel(airTemp!)));
    final humMeta = waiting
        ? 'MENUNGGU'
        : (!isLive
              ? 'TERAKHIR'
              : (airHumidity == null
                    ? 'BELUM TERBACA'
                    : _humidityLabel(airHumidity!)));

    final hasTiltDiag = tilt3d != null || tiltMed2s != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
          color: palette.surfaceAlt,
          child: Row(
            children: [
              Icon(
                Icons.thermostat_outlined,
                size: 15,
                color: palette.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Udara ${SensorLabels.air}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TerraTypography.bodyStrong(
                    palette.textPrimary,
                    size: 12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  badgeText,
                  maxLines: 1,
                  style: TerraTypography.monoLabel(
                    badgeFg,
                    size: 10,
                    weight: FontWeight.w700,
                  ),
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
                  label: 'Suhu Udara',
                  value: waiting ? '-' : formatTemperature(airTemp),
                  valueColor: valueColor,
                  progress: tempProgress,
                  barColor: !isLive || airTemp == null
                      ? palette.textMuted
                      : (airTemp! >= 33.0 ? palette.warning : colors.airAccent),
                  meta: tempMeta,
                  metaColor: isLive && airTemp != null && airTemp! >= 33.0
                      ? palette.warningText
                      : palette.textMuted,
                ),
              ),
              VerticalDivider(width: 1, thickness: 1, color: palette.line),
              Expanded(
                child: _InstrumentCell(
                  label: 'Kelembapan Udara',
                  value: waiting ? '-' : formatRelativeHumidity(airHumidity),
                  valueColor: valueColor,
                  progress: humProgress,
                  barColor: !isLive || airHumidity == null
                      ? palette.textMuted
                      : (highHumidity ? palette.warning : colors.chartMoisture),
                  meta: humMeta,
                  metaColor: isLive && highHumidity
                      ? palette.warningText
                      : palette.textMuted,
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, thickness: 1, color: palette.line),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 9, 14, 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _airExplanation(
                  waiting: waiting,
                  isSensorFault: isSensorFault,
                  airTemp: airTemp,
                  airHumidity: airHumidity,
                ),
                style: TerraTypography.caption(
                  palette.textSecondary,
                  size: 11.5,
                  height: 1.4,
                ),
              ),
              if (hasTiltDiag) ...[
                const SizedBox(height: 7),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    if (tilt3d != null)
                      Text(
                        'Sudut 3D: ${formatAngle(tilt3d)}',
                        style: TerraTypography.monoLabel(
                          palette.textMuted,
                          size: 10.5,
                          weight: FontWeight.w500,
                        ),
                      ),
                    if (tiltMed2s != null)
                      Text(
                        'Median 2 dtk: ${formatAngle(tiltMed2s)}',
                        style: TerraTypography.monoLabel(
                          palette.textMuted,
                          size: 10.5,
                          weight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  (String, Color, Color) _airStatusBadge({
    required TerraPalette palette,
    required bool hasAirReading,
    required bool isLive,
    required double? airHumidity,
    required double? airTemp,
  }) {
    final colors = palette.dashboard;
    if (!hasAirReading) {
      return ('Menunggu', palette.textMuted, palette.surface);
    }
    if (!isLive) {
      return ('Data Terakhir', palette.textSecondary, palette.surface);
    }
    if (airHumidity != null && airHumidity >= 80.0) {
      return ('Lembap Tinggi', palette.warningText, colors.warningSoft);
    }
    if (airTemp != null && airTemp >= 33.0) {
      return ('Cukup Panas', palette.warningText, colors.warningSoft);
    }
    return ('Normal', palette.safeText, colors.safeSoft);
  }

  String _tempLabel(double temp) {
    if (temp < 22.0) {
      return 'Sejuk';
    }
    if (temp <= 31.0) {
      return 'Normal';
    }
    if (temp <= 34.0) {
      return 'Hangat';
    }
    return 'Panas';
  }

  String _humidityLabel(double rh) {
    if (rh < 45.0) {
      return 'Kering';
    }
    if (rh < 70.0) {
      return 'Nyaman';
    }
    if (rh < 80.0) {
      return 'Cukup Lembap';
    }
    return 'Sangat Lembap';
  }

  String _airExplanation({
    required bool waiting,
    required bool isSensorFault,
    required double? airTemp,
    required double? airHumidity,
  }) {
    if (waiting || (airTemp == null && airHumidity == null)) {
      if (isSensorFault) {
        return 'Sensor lingkungan DHT22 menunggu pembacaan stabil untuk '
            'memantau suhu dan kelembapan udara di sekitar lereng.';
      }
      return 'Sensor DHT22 memantau suhu dan kelembapan udara sekitar lereng '
          'untuk membantu mendeteksi tanda hujan.';
    }
    if (airHumidity != null && airHumidity >= 80.0) {
      return 'Udara sangat lembap, menandakan potensi hujan atau kabut tinggi '
          'yang dapat meningkatkan kadar air tanah lereng.';
    }
    if (airHumidity != null && airHumidity >= 70.0) {
      return 'Kelembapan udara cukup tinggi; tetap pantau perubahan hujan dan '
          'kadar air tanah di area lereng.';
    }
    if (airTemp != null && airTemp >= 33.0) {
      return 'Suhu udara hangat dan cenderung kering; kondisi lingkungan '
          'sekitar lereng tidak menunjukkan tanda hujan.';
    }
    return 'Suhu dan kelembapan udara terpantau normal tanpa indikasi hujan '
        'tinggi di sekitar lereng.';
  }
}
