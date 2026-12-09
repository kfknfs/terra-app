import 'package:flutter/foundation.dart';

/// Titik koordinat untuk prakiraan cuaca, dari GPS perangkat atau bawaan.
@immutable
class GeoCoordinates {
  const GeoCoordinates({
    required this.latitude,
    required this.longitude,
    required this.isDeviceGps,
    required this.label,
  });

  /// Dipakai saat izin lokasi ditolak atau lokasi belum tersedia.
  static const GeoCoordinates semarangDefault = GeoCoordinates(
    latitude: -7.0520,
    longitude: 110.4357,
    isDeviceGps: false,
    label: 'Semarang (default)',
  );

  final double latitude;
  final double longitude;
  final bool isDeviceGps;
  final String label;
}

/// Prakiraan hujan ringkas untuk 24 jam ke depan.
@immutable
class TerraWeatherForecast {
  const TerraWeatherForecast({
    required this.coordinates,
    required this.maxRainChance6h,
    required this.maxRainChance24h,
    required this.rainMm6h,
    required this.rainMm24h,
    this.currentTempC,
  });

  final GeoCoordinates coordinates;

  /// Peluang hujan tertinggi (0..100) pada 6 jam ke depan.
  final int maxRainChance6h;
  final int maxRainChance24h;
  final double rainMm6h;
  final double rainMm24h;
  final double? currentTempC;

  /// Hujan berpotensi menambah beban air tanah di lereng.
  bool get hasRainRisk =>
      maxRainChance6h >= 50 || rainMm6h >= 5 || rainMm24h >= 20;

  String get rainIntensityLabel {
    if (rainMm24h >= 50 || rainMm6h >= 20) {
      return 'lebat';
    }
    if (rainMm24h >= 20 || rainMm6h >= 8) {
      return 'sedang';
    }
    if (rainMm24h >= 2 || maxRainChance24h >= 40) {
      return 'ringan';
    }
    return 'minim';
  }

  String get summaryLine {
    final place = coordinates.isDeviceGps ? 'lokasi HP' : coordinates.label;
    return 'Hujan $rainIntensityLabel di $place: peluang '
        '$maxRainChance6h% (6 jam), $maxRainChance24h% (24 jam), '
        'curah ${rainMm24h.toStringAsFixed(1)} mm/24 jam.';
  }

  /// Membaca respons `forecast` Open-Meteo dengan data per jam.
  /// Mengembalikan `null` bila bentuk data tidak sesuai.
  static TerraWeatherForecast? parseOpenMeteoJson(
    Map<String, Object?> json, {
    required GeoCoordinates coordinates,
    required DateTime now,
  }) {
    final hourly = json['hourly'];
    if (hourly is! Map) {
      return null;
    }
    final times = hourly['time'];
    final chances = hourly['precipitation_probability'];
    final rain = hourly['precipitation'];
    if (times is! List || chances is! List || rain is! List) {
      return null;
    }
    final count = [times.length, chances.length, rain.length]
        .reduce((a, b) => a < b ? a : b);
    if (count == 0) {
      return null;
    }

    var chance6 = 0;
    var chance24 = 0;
    var mm6 = 0.0;
    var mm24 = 0.0;
    var seen = 0;
    for (var i = 0; i < count; i++) {
      final stamp = DateTime.tryParse('${times[i]}');
      if (stamp == null) {
        continue;
      }
      final ahead = stamp.difference(now);
      if (ahead.isNegative && ahead.inMinutes < -59) {
        continue;
      }
      final hours = ahead.inHours;
      if (hours >= 24) {
        break;
      }
      final chance = (chances[i] as num?)?.round() ?? 0;
      final mm = (rain[i] as num?)?.toDouble() ?? 0;
      seen++;
      if (chance > chance24) {
        chance24 = chance;
      }
      mm24 += mm;
      if (hours < 6) {
        if (chance > chance6) {
          chance6 = chance;
        }
        mm6 += mm;
      }
    }
    if (seen == 0) {
      return null;
    }

    final current = json['current'];
    final temp = current is Map ? (current['temperature_2m'] as num?) : null;
    return TerraWeatherForecast(
      coordinates: coordinates,
      maxRainChance6h: chance6,
      maxRainChance24h: chance24,
      rainMm6h: mm6,
      rainMm24h: mm24,
      currentTempC: temp?.toDouble(),
    );
  }
}

/// Hasil pembacaan lokasi perangkat.
enum DeviceLocationStatus { ok, denied, unavailable }

@immutable
class DeviceLocationResult {
  const DeviceLocationResult.ok(this.coordinates)
    : status = DeviceLocationStatus.ok;
  const DeviceLocationResult.denied()
    : status = DeviceLocationStatus.denied,
      coordinates = null;
  const DeviceLocationResult.unavailable()
    : status = DeviceLocationStatus.unavailable,
      coordinates = null;

  final DeviceLocationStatus status;
  final GeoCoordinates? coordinates;
}

abstract interface class DeviceLocationGateway {
  /// Meminta izin lokasi perkiraan bila belum ada, lalu membaca koordinat.
  Future<DeviceLocationResult> currentCoordinates();
}

abstract interface class TerraWeatherGateway {
  /// Mengembalikan `null` saat prakiraan tidak bisa diambil.
  Future<TerraWeatherForecast?> fetchForecast();
}

/// Dipakai pada test dan mode mock: tidak pernah menyentuh jaringan.
class NoopTerraWeatherGateway implements TerraWeatherGateway {
  const NoopTerraWeatherGateway();

  @override
  Future<TerraWeatherForecast?> fetchForecast() async => null;
}
