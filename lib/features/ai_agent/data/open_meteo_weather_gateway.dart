import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/geo_weather.dart';

/// Membaca lokasi perkiraan lewat channel native Android
/// (`ACCESS_COARSE_LOCATION`), tanpa paket tambahan.
class AndroidDeviceLocationGateway implements DeviceLocationGateway {
  AndroidDeviceLocationGateway({MethodChannel? channel})
    : _channel =
          channel ?? const MethodChannel('com.aphelion.terra/device_location');

  final MethodChannel _channel;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<DeviceLocationResult> currentCoordinates() async {
    if (!_isAndroid) {
      return const DeviceLocationResult.unavailable();
    }
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>(
        'getCurrentCoordinates',
        <String, Object?>{'requestPermission': true},
      );
      final status = raw?['status'];
      if (status == 'ok') {
        final lat = (raw?['latitude'] as num?)?.toDouble();
        final lon = (raw?['longitude'] as num?)?.toDouble();
        if (lat != null && lon != null) {
          return DeviceLocationResult.ok(
            GeoCoordinates(
              latitude: lat,
              longitude: lon,
              isDeviceGps: true,
              label: 'Lokasi HP',
            ),
          );
        }
      }
      if (status == 'denied') {
        return const DeviceLocationResult.denied();
      }
      return const DeviceLocationResult.unavailable();
    } on Object catch (error) {
      debugPrint('TERRA: gagal membaca lokasi perangkat: $error');
      return const DeviceLocationResult.unavailable();
    }
  }
}

/// Callback GET yang dapat diganti saat pengujian.
typedef WeatherGetCallback = Future<String?> Function(Uri uri);

/// Prakiraan hujan dari Open-Meteo (gratis, tanpa kunci API).
///
/// Hasil disimpan 30 menit. Bila lokasi ditolak atau jaringan gagal, memakai
/// koordinat Semarang atau mengembalikan `null` tanpa membuat aplikasi crash.
class OpenMeteoWeatherGateway implements TerraWeatherGateway {
  OpenMeteoWeatherGateway({
    required DeviceLocationGateway locationGateway,
    this.timeout = const Duration(seconds: 6),
    this.cacheTtl = const Duration(minutes: 30),
    this.getOverride,
    DateTime Function()? clock,
  }) : _location = locationGateway,
       _clock = clock ?? DateTime.now;

  final DeviceLocationGateway _location;
  final Duration timeout;
  final Duration cacheTtl;
  final WeatherGetCallback? getOverride;
  final DateTime Function() _clock;

  TerraWeatherForecast? _cached;
  DateTime? _cachedAt;

  @override
  Future<TerraWeatherForecast?> fetchForecast() async {
    final cachedAt = _cachedAt;
    final cached = _cached;
    if (cached != null &&
        cachedAt != null &&
        _clock().difference(cachedAt) < cacheTtl) {
      return cached;
    }

    final located = await _location.currentCoordinates();
    final coordinates =
        located.coordinates ?? GeoCoordinates.semarangDefault;
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': coordinates.latitude.toStringAsFixed(3),
      'longitude': coordinates.longitude.toStringAsFixed(3),
      'hourly': 'precipitation_probability,precipitation',
      'current': 'temperature_2m',
      'forecast_days': '2',
      'timezone': 'auto',
    });

    try {
      final body = await _get(uri);
      if (body == null) {
        return null;
      }
      final decoded = jsonDecode(body);
      if (decoded is! Map) {
        return null;
      }
      final forecast = TerraWeatherForecast.parseOpenMeteoJson(
        decoded.cast<String, Object?>(),
        coordinates: coordinates,
        now: _clock(),
      );
      if (forecast != null) {
        _cached = forecast;
        _cachedAt = _clock();
      }
      return forecast;
    } on Object catch (error) {
      debugPrint('TERRA: gagal mengambil prakiraan cuaca: $error');
      return null;
    }
  }

  Future<String?> _get(Uri uri) async {
    final override = getOverride;
    if (override != null) {
      return override(uri).timeout(timeout);
    }
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await client.getUrl(uri).timeout(timeout);
      final response = await request.close().timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      return await utf8.decoder.bind(response).join().timeout(timeout);
    } finally {
      client.close(force: true);
    }
  }
}
