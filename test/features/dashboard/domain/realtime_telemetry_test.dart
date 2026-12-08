import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/config/sensor_labels.dart';
import 'package:terra/core/theme/terra_palette.dart';
import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/presentation/dashboard_style.dart';

void main() {
  group('RealtimeTelemetry.fromMap', () {
    test('menerima angka int maupun double sesuai kontrak final RTDB', () {
      final telemetry = RealtimeTelemetry.fromMap({
        'status': 'AMAN',
        'roll': -2,
        'pitch': 12.6,
        'moisture': 45,
        'soil_raw_adc': 515,
        'vibration_delta': 0.02,
        'air_temp': 28.4,
        'air_humidity': 71,
        'led_blue': 1,
        'led_yellow': 0,
        'led_red': 0,
        'buzzer_active': 0,
        'timestamp': 1700000000000,
      });

      expect(telemetry.status, TerraStatus.aman);
      expect(telemetry.roll, -2.0);
      expect(telemetry.pitch, 12.6);
      expect(telemetry.moisture, 45.0);
      expect(telemetry.soilRawAdc, 515);
      expect(telemetry.vibrationDelta, 0.02);
      expect(telemetry.vibrationGrams, 0.02);
      expect(telemetry.airTemp, 28.4);
      expect(telemetry.airHumidity, 71.0);
      expect(telemetry.hasReading, isTrue);
    });

    test('field DHT22 air_temp dan air_humidity dibaca serta diserialisasi sementara field MPU diabaikan', () {
      final telemetry = RealtimeTelemetry.fromMap({
        'status': 'AMAN',
        'roll': -2.3,
        'pitch': 12.6,
        'air_temp': 28,
        'air_humidity': 65.5,
        'mpu_roll': -2.1,
        'mpu_pitch': 12.4,
        'adxl_roll': -2.5,
        'adxl_pitch': 12.8,
        'timestamp': 1700000000000,
      });

      final serialized = telemetry.toMap();
      expect(telemetry.status, TerraStatus.aman);
      expect(telemetry.roll, -2.3);
      expect(telemetry.pitch, 12.6);
      expect(telemetry.airTemp, 28.0);
      expect(telemetry.airHumidity, 65.5);
      expect(serialized['air_temp'], 28.0);
      expect(serialized['air_humidity'], 65.5);
      expect(serialized.containsKey('mpu_roll'), isFalse);
      expect(serialized.containsKey('adxl_roll'), isFalse);
      expect(serialized.containsKey('vibration'), isFalse);
    });

    test('field hilang, null, dan nilai tak hingga tidak membuat crash', () {
      final telemetry = RealtimeTelemetry.fromMap({
        'status': 'AMAN',
        'roll': null,
        'pitch': double.nan,
        'moisture': double.infinity,
        'timestamp': 1700000000000,
      });

      expect(telemetry.roll, isNull);
      expect(telemetry.pitch, isNull);
      expect(telemetry.moisture, isNull);
      expect(telemetry.effectiveTilt, isNull);
      expect(telemetry.vibrationGrams, isNull);
      expect(telemetry.hasReading, isTrue);
    });

    test('status tak dikenal dan timestamp nol dianggap belum ada data', () {
      final telemetry = RealtimeTelemetry.fromMap({
        'status': 'TIDAK_DIKENAL',
        'timestamp': 0,
      });

      expect(telemetry.status, isNull);
      expect(telemetry.timestampDate, isNull);
      expect(telemetry.hasReading, isFalse);
    });

    test('membaca string angka dari Firebase', () {
      final telemetry = RealtimeTelemetry.fromMap({
        'status': 'waspada',
        'roll': '-2.5',
        'pitch': '21.7',
        'timestamp': '1700000000000',
      });

      expect(telemetry.status, TerraStatus.waspada);
      expect(telemetry.roll, -2.5);
      expect(telemetry.pitch, 21.7);
      expect(telemetry.timestamp, 1700000000000);
    });
  });

  group('nilai turunan', () {
    test('effectiveTilt memakai nilai absolut terbesar', () {
      final telemetry = RealtimeTelemetry.fromMap({
        'roll': -14.2,
        'pitch': 34.8,
        'timestamp': 1,
      });

      expect(telemetry.effectiveTilt, 34.8);
    });

    test('vibration_delta diutamakan, flag lama 0/1 tanpa intensitas', () {
      final delta = RealtimeTelemetry.fromMap({
        'vibration': 1,
        'vibration_delta': 0.18,
        'timestamp': 1,
      });
      expect(delta.vibrationGrams, 0.18);
      expect(delta.vibrationDetected, isTrue);

      final flagOnly = RealtimeTelemetry.fromMap({
        'vibration': 1,
        'timestamp': 1,
      });
      expect(flagOnly.vibrationGrams, 0.0);
      expect(flagOnly.vibrationDetected, isTrue);

      final grams = RealtimeTelemetry.fromMap({
        'vibration': 0.46,
        'timestamp': 1,
      });
      expect(grams.vibrationGrams, 0.46);
    });

    test('LED memilih merah, kuning, biru, lalu mati', () {
      expect(
        RealtimeTelemetry.fromMap({'led_red': 1, 'led_yellow': 1}).ledState,
        TerraLed.merah,
      );
      expect(
        RealtimeTelemetry.fromMap({'led_yellow': 1, 'led_blue': 1}).ledState,
        TerraLed.kuning,
      );
      expect(
        RealtimeTelemetry.fromMap({'led_blue': 1}).ledState,
        TerraLed.biru,
      );
      expect(
        RealtimeTelemetry.fromMap({'led_blue': 0, 'led_yellow': 0}).ledState,
        TerraLed.mati,
      );
      expect(RealtimeTelemetry.fromMap({}).ledState, isNull);
    });

    test('label LED dan buzzer mengikuti status', () {
      final waspada = RealtimeTelemetry.fromMap({
        'status': 'WASPADA',
        'buzzer_active': 1,
      });
      expect(waspada.buzzerLabel, 'Buzzer: Beep 1x/detik');

      final bahaya = RealtimeTelemetry.fromMap({
        'status': 'BAHAYA',
        'buzzer_active': 1,
      });
      expect(bahaya.buzzerLabel, 'Buzzer: Kontinu');

      final aman = RealtimeTelemetry.fromMap({
        'status': 'AMAN',
        'led_blue': 1,
        'buzzer_active': 0,
      });
      expect(aman.buzzerLabel, 'Buzzer: Mati');
      expect(aman.ledLabel, 'LED Biru');
      expect(SensorLabels.tilt, 'ADXL345');
      expect(SensorLabels.vibration, 'ADXL345');
      expect(SensorLabels.air, 'DHT22');
      expect(
        dashboardLedColor(TerraPalette.dark, TerraLed.biru),
        TerraPalette.dark.accent,
      );
      expect(
        dashboardLedColor(TerraPalette.light, TerraLed.biru),
        TerraPalette.light.accent,
      );
    });
  });

  test('toMap dapat dibaca kembali oleh fromMap termasuk field ESP32 ML baru', () {
    final asli = RealtimeTelemetry(
      status: TerraStatus.bahaya,
      roll: 14.2,
      pitch: 34.8,
      tilt3d: 18.4,
      tiltMed2s: 17.9,
      moisture: 83.1,
      soilRawAdc: 1340,
      soilZone: TerraSoilZone.basah,
      vibrationDelta: 0.46,
      airTemp: 27.8,
      airHumidity: 86.0,
      ledBlue: 0,
      ledYellow: 0,
      ledRed: 1,
      buzzerActive: 1,
      sensorFault: false,
      timestamp: 1700000000000,
    );

    final salinan = RealtimeTelemetry.fromMap(asli.toMap());

    expect(salinan.status, asli.status);
    expect(salinan.roll, asli.roll);
    expect(salinan.pitch, asli.pitch);
    expect(salinan.tilt3d, asli.tilt3d);
    expect(salinan.tiltMed2s, asli.tiltMed2s);
    expect(salinan.moisture, asli.moisture);
    expect(salinan.soilRawAdc, asli.soilRawAdc);
    expect(salinan.soilZone, asli.soilZone);
    expect(salinan.vibrationDelta, asli.vibrationDelta);
    expect(salinan.airTemp, asli.airTemp);
    expect(salinan.airHumidity, asli.airHumidity);
    expect(salinan.ledRed, asli.ledRed);
    expect(salinan.buzzerActive, asli.buzzerActive);
    expect(salinan.sensorFault, isFalse);
    expect(salinan.isSensorFault, isFalse);
    expect(salinan.timestamp, asli.timestamp);
  });

  group('kontrak baru ESP32 produksi & ML 8 Des 2026', () {
    test('membaca tilt_3d, tilt_med_2s, soil_zone, dan sensor_fault secara defensif', () {
      final telemetry = RealtimeTelemetry.fromMap({
        'status': 'WASPADA',
        'roll': 4.2,
        'pitch': 7.5,
        'tilt_3d': 8.6,
        'tilt_med_2s': '8.4',
        'moisture': 48.2,
        'soil_raw_adc': 2508,
        'soil_zone': ' lembap ',
        'sensor_fault': false,
        'timestamp': 1700000000000,
      });

      expect(telemetry.status, TerraStatus.waspada);
      expect(telemetry.tilt3d, 8.6);
      expect(telemetry.tiltMed2s, 8.4);
      expect(telemetry.soilZone, TerraSoilZone.lembap);
      expect(telemetry.sensorFault, isFalse);
      expect(telemetry.isSensorFault, isFalse);

      expect(TerraSoilZone.parse('BASAH'), TerraSoilZone.basah);
      expect(TerraSoilZone.parse('kering'), TerraSoilZone.kering);
      expect(TerraSoilZone.parse('TIDAK_VALID'), isNull);
    });

    test('status FAULT dan sensor_fault true ditangani aman tanpa crash maupun dianggap AMAN', () {
      final faultTelemetry = RealtimeTelemetry.fromMap({
        'status': 'FAULT',
        'sensor_fault': true,
        'timestamp': 1700000000000,
      });

      expect(faultTelemetry.status, isNull);
      expect(faultTelemetry.hasReading, isFalse);
      expect(faultTelemetry.isFaultStatus, isTrue);
      expect(faultTelemetry.sensorFault, isTrue);
      expect(faultTelemetry.isSensorFault, isTrue);

      final stringBoolTelemetry = RealtimeTelemetry.fromMap({
        'status': 'AMAN',
        'sensor_fault': 'true',
        'timestamp': 1700000000000,
      });
      expect(stringBoolTelemetry.status, TerraStatus.aman);
      expect(stringBoolTelemetry.isFaultStatus, isFalse);
      expect(stringBoolTelemetry.sensorFault, isTrue);
      expect(stringBoolTelemetry.isSensorFault, isTrue);
    });

    test('payload lama tanpa field ESP32 baru tetap backward-compatible', () {
      final legacy = RealtimeTelemetry.fromMap({
        'status': 'AMAN',
        'roll': -2.3,
        'pitch': 12.6,
        'moisture': 45.2,
        'timestamp': 1700000000000,
      });

      expect(legacy.status, TerraStatus.aman);
      expect(legacy.hasReading, isTrue);
      expect(legacy.tilt3d, isNull);
      expect(legacy.tiltMed2s, isNull);
      expect(legacy.soilZone, isNull);
      expect(legacy.sensorFault, isNull);
      expect(legacy.isFaultStatus, isFalse);
      expect(legacy.isSensorFault, isFalse);
    });
  });
}
