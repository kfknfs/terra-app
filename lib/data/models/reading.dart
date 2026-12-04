import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'node_status.dart';

/// Pembacaan sensor real-time dari node `/realtime` di Firebase RTDB.
///
/// Parsing dirancang tahan terhadap data tidak lengkap, perbedaan tipe angka
/// (`int` vs `double`), serta field tambahan yang belum dikenal.
@immutable
class Reading {
  const Reading({
    this.status,
    this.roll,
    this.pitch,
    this.mpuRoll,
    this.mpuPitch,
    this.adxlRoll,
    this.adxlPitch,
    this.moisture,
    this.soilRawAdc,
    this.vibration,
    this.vibrationDelta,
    this.airTemp,
    this.airHumidity,
    this.ledBlue = false,
    this.ledYellow = false,
    this.ledRed = false,
    this.buzzerActive = false,
    this.timestampMs,
  });

  final NodeStatus? status;
  final double? roll;
  final double? pitch;
  final double? mpuRoll;
  final double? mpuPitch;
  final double? adxlRoll;
  final double? adxlPitch;
  final double? moisture;
  final int? soilRawAdc;
  final double? vibration;
  final double? vibrationDelta;
  final double? airTemp;
  final double? airHumidity;
  final bool ledBlue;
  final bool ledYellow;
  final bool ledRed;
  final bool buzzerActive;
  final int? timestampMs;

  /// Sudut kemiringan efektif: `max(|roll|, |pitch|)`.
  double? get sudutEfektif {
    final r = roll?.abs();
    final p = pitch?.abs();
    if (r != null && p != null) {
      return math.max(r, p);
    }
    return r ?? p;
  }

  /// Menandakan apakah terdapat getaran terdeteksi pada pembacaan ini.
  bool get adaGetaran => (vibration ?? 0) != 0 || (vibrationDelta ?? 0) > 0;

  /// Pembacaan dianggap valid jika memiliki status dikenal dan timestamp > 0.
  bool get valid => status != null && timestampMs != null;

  /// Mengurai snapshot mentah dari Firebase RTDB menjadi [Reading].
  ///
  /// Mengembalikan `null` jika [raw] bukan `Map` agar aplikasi tidak crash.
  static Reading? tryParse(Object? raw) {
    if (raw is! Map<Object?, Object?>) {
      return null;
    }

    final rawTimestamp = _asInt(raw['timestamp']);
    final timestampMs = (rawTimestamp != null && rawTimestamp > 0)
        ? rawTimestamp
        : null;

    return Reading(
      status: parseNodeStatus(raw['status']),
      roll: _asDouble(raw['roll']),
      pitch: _asDouble(raw['pitch']),
      mpuRoll: _asDouble(raw['mpu_roll']),
      mpuPitch: _asDouble(raw['mpu_pitch']),
      adxlRoll: _asDouble(raw['adxl_roll']),
      adxlPitch: _asDouble(raw['adxl_pitch']),
      moisture: _asDouble(raw['moisture']),
      soilRawAdc: _asInt(raw['soil_raw_adc']),
      vibration: _asDouble(raw['vibration']),
      vibrationDelta: _asDouble(raw['vibration_delta']),
      airTemp: _asDouble(raw['air_temp']),
      airHumidity: _asDouble(raw['air_humidity']),
      ledBlue: _asBool(raw['led_blue']),
      ledYellow: _asBool(raw['led_yellow']),
      ledRed: _asBool(raw['led_red']),
      buzzerActive: _asBool(raw['buzzer_active']),
      timestampMs: timestampMs,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Reading &&
            status == other.status &&
            roll == other.roll &&
            pitch == other.pitch &&
            mpuRoll == other.mpuRoll &&
            mpuPitch == other.mpuPitch &&
            adxlRoll == other.adxlRoll &&
            adxlPitch == other.adxlPitch &&
            moisture == other.moisture &&
            soilRawAdc == other.soilRawAdc &&
            vibration == other.vibration &&
            vibrationDelta == other.vibrationDelta &&
            airTemp == other.airTemp &&
            airHumidity == other.airHumidity &&
            ledBlue == other.ledBlue &&
            ledYellow == other.ledYellow &&
            ledRed == other.ledRed &&
            buzzerActive == other.buzzerActive &&
            timestampMs == other.timestampMs;
  }

  @override
  int get hashCode => Object.hash(
    status,
    roll,
    pitch,
    mpuRoll,
    mpuPitch,
    adxlRoll,
    adxlPitch,
    moisture,
    soilRawAdc,
    vibration,
    vibrationDelta,
    airTemp,
    airHumidity,
    ledBlue,
    ledYellow,
    ledRed,
    buzzerActive,
    timestampMs,
  );
}

double? _asDouble(Object? value) {
  if (value is num) {
    final result = value.toDouble();
    return result.isFinite ? result : null;
  }
  return null;
}

int? _asInt(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num && value.isFinite) {
    return value.round();
  }
  return null;
}

bool _asBool(Object? value) {
  if (value is bool) {
    return value;
  }
  if (value is num && value.isFinite) {
    return value != 0;
  }
  return false;
}
