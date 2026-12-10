import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/background_monitor_gateway.dart';

/// Implementasi [BackgroundMonitorGateway] melalui Android `MethodChannel`.
class AndroidBackgroundMonitorGateway implements BackgroundMonitorGateway {
  AndroidBackgroundMonitorGateway({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName) {
    if (_isAndroid) {
      _channel.setMethodCallHandler(_handleMethodCall);
    }
  }

  static const String channelName = 'com.aphelion.terra/background_monitor';

  final MethodChannel _channel;
  final StreamController<Map<String, Object?>> _alarmController =
      StreamController<Map<String, Object?>>.broadcast();
  bool _isMonitoringActive = false;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  BackgroundMonitorStatus get initialStatus => _isAndroid
      ? const BackgroundMonitorStatus(
          isSupported: true,
          isRunning: false,
          monitorEnabled: true,
          notificationsEnabled: false,
          overlayEnabled: false,
          fullScreenIntentEnabled: true,
          ignoringBatteryOptimizations: false,
          androidSdkInt: 0,
        )
      : const BackgroundMonitorStatus.unsupported();

  @override
  bool get isMonitoringActiveSync => _isMonitoringActive;

  @override
  Stream<Map<String, Object?>> get onEmergencyAlarm => _alarmController.stream;

  Future<Object?> _handleMethodCall(MethodCall call) async {
    if (call.method == 'onEmergencyAlarm' && call.arguments is Map) {
      final map = _normalizeMap(call.arguments as Map<Object?, Object?>);
      if (!_alarmController.isClosed) {
        _alarmController.add(map);
      }
    }
    return null;
  }

  @override
  Future<bool> startMonitoring({bool? enable}) async {
    if (!_isAndroid) {
      return false;
    }
    try {
      final started = await _channel.invokeMethod<bool>(
        'startMonitoring',
        enable == null ? null : <String, Object?>{'enable': enable},
      );
      _isMonitoringActive = started ?? false;
      return _isMonitoringActive;
    } on Object catch (error) {
      debugPrint('TERRA: gagal memulai pemantau latar: $error');
      return false;
    }
  }

  @override
  Future<void> stopMonitoring({bool persistDisable = false}) async {
    if (!_isAndroid) {
      return;
    }
    try {
      await _channel.invokeMethod<bool>('stopMonitoring', <String, Object?>{
        'persistDisable': persistDisable,
      });
      _isMonitoringActive = false;
    } on Object catch (error) {
      debugPrint('TERRA: gagal menghentikan pemantau latar: $error');
    }
  }

  @override
  Future<BackgroundMonitorStatus> getStatus() async {
    if (!_isAndroid) {
      return const BackgroundMonitorStatus.unsupported();
    }
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'getStatus',
      );
      if (raw == null) {
        return initialStatus;
      }
      final status = BackgroundMonitorStatus.fromMap(raw);
      _isMonitoringActive = status.isRunning;
      return status;
    } on Object catch (error) {
      debugPrint('TERRA: gagal membaca status pemantau latar: $error');
      return initialStatus;
    }
  }

  @override
  Future<Map<String, Object?>?> consumePendingEmergencyAlarm() async {
    if (!_isAndroid) {
      return null;
    }
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'consumePendingEmergencyAlarm',
      );
      if (raw == null || raw.isEmpty) {
        return null;
      }
      return _normalizeMap(raw);
    } on Object catch (error) {
      debugPrint('TERRA: gagal mengambil payload alarm darurat: $error');
      return null;
    }
  }

  @override
  Future<void> repostCurrentAlert() async {
    if (!_isAndroid) {
      return;
    }
    try {
      await _channel.invokeMethod<bool>('repostCurrentAlert');
    } on Object catch (error) {
      debugPrint('TERRA: gagal memposting ulang alarm latar: $error');
    }
  }

  @override
  Future<void> clearLockScreenFlags() async {
    if (!_isAndroid) {
      return;
    }
    try {
      await _channel.invokeMethod<bool>('clearLockScreenFlags');
    } on Object catch (error) {
      debugPrint('TERRA: gagal membersihkan flag layar kunci: $error');
    }
  }

  @override
  Future<void> acknowledgeActiveDanger() async {
    if (!_isAndroid) {
      return;
    }
    try {
      await _channel.invokeMethod<bool>('acknowledgeActiveDanger');
    } on Object catch (error) {
      debugPrint('TERRA: gagal menandai alarm bahaya ditanggapi: $error');
    }
  }

  @override
  Future<void> acknowledgeActiveWarning() async {
    if (!_isAndroid) {
      return;
    }
    try {
      await _channel.invokeMethod<bool>('acknowledgeActiveWarning');
    } on Object catch (error) {
      debugPrint('TERRA: gagal menandai peringatan waspada ditanggapi: $error');
    }
  }

  @override
  Future<void> openOverlaySettings() => _invokeSettings('openOverlaySettings');

  @override
  Future<void> openFullScreenIntentSettings() =>
      _invokeSettings('openFullScreenIntentSettings');

  @override
  Future<void> openBatteryOptimizationSettings() =>
      _invokeSettings('openBatteryOptimizationSettings');

  @override
  Future<void> openNotificationSettings() =>
      _invokeSettings('openNotificationSettings');

  @override
  Future<void> openMiuiAutostartSettings() =>
      _invokeSettings('openMiuiAutostartSettings');

  @override
  Future<void> openMiuiPopupPermissionSettings() =>
      _invokeSettings('openMiuiPopupPermissionSettings');

  @override
  Future<void> setMiuiPermissionConfirmed({
    required String key,
    required bool confirmed,
  }) async {
    if (!_isAndroid) {
      return;
    }
    try {
      await _channel.invokeMethod<bool>(
        'setMiuiPermissionConfirmed',
        <String, Object?>{'key': key, 'confirmed': confirmed},
      );
    } on Object catch (error) {
      debugPrint('TERRA: gagal menyimpan status konfirmasi MIUI: $error');
    }
  }

  @override
  Future<bool> scheduleTestOverlayAlarm({
    int delaySeconds = 5,
    String status = 'BAHAYA',
  }) async {
    if (!_isAndroid) {
      return false;
    }
    try {
      final scheduled = await _channel.invokeMethod<bool>(
        'scheduleTestOverlayAlarm',
        <String, Object?>{'delaySeconds': delaySeconds, 'status': status},
      );
      return scheduled ?? false;
    } on Object catch (error) {
      debugPrint('TERRA: gagal menjadwalkan uji pop-up latar: $error');
      return false;
    }
  }

  @override
  Future<void> dismissEmergencyOverlay() async {
    if (!_isAndroid) {
      return;
    }
    try {
      await _channel.invokeMethod<bool>('dismissEmergencyOverlay');
    } on Object catch (error) {
      debugPrint('TERRA: gagal menutup overlay darurat: $error');
    }
  }

  Future<void> _invokeSettings(String method) async {
    if (!_isAndroid) {
      return;
    }
    try {
      await _channel.invokeMethod<bool>(method);
    } on Object catch (error) {
      debugPrint('TERRA: gagal membuka pengaturan Android ($method): $error');
    }
  }

  Map<String, Object?> _normalizeMap(Map<Object?, Object?> raw) {
    final map = <String, Object?>{};
    raw.forEach((key, value) {
      if (key != null) {
        map[key.toString()] = value;
      }
    });
    return map;
  }

  void dispose() {
    if (_isAndroid) {
      _channel.setMethodCallHandler(null);
    }
    unawaited(_alarmController.close());
  }
}
