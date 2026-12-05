import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/config/sensor_labels.dart';
import '../../../core/config/threshold_config.dart';
import 'terra_status.dart';

/// Warna LED aktuator yang dilaporkan node.
enum TerraLed { hijau, kuning, merah, mati }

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
    this.moisture,
    this.soilRawAdc,
    this.vibration,
    this.vibrationDelta,
    this.airTemp,
    this.airHumidity,
    this.ledBlue,
    this.ledYellow,
    this.ledRed,
    this.buzzerActive,
    this.timestamp,
    this.mpuRoll,
    this.mpuPitch,
    this.adxlRoll,
    this.adxlPitch,
  });

  final TerraStatus? status;
  final double? roll;
  final double? pitch;
  final double? moisture;
  final int? soilRawAdc;

  /// Field lama bertipe 0/1, atau intensitas g pada firmware terbaru.
  final double? vibration;

  /// Intensitas getaran (g) dari ADXL345. Diprioritaskan untuk tampilan.
  final double? vibrationDelta;

  final double? airTemp;
  final double? airHumidity;
  final int? ledBlue;
  final int? ledYellow;
  final int? ledRed;
  final int? buzzerActive;

  /// Epoch milidetik dari server RTDB.
  final int? timestamp;

  /// Field opsional untuk monitoring per sensor (Catatan Developer).
  final double? mpuRoll;
  final double? mpuPitch;
  final double? adxlRoll;
  final double? adxlPitch;

  /// Membaca map dari Firebase secara defensif.
  factory RealtimeTelemetry.fromMap(Map<Object?, Object?> map) {
    return RealtimeTelemetry(
      status: TerraStatus.parse(map['status']),
      roll: _asDouble(map['roll']),
      pitch: _asDouble(map['pitch']),
      moisture: _asDouble(map['moisture']),
      soilRawAdc: _asInt(map['soil_raw_adc']),
      vibration: _asDouble(map['vibration']),
      vibrationDelta: _asDouble(map['vibration_delta']),
      airTemp: _asDouble(map['air_temp']),
      airHumidity: _asDouble(map['air_humidity']),
      ledBlue: _asFlag(map['led_blue']),
      ledYellow: _asFlag(map['led_yellow']),
      ledRed: _asFlag(map['led_red']),
      buzzerActive: _asFlag(map['buzzer_active']),
      timestamp: _asInt(map['timestamp']),
      mpuRoll: _asDouble(map['mpu_roll']),
      mpuPitch: _asDouble(map['mpu_pitch']),
      adxlRoll: _asDouble(map['adxl_roll']),
      adxlPitch: _asDouble(map['adxl_pitch']),
    );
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
    final raw = vibration;
    if (raw == null) {
      return null;
    }
    if (raw == 0 || raw == 1) {
      return 0;
    }
    return raw;
  }

  bool get vibrationDetected {
    final raw = vibration;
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
      return TerraLed.hijau;
    }
    if (ledRed == null && ledYellow == null && ledBlue == null) {
      return null;
    }
    return TerraLed.mati;
  }

  String? get ledLabel {
    return switch (ledState) {
      TerraLed.hijau => SensorLabels.ledAman,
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

  /// Map untuk pengujian dan data mock.
  Map<String, Object?> toMap() {
    return {
      'status': status?.label,
      'roll': roll,
      'pitch': pitch,
      'moisture': moisture,
      'soil_raw_adc': soilRawAdc,
      'vibration': vibration,
      'vibration_delta': vibrationDelta,
      'air_temp': airTemp,
      'air_humidity': airHumidity,
      'led_blue': ledBlue,
      'led_yellow': ledYellow,
      'led_red': ledRed,
      'buzzer_active': buzzerActive,
      'timestamp': timestamp,
      'mpu_roll': mpuRoll,
      'mpu_pitch': mpuPitch,
      'adxl_roll': adxlRoll,
      'adxl_pitch': adxlPitch,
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
