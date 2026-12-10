import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_config.dart';
import '../domain/terra_geo_math.dart';

/// Status pembacaan lokasi GPS HP pengguna.
enum UserLocationStatus { idle, loading, ready, denied, unavailable }

@immutable
class UserLocationState {
  const UserLocationState({
    this.status = UserLocationStatus.idle,
    this.point,
    this.accuracyMeters,
    this.providerLabel,
    this.updatedAt,
  });

  final UserLocationStatus status;
  final LatLngPoint? point;
  final double? accuracyMeters;
  final String? providerLabel;
  final DateTime? updatedAt;

  bool get hasPosition => status == UserLocationStatus.ready && point != null;

  UserLocationState copyWith({
    UserLocationStatus? status,
    LatLngPoint? point,
    double? accuracyMeters,
    String? providerLabel,
    DateTime? updatedAt,
  }) {
    return UserLocationState(
      status: status ?? this.status,
      point: point ?? this.point,
      accuracyMeters: accuracyMeters ?? this.accuracyMeters,
      providerLabel: providerLabel ?? this.providerLabel,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Kontrak gerbang lokasi perangkat & peluncur peta navigasi eksternal.
abstract interface class TerraLocationGateway {
  Future<UserLocationState> readCurrentLocation({
    required bool requestPermission,
  });

  Future<bool> openExternalMaps({
    required double latitude,
    required double longitude,
    required String label,
  });
}

/// Implementasi Android native lewat `MethodChannel` tanpa paket tambahan.
class AndroidTerraLocationGateway implements TerraLocationGateway {
  AndroidTerraLocationGateway({MethodChannel? channel})
    : _channel =
          channel ?? const MethodChannel('com.aphelion.terra/device_location');

  final MethodChannel _channel;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<UserLocationState> readCurrentLocation({
    required bool requestPermission,
  }) async {
    if (!_isAndroid || Platform.environment.containsKey('FLUTTER_TEST')) {
      return const UserLocationState(status: UserLocationStatus.unavailable);
    }
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>(
        'getCurrentCoordinates',
        <String, Object?>{'requestPermission': requestPermission},
      );
      final status = raw?['status']?.toString();
      if (status == 'ok') {
        final lat = (raw?['latitude'] as num?)?.toDouble();
        final lng = (raw?['longitude'] as num?)?.toDouble();
        final acc = (raw?['accuracy'] as num?)?.toDouble();
        final provider = raw?['provider']?.toString();
        if (lat != null && lng != null) {
          return UserLocationState(
            status: UserLocationStatus.ready,
            point: LatLngPoint(lat, lng),
            accuracyMeters: acc,
            providerLabel: provider,
            updatedAt: DateTime.now(),
          );
        }
      }
      if (status == 'denied') {
        return const UserLocationState(status: UserLocationStatus.denied);
      }
      return const UserLocationState(status: UserLocationStatus.unavailable);
    } on Object catch (error) {
      debugPrint('TERRA: gagal membaca GPS perangkat: $error');
      return const UserLocationState(status: UserLocationStatus.unavailable);
    }
  }

  @override
  Future<bool> openExternalMaps({
    required double latitude,
    required double longitude,
    required String label,
  }) async {
    if (!_isAndroid) {
      return false;
    }
    try {
      return await _channel.invokeMethod<bool>(
            'openMapsNavigation',
            <String, Object?>{
              'latitude': latitude,
              'longitude': longitude,
              'label': label,
            },
          ) ??
          false;
    } on Object catch (error) {
      debugPrint('TERRA: gagal membuka Google Maps: $error');
      return false;
    }
  }
}

/// Implementasi mock/test deterministik tanpa menyentuh platform channel.
class MockTerraLocationGateway implements TerraLocationGateway {
  const MockTerraLocationGateway({
    this.mockPoint = const LatLngPoint(-7.05480, 110.43320),
    this.mockStatus = UserLocationStatus.ready,
  });

  final LatLngPoint? mockPoint;
  final UserLocationStatus mockStatus;

  @override
  Future<UserLocationState> readCurrentLocation({
    required bool requestPermission,
  }) async {
    if (mockStatus != UserLocationStatus.ready || mockPoint == null) {
      return UserLocationState(status: mockStatus);
    }
    return UserLocationState(
      status: UserLocationStatus.ready,
      point: mockPoint,
      accuracyMeters: 8.0,
      providerLabel: 'gps',
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<bool> openExternalMaps({
    required double latitude,
    required double longitude,
    required String label,
  }) async => true;
}

/// Kunci penyimpanan tampilan kartu Lokasi Rangkaian & Peta di Beranda.
const dashboardLocationCardPreferenceKey = 'terra.dashboard_location_card_visible';

/// Penyimpanan status tampil/sembunyi kartu peta di Beranda.
abstract interface class DashboardLocationCardStorage {
  bool read();

  Future<void> write(bool visible);
}

class InMemoryDashboardLocationCardStorage
    implements DashboardLocationCardStorage {
  InMemoryDashboardLocationCardStorage([this._visible = true]);

  bool _visible;

  @override
  bool read() => _visible;

  @override
  Future<void> write(bool visible) async {
    _visible = visible;
  }
}

class SharedPreferencesDashboardLocationCardStorage
    implements DashboardLocationCardStorage {
  SharedPreferencesDashboardLocationCardStorage(this._preferences);

  final SharedPreferences _preferences;

  @override
  bool read() {
    return _preferences.getBool(dashboardLocationCardPreferenceKey) ?? true;
  }

  @override
  Future<void> write(bool visible) {
    return _preferences.setBool(dashboardLocationCardPreferenceKey, visible);
  }
}

final dashboardLocationCardStorageProvider =
    Provider<DashboardLocationCardStorage>((ref) {
      return InMemoryDashboardLocationCardStorage();
    });

/// Kontroler tampil/sembunyi kartu Lokasi Rangkaian & Peta di Beranda.
final dashboardLocationCardVisibleProvider =
    NotifierProvider<DashboardLocationCardVisibilityController, bool>(
      DashboardLocationCardVisibilityController.new,
    );

class DashboardLocationCardVisibilityController extends Notifier<bool> {
  @override
  bool build() => ref.read(dashboardLocationCardStorageProvider).read();

  Future<void> setVisible(bool visible) async {
    state = visible;
    await ref.read(dashboardLocationCardStorageProvider).write(visible);
  }

  Future<void> toggle() => setVisible(!state);
}

final terraLocationGatewayProvider = Provider<TerraLocationGateway>((ref) {
  if (AppConfig.useMock) {
    return const MockTerraLocationGateway();
  }
  return AndroidTerraLocationGateway();
});

final userLocationProvider =
    NotifierProvider<UserLocationController, UserLocationState>(
      UserLocationController.new,
    );

class UserLocationController extends Notifier<UserLocationState> {
  bool _disposed = false;
  bool _loading = false;

  @override
  UserLocationState build() {
    _disposed = false;
    _loading = false;
    ref.onDispose(() => _disposed = true);
    // Cek diam-diam bila izin lokasi sudah diberikan sebelumnya tanpa memaksa
    // dialog izin saat aplikasi baru terbuka.
    unawaited(_refreshInternal(requestPermission: false));
    return const UserLocationState();
  }

  Future<void> refresh({bool requestPermission = true}) {
    return _refreshInternal(requestPermission: requestPermission);
  }

  Future<bool> openMapsToNode({
    required double latitude,
    required double longitude,
    String label = 'TERRA Node-01 Miniatur Lereng',
  }) {
    return ref.read(terraLocationGatewayProvider).openExternalMaps(
          latitude: latitude,
          longitude: longitude,
          label: label,
        );
  }

  Future<void> _refreshInternal({required bool requestPermission}) async {
    if (_loading || _disposed) {
      return;
    }
    _loading = true;
    if (requestPermission) {
      state = state.copyWith(status: UserLocationStatus.loading);
    }
    try {
      final next = await ref
          .read(terraLocationGatewayProvider)
          .readCurrentLocation(requestPermission: requestPermission);
      if (_disposed) {
        return;
      }
      // Jangan timpa koordinat valid sebelumnya bila pengecekan diam gagal.
      if (!requestPermission &&
          !next.hasPosition &&
          state.hasPosition) {
        return;
      }
      state = next;
    } finally {
      _loading = false;
    }
  }
}
