import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';

/// Waktu acuan tetap agar usia data dapat diuji tanpa bergantung jam mesin.
final dashboardTestNow = DateTime(2026, 11, 20, 14, 32, 7);

/// Pembacaan contoh yang konsisten dengan kontrak final RTDB dan Figma.
RealtimeTelemetry telemetryFor(TerraStatus status, {DateTime? at}) {
  final timestamp = (at ?? dashboardTestNow).millisecondsSinceEpoch;

  final (roll, pitch, moisture, vibration, airTemp, airHumidity) =
      switch (status) {
        TerraStatus.aman => (-2.3, 12.6, 45.2, 0.02, 28.4, 71.0),
        TerraStatus.waspada => (8.4, 21.7, 62.5, 0.18, 29.1, 78.0),
        TerraStatus.bahaya => (14.2, 34.8, 83.1, 0.46, 27.8, 86.0),
      };

  final (tilt3d, tiltMed2s, soilZone) = switch (status) {
    TerraStatus.aman => (1.2, 1.1, TerraSoilZone.lembap),
    TerraStatus.waspada => (8.6, 8.4, TerraSoilZone.lembap),
    TerraStatus.bahaya => (18.4, 17.9, TerraSoilZone.basah),
  };

  return RealtimeTelemetry(
    status: status,
    roll: roll,
    pitch: pitch,
    tilt3d: tilt3d,
    tiltMed2s: tiltMed2s,
    moisture: moisture,
    soilRawAdc: (4095 - (moisture / 100.0) * (4095 - 800)).round(),
    soilZone: soilZone,
    vibrationDelta: vibration,
    airTemp: airTemp,
    airHumidity: airHumidity,
    ledBlue: status == TerraStatus.aman ? 1 : 0,
    ledYellow: status == TerraStatus.waspada ? 1 : 0,
    ledRed: status == TerraStatus.bahaya ? 1 : 0,
    buzzerActive: status == TerraStatus.aman ? 0 : 1,
    sensorFault: false,
    timestamp: timestamp,
  );
}
