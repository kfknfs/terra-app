import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Pasangan koordinat geografis WGS-84.
@immutable
class LatLngPoint {
  const LatLngPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  @override
  bool operator ==(Object other) {
    return other is LatLngPoint &&
        other.latitude == latitude &&
        other.longitude == longitude;
  }

  @override
  int get hashCode => Object.hash(latitude, longitude);
}

/// Utilitas geospasial murni (WGS-84 Haversine, arah kompas, dan proyeksi
/// Web Mercator Slippy Map OpenStreetMap) tanpa dependensi eksternal.
abstract final class TerraGeoMath {
  static const double _earthRadiusMeters = 6371000.0;
  static const double tileSize = 256.0;

  /// Koordinat area Semarang / Polines sebagai fallback pusat peta bila belum
  /// ada koordinat GPS node maupun HP.
  static const LatLngPoint defaultSemarangCenter = LatLngPoint(
    -7.05210,
    110.43550,
  );

  /// Menghitung jarak permukaan bumi (meter) antara dua titik via Haversine.
  static double haversineMeters(LatLngPoint from, LatLngPoint to) {
    final dLat = _toRad(to.latitude - from.latitude);
    final dLng = _toRad(to.longitude - from.longitude);
    final lat1 = _toRad(from.latitude);
    final lat2 = _toRad(to.latitude);

    final sinHalfLat = math.sin(dLat / 2);
    final sinHalfLng = math.sin(dLng / 2);
    final a =
        sinHalfLat * sinHalfLat +
        math.cos(lat1) * math.cos(lat2) * sinHalfLng * sinHalfLng;
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(math.max(0.0, 1.0 - a)));
    return _earthRadiusMeters * c;
  }

  /// Menghitung azimuth (0..360°) dari [from] menuju [to].
  static double bearingDegrees(LatLngPoint from, LatLngPoint to) {
    final lat1 = _toRad(from.latitude);
    final lat2 = _toRad(to.latitude);
    final dLng = _toRad(to.longitude - from.longitude);

    final y = math.sin(dLng) * math.cos(lat2);
    final x =
        math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    final deg = math.atan2(y, x) * 180.0 / math.pi;
    return (deg + 360.0) % 360.0;
  }

  /// Mengubah azimuth derajat menjadi 8 arah mata angin Bahasa Indonesia.
  static String compassDirectionId(double degrees) {
    const directions = <String>[
      'Utara',
      'Timur Laut',
      'Timur',
      'Tenggara',
      'Selatan',
      'Barat Daya',
      'Barat',
      'Barat Laut',
    ];
    final normalized = ((degrees % 360.0) + 360.0) % 360.0;
    final index = ((normalized + 22.5) / 45.0).floor() % 8;
    return directions[index];
  }

  /// Memformat jarak meter menjadi teks ringkas (`145 m` atau `1,42 km`).
  static String formatDistance(double meters) {
    if (!meters.isFinite || meters < 0) {
      return '-';
    }
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    final km = meters / 1000.0;
    final fixed = km < 10 ? km.toStringAsFixed(2) : km.toStringAsFixed(1);
    return '${fixed.replaceAll('.', ',')} km';
  }

  /// Memformat koordinat lat, lng dengan 5 desimal presisi (~1,1 meter).
  static String formatCoordPair(double lat, double lng) {
    final latText = lat.toStringAsFixed(5).replaceAll('.', ',');
    final lngText = lng.toStringAsFixed(5).replaceAll('.', ',');
    return '$latText, $lngText';
  }

  /// Proyeksi WGS-84 ke piksel dunia Web Mercator pada tingkat [zoom].
  static (double x, double y) latLngToWorldPx(LatLngPoint point, double zoom) {
    final scale = tileSize * math.pow(2.0, zoom);
    final clampedLat = point.latitude.clamp(-85.05112878, 85.05112878);
    final sinLat = math.sin(_toRad(clampedLat));
    final x = ((point.longitude + 180.0) / 360.0) * scale;
    final y =
        (0.5 - math.log((1.0 + sinLat) / (1.0 - sinLat)) / (4.0 * math.pi)) *
        scale;
    return (x, y);
  }

  /// Kebalikan proyeksi piksel dunia Web Mercator ke WGS-84.
  static LatLngPoint worldPxToLatLng(double x, double y, double zoom) {
    final scale = tileSize * math.pow(2.0, zoom);
    final lng = (x / scale) * 360.0 - 180.0;
    final n = math.pi - (2.0 * math.pi * y) / scale;
    final lat =
        (180.0 / math.pi) * math.atan(0.5 * (math.exp(n) - math.exp(-n)));
    return LatLngPoint(lat.clamp(-85.05112878, 85.05112878), lng);
  }

  /// Memilih pusat dan tingkat zoom ideal agar dua titik muat rapi di viewport.
  static (LatLngPoint center, double zoom) fitTwoPoints(
    LatLngPoint a,
    LatLngPoint b, {
    required double widthPx,
    required double heightPx,
    double minZoom = 6.0,
    double maxZoom = 17.0,
  }) {
    final center = LatLngPoint(
      (a.latitude + b.latitude) / 2.0,
      (a.longitude + b.longitude) / 2.0,
    );
    final distance = haversineMeters(a, b);
    if (distance < 15) {
      return (center, maxZoom);
    }
    final padW = math.max(80.0, widthPx * 0.62);
    final padH = math.max(60.0, heightPx * 0.56);
    var bestZoom = minZoom;
    for (var z = maxZoom; z >= minZoom; z -= 0.5) {
      final (ax, ay) = latLngToWorldPx(a, z);
      final (bx, by) = latLngToWorldPx(b, z);
      if ((ax - bx).abs() <= padW && (ay - by).abs() <= padH) {
        bestZoom = z;
        break;
      }
    }
    return (center, bestZoom);
  }

  static double _toRad(double deg) => deg * math.pi / 180.0;
}
