import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/config/sensor_labels.dart';
import '../../../core/config/threshold_config.dart';
import 'terra_status.dart';

/// Warna LED aktuator yang dilaporkan node.
enum TerraLed { biru, kuning, merah, mati }

/// Zona kadar air tanah K-Means 1D yang dilaporkan firmware ESP32.
enum TerraSoilZone {
  kering('KERING', 'Kering'),
  lembap('LEMBAP', 'Lembap'),
  basah('BASAH', 'Basah');

  const TerraSoilZone(this.wireValue, this.label);

  final String wireValue;
  final String label;

  /// Membaca nilai `soil_zone` secara defensif; nilai tak dikenal -> `null`.
  static TerraSoilZone? parse(Object? value) {
    final raw = value?.toString().trim().toUpperCase();
    return switch (raw) {
      'KERING' => TerraSoilZone.kering,
      'LEMBAP' => TerraSoilZone.lembap,
      'BASAH' => TerraSoilZone.basah,
      _ => null,
    };
  }
}

/// Satu pembacaan node `/realtime`.
///
/// Seluruh angka dibaca sebagai `num?` lalu diubah ke `double`, sehingga data
/// Firebase yang datang sebagai int maupun double tidak pernah membuat
/// aplikasi crash. Field yang hilang bernilai `null` dan UI menampilkan "-".
@immutable
class RealtimeTelemetry {
  const RealtimeTelemetry({
    this.status,
    this.roll,
    this.pitch,
    this.tilt3d,
    this.tiltMed2s,
    this.moisture,
    this.soilRawAdc,
    this.soilZone,
    this.vibrationDelta,
    this.airTemp,
    this.airHumidity,
    this.gpsLat,
    this.gpsLng,
    this.gpsSats,
    this.gpsValid,
    this.legacyVibration,
    this.ledBlue,
    this.ledYellow,
    this.ledRed,
    this.buzzerActive,
    this.sensorFault,
    this.isFaultStatus = false,
    this.timestamp,
  });

  final TerraStatus? status;
  final double? roll;
  final double? pitch;

  /// Sudut 3D aktual terhadap vektor gravitasi kalibrasi (`tilt_3d`).
  final double? tilt3d;

  /// Median 2 detik dari 10 sampel kemiringan 3D (`tilt_med_2s`) untuk ML.
  final double? tiltMed2s;
  final double? moisture;
  final int? soilRawAdc;

  /// Zona tanah K-Means 1D dari firmware (`KERING`, `LEMBAP`, `BASAH`).
  final TerraSoilZone? soilZone;

  /// Intensitas getaran (g) dari ADXL345.
  final double? vibrationDelta;

  /// Suhu udara (°C) dan kelembapan udara (% RH) dari sensor DHT22.
  final double? airTemp;
  final double? airHumidity;

  /// Koordinat GPS real-time kiriman ESP32 (`/realtime/gps_lat`, `gps_lng`).
  final double? gpsLat;
  final double? gpsLng;
  final int? gpsSats;
  final bool? gpsValid;

  /// Cadangan read-only untuk field lama `vibration` (0/1 atau g).
  final double? legacyVibration;

  final int? ledBlue;
  final int? ledYellow;
  final int? ledRed;
  final int? buzzerActive;

  /// Penanda gangguan sensor langsung dari payload (`sensor_fault`).
  final bool? sensorFault;

  /// Benar apabila firmware mengirim `"status": "FAULT"`.
  final bool isFaultStatus;

  /// Epoch milidetik dari server RTDB.
  final int? timestamp;

  /// Membaca map dari Firebase secara defensif.
  ///
  /// Field lama atau field tak dikenal (seperti `mpu_roll` / `adxl_roll`)
  /// diabaikan tanpa error.
  factory RealtimeTelemetry.fromMap(Map<Object?, Object?> map) {
    final rawStatus = map['status']?.toString().trim().toUpperCase();
    return RealtimeTelemetry(
      status: TerraStatus.parse(map['status']),
      roll: _asDouble(map['roll']),
      pitch: _asDouble(map['pitch']),
      tilt3d: _asDouble(map['tilt_3d']),
      tiltMed2s: _asDouble(map['tilt_med_2s']),
      moisture: _asDouble(map['moisture']),
      soilRawAdc: _asInt(map['soil_raw_adc']),
      soilZone: TerraSoilZone.parse(map['soil_zone']),
      vibrationDelta: _asDouble(map['vibration_delta']),
      airTemp: _asDouble(map['air_temp']),
      airHumidity: _asDouble(map['air_humidity']),
      gpsLat:
          _asDouble(map['gps_lat']) ??
          _asDouble(map['lat']) ??
          _asDouble(map['latitude']),
      gpsLng:
          _asDouble(map['gps_lng']) ??
          _asDouble(map['lng']) ??
          _asDouble(map['lon']) ??
          _asDouble(map['longitude']),
      gpsSats: _asInt(map['gps_sats']) ?? _asInt(map['satellites']),
      gpsValid: _asBool(map['gps_valid']),
      legacyVibration: _asDouble(map['vibration']),
      ledBlue: _asFlag(map['led_blue']),
      ledYellow: _asFlag(map['led_yellow']),
      ledRed: _asFlag(map['led_red']),
      buzzerActive: _asFlag(map['buzzer_active']),
      sensorFault: _asBool(map['sensor_fault']),
      isFaultStatus: rawStatus == 'FAULT',
      timestamp: _asInt(map['timestamp']),
    );
  }

  /// Apakah node melaporkan kondisi gangguan sensor.
  bool get isSensorFault => (sensorFault ?? false) || isFaultStatus;

  /// Benar apabila ESP32 mengirim koordinat GPS real-time yang sah (bukan 0,0).
  bool get hasValidGps {
    final lat = gpsLat;
    final lng = gpsLng;
    if (lat == null || lng == null || gpsValid == false) {
      return false;
    }
    if (lat.abs() > 90 || lng.abs() > 180) {
      return false;
    }
    return lat != 0 || lng != 0;
  }

  /// Data dianggap valid jika status dikenal dan timestamp menunjukkan
  /// pembacaan nyata. Timestamp null atau 0 berarti node belum membaca.
  bool get hasReading => status != null && timestamp != null && timestamp! > 0;

  DateTime? get timestampDate {
    final value = timestamp;
    if (value == null || value <= 0) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(value);
  }

  /// Sudut efektif untuk bar dan grafik: `max(|roll|, |pitch|)`.
  double? get effectiveTilt {
    final rollAbs = roll?.abs();
    final pitchAbs = pitch?.abs();
    if (rollAbs == null) {
      return pitchAbs;
    }
    if (pitchAbs == null) {
      return rollAbs;
    }
    return math.max(rollAbs, pitchAbs);
  }

  /// Intensitas getaran yang dipakai UI.
  ///
  /// `vibration_delta` diutamakan. Jika hanya ada field lama `vibration`,
  /// nilai 0/1 diperlakukan sebagai flag tanpa intensitas (0 g).
  double? get vibrationGrams {
    final delta = vibrationDelta;
    if (delta != null) {
      return delta;
    }
    final raw = legacyVibration;
    if (raw == null) {
      return null;
    }
    if (raw == 0 || raw == 1) {
      return 0;
    }
    return raw;
  }

  bool get vibrationDetected {
    final raw = legacyVibration;
    if (raw != null && raw != 0) {
      return true;
    }
    return (vibrationDelta ?? 0) > ThresholdConfig.vibrationEventThreshold;
  }

  TerraLed? get ledState {
    if (ledRed == 1) {
      return TerraLed.merah;
    }
    if (ledYellow == 1) {
      return TerraLed.kuning;
    }
    if (ledBlue == 1) {
      return TerraLed.biru;
    }
    if (ledRed == null && ledYellow == null && ledBlue == null) {
      return null;
    }
    return TerraLed.mati;
  }

  String? get ledLabel {
    return switch (ledState) {
      TerraLed.biru => SensorLabels.ledAman,
      TerraLed.kuning => SensorLabels.ledWaspada,
      TerraLed.merah => SensorLabels.ledBahaya,
      TerraLed.mati => SensorLabels.ledMati,
      null => null,
    };
  }

  String? get buzzerLabel {
    final active = buzzerActive;
    if (active == null) {
      return null;
    }
    if (active == 0) {
      return 'Buzzer: Mati';
    }
    return switch (status) {
      TerraStatus.waspada => 'Buzzer: Beep 1x/detik',
      TerraStatus.bahaya => 'Buzzer: Kontinu',
      _ => 'Buzzer: Aktif',
    };
  }

  /// Map sesuai kontrak final `/realtime` untuk pengujian dan data mock.
  Map<String, Object?> toMap() {
    return {
      'status': status?.label,
      'roll': roll,
      'pitch': pitch,
      'tilt_3d': tilt3d,
      'tilt_med_2s': tiltMed2s,
      'moisture': moisture,
      'soil_raw_adc': soilRawAdc,
      'soil_zone': soilZone?.wireValue,
      'vibration_delta': vibrationDelta,
      'air_temp': airTemp,
      'air_humidity': airHumidity,
      if (gpsLat != null) 'gps_lat': gpsLat,
      if (gpsLng != null) 'gps_lng': gpsLng,
      if (gpsSats != null) 'gps_sats': gpsSats,
      if (gpsValid != null) 'gps_valid': gpsValid,
      'led_blue': ledBlue,
      'led_yellow': ledYellow,
      'led_red': ledRed,
      'buzzer_active': buzzerActive,
      'sensor_fault': sensorFault,
      'timestamp': timestamp,
    };
  }
}

double? _asDouble(Object? value) {
  if (value is num) {
    final result = value.toDouble();
    return result.isFinite ? result : null;
  }
  if (value is String) {
    final result = double.tryParse(value.trim());
    return result != null && result.isFinite ? result : null;
  }
  return null;
}

int? _asInt(Object? value) {
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value.trim());
  }
  return null;
}

int? _asFlag(Object? value) {
  if (value is bool) {
    return value ? 1 : 0;
  }
  return _asInt(value);
}

bool? _asBool(Object? value) {
  if (value is bool) {
    return value;
  }
  if (value is num) {
    return value != 0;
  }
  if (value is String) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'true' || normalized == '1') {
      return true;
    }
    if (normalized == 'false' || normalized == '0') {
      return false;
    }
  }
  return null;
}
