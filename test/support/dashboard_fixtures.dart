import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';

/// Waktu acuan tetap agar usia data dapat diuji tanpa bergantung jam mesin.
final dashboardTestNow = DateTime(2026, 11, 20, 14, 32, 7);

/// Pembacaan contoh yang konsisten dengan angka pada frame Figma.
RealtimeTelemetry telemetryFor(TerraStatus status, {DateTime? at}) {
  final timestamp = (at ?? dashboardTestNow).millisecondsSinceEpoch;

  final (
    roll,
    pitch,
    moisture,
    vibration,
    mpuRoll,
    mpuPitch,
    adxlRoll,
    adxlPitch,
  ) = switch (status) {
    TerraStatus.aman => (-2.3, 12.6, 45.2, 0.02, -2.1, 12.4, -2.5, 12.8),
    TerraStatus.waspada => (8.4, 21.7, 62.5, 0.18, 8.2, 21.5, 8.6, 21.9),
    TerraStatus.bahaya => (14.2, 34.8, 83.1, 0.46, 14.0, 34.6, 14.4, 35.0),
  };

  return RealtimeTelemetry(
    status: status,
    roll: roll,
    pitch: pitch,
    moisture: moisture,
    soilRawAdc: (380 + moisture * 3).round(),
    vibration: vibration,
    vibrationDelta: vibration,
    airTemp: 28.4,
    airHumidity: 65.0,
    ledBlue: status == TerraStatus.aman ? 1 : 0,
    ledYellow: status == TerraStatus.waspada ? 1 : 0,
    ledRed: status == TerraStatus.bahaya ? 1 : 0,
    buzzerActive: status == TerraStatus.aman ? 0 : 1,
    timestamp: timestamp,
    mpuRoll: mpuRoll,
    mpuPitch: mpuPitch,
    adxlRoll: adxlRoll,
    adxlPitch: adxlPitch,
  );
}
