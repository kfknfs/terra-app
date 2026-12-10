import 'package:flutter/foundation.dart';

/// Status izin dan ketersediaan layanan pemantauan latar belakang Android.
@immutable
class BackgroundMonitorStatus {
  const BackgroundMonitorStatus({
    required this.isSupported,
    required this.isRunning,
    required this.monitorEnabled,
    required this.notificationsEnabled,
    required this.overlayEnabled,
    required this.fullScreenIntentEnabled,
    required this.ignoringBatteryOptimizations,
    required this.androidSdkInt,
    this.isMiuiDevice = false,
    this.miuiAutostartGranted = false,
    this.miuiPopupPermissionGranted = false,
    this.miuiAutostartAutoDetected = false,
    this.miuiPopupAutoDetected = false,
  });

  const BackgroundMonitorStatus.unsupported()
    : isSupported = false,
      isRunning = false,
      monitorEnabled = false,
      notificationsEnabled = false,
      overlayEnabled = false,
      fullScreenIntentEnabled = false,
      ignoringBatteryOptimizations = false,
      androidSdkInt = 0,
      isMiuiDevice = false,
      miuiAutostartGranted = false,
      miuiPopupPermissionGranted = false,
      miuiAutostartAutoDetected = false,
      miuiPopupAutoDetected = false;

  final bool isSupported;
  final bool isRunning;
  final bool monitorEnabled;
  final bool notificationsEnabled;
  final bool overlayEnabled;
  final bool fullScreenIntentEnabled;
  final bool ignoringBatteryOptimizations;
  final int androidSdkInt;
  final bool isMiuiDevice;
  final bool miuiAutostartGranted;
  final bool miuiPopupPermissionGranted;
  final bool miuiAutostartAutoDetected;
  final bool miuiPopupAutoDetected;

  bool get needsFullScreenIntentPermission =>
      isSupported && androidSdkInt >= 34 && !fullScreenIntentEnabled;

  bool get hasAllMiuiPermissions =>
      !isMiuiDevice || (miuiAutostartGranted && miuiPopupPermissionGranted);

  bool get shouldShowMiuiCard =>
      isSupported && isMiuiDevice && !hasAllMiuiPermissions;

  bool get hasAllRecommendedPermissions =>
      !isSupported ||
      (notificationsEnabled &&
          overlayEnabled &&
          !needsFullScreenIntentPermission &&
          ignoringBatteryOptimizations &&
          hasAllMiuiPermissions);

  factory BackgroundMonitorStatus.fromMap(Map<Object?, Object?> map) {
    final isMiui = map['isMiuiDevice'] == true;
    return BackgroundMonitorStatus(
      isSupported: map['isSupported'] == true,
      isRunning: map['isRunning'] == true,
      monitorEnabled: map['monitorEnabled'] == true,
      notificationsEnabled: map['notificationsEnabled'] == true,
      overlayEnabled: map['overlayEnabled'] == true,
      fullScreenIntentEnabled: map['fullScreenIntentEnabled'] == true,
      ignoringBatteryOptimizations:
          map['ignoringBatteryOptimizations'] == true,
      androidSdkInt: (map['androidSdkInt'] as num?)?.toInt() ?? 0,
      isMiuiDevice: isMiui,
      miuiAutostartGranted: isMiui ? map['miuiAutostartGranted'] == true : true,
      miuiPopupPermissionGranted: isMiui
          ? map['miuiPopupPermissionGranted'] == true
          : true,
      miuiAutostartAutoDetected: map['miuiAutostartAutoDetected'] == true,
      miuiPopupAutoDetected: map['miuiPopupAutoDetected'] == true,
    );
  }

  BackgroundMonitorStatus copyWith({
    bool? isSupported,
    bool? isRunning,
    bool? monitorEnabled,
    bool? notificationsEnabled,
    bool? overlayEnabled,
    bool? fullScreenIntentEnabled,
    bool? ignoringBatteryOptimizations,
    int? androidSdkInt,
    bool? isMiuiDevice,
    bool? miuiAutostartGranted,
    bool? miuiPopupPermissionGranted,
    bool? miuiAutostartAutoDetected,
    bool? miuiPopupAutoDetected,
  }) {
    return BackgroundMonitorStatus(
      isSupported: isSupported ?? this.isSupported,
      isRunning: isRunning ?? this.isRunning,
      monitorEnabled: monitorEnabled ?? this.monitorEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      overlayEnabled: overlayEnabled ?? this.overlayEnabled,
      fullScreenIntentEnabled:
          fullScreenIntentEnabled ?? this.fullScreenIntentEnabled,
      ignoringBatteryOptimizations:
          ignoringBatteryOptimizations ?? this.ignoringBatteryOptimizations,
      androidSdkInt: androidSdkInt ?? this.androidSdkInt,
      isMiuiDevice: isMiuiDevice ?? this.isMiuiDevice,
      miuiAutostartGranted: miuiAutostartGranted ?? this.miuiAutostartGranted,
      miuiPopupPermissionGranted:
          miuiPopupPermissionGranted ?? this.miuiPopupPermissionGranted,
      miuiAutostartAutoDetected:
          miuiAutostartAutoDetected ?? this.miuiAutostartAutoDetected,
      miuiPopupAutoDetected:
          miuiPopupAutoDetected ?? this.miuiPopupAutoDetected,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is BackgroundMonitorStatus &&
        other.isSupported == isSupported &&
        other.isRunning == isRunning &&
        other.monitorEnabled == monitorEnabled &&
        other.notificationsEnabled == notificationsEnabled &&
        other.overlayEnabled == overlayEnabled &&
        other.fullScreenIntentEnabled == fullScreenIntentEnabled &&
        other.ignoringBatteryOptimizations == ignoringBatteryOptimizations &&
        other.androidSdkInt == androidSdkInt &&
        other.isMiuiDevice == isMiuiDevice &&
        other.miuiAutostartGranted == miuiAutostartGranted &&
        other.miuiPopupPermissionGranted == miuiPopupPermissionGranted &&
        other.miuiAutostartAutoDetected == miuiAutostartAutoDetected &&
        other.miuiPopupAutoDetected == miuiPopupAutoDetected;
  }

  @override
  int get hashCode => Object.hash(
    isSupported,
    isRunning,
    monitorEnabled,
    notificationsEnabled,
    overlayEnabled,
    fullScreenIntentEnabled,
    ignoringBatteryOptimizations,
    androidSdkInt,
    isMiuiDevice,
    miuiAutostartGranted,
    miuiPopupPermissionGranted,
    miuiAutostartAutoDetected,
    miuiPopupAutoDetected,
  );
}

/// Kontrak komunikasi antara Flutter dan layanan pemantau latar Android.
abstract interface class BackgroundMonitorGateway {
  BackgroundMonitorStatus get initialStatus;
  bool get isMonitoringActiveSync;
  Stream<Map<String, Object?>> get onEmergencyAlarm;

  Future<bool> startMonitoring({bool? enable});
  Future<void> stopMonitoring({bool persistDisable = false});
  Future<BackgroundMonitorStatus> getStatus();
  Future<Map<String, Object?>?> consumePendingEmergencyAlarm();

  /// Meminta layanan latar memposting ulang notifikasi untuk status
  /// WASPADA/BAHAYA yang sedang aktif tanpa menunggu transisi status baru.
  ///
  /// Dipakai saat aplikasi masuk ke latar dengan pop-up yang belum ditanggapi
  /// agar peringatan tidak hilang bersama suara in-app yang dihentikan.
  Future<void> repostCurrentAlert();

  Future<void> clearLockScreenFlags();
  Future<void> acknowledgeActiveDanger();
  Future<void> acknowledgeActiveWarning();
  Future<void> openOverlaySettings();
  Future<void> openFullScreenIntentSettings();
  Future<void> openBatteryOptimizationSettings();
  Future<void> openNotificationSettings();
  Future<void> openMiuiAutostartSettings();
  Future<void> openMiuiPopupPermissionSettings();
  Future<void> setMiuiPermissionConfirmed({
    required String key,
    required bool confirmed,
  });
  Future<bool> scheduleTestOverlayAlarm({
    int delaySeconds = 5,
    String status = 'BAHAYA',
  });
  Future<void> dismissEmergencyOverlay();
}

/// Implementasi tanpa aksi untuk unit/widget test serta platform non-Android.
class NoopBackgroundMonitorGateway implements BackgroundMonitorGateway {
  const NoopBackgroundMonitorGateway({
    this.initialStatus = const BackgroundMonitorStatus.unsupported(),
  });

  @override
  final BackgroundMonitorStatus initialStatus;

  @override
  bool get isMonitoringActiveSync => initialStatus.isRunning;

  @override
  Stream<Map<String, Object?>> get onEmergencyAlarm =>
      const Stream<Map<String, Object?>>.empty();

  @override
  Future<bool> startMonitoring({bool? enable}) async => false;

  @override
  Future<void> stopMonitoring({bool persistDisable = false}) async {}

  @override
  Future<BackgroundMonitorStatus> getStatus() async => initialStatus;

  @override
  Future<Map<String, Object?>?> consumePendingEmergencyAlarm() async => null;

  @override
  Future<void> repostCurrentAlert() async {}

  @override
  Future<void> clearLockScreenFlags() async {}

  @override
  Future<void> acknowledgeActiveDanger() async {}

  @override
  Future<void> acknowledgeActiveWarning() async {}

  @override
  Future<void> openOverlaySettings() async {}

  @override
  Future<void> openFullScreenIntentSettings() async {}

  @override
  Future<void> openBatteryOptimizationSettings() async {}

  @override
  Future<void> openNotificationSettings() async {}

  @override
  Future<void> openMiuiAutostartSettings() async {}

  @override
  Future<void> openMiuiPopupPermissionSettings() async {}

  @override
  Future<void> setMiuiPermissionConfirmed({
    required String key,
    required bool confirmed,
  }) async {}

  @override
  Future<bool> scheduleTestOverlayAlarm({
    int delaySeconds = 5,
    String status = 'BAHAYA',
  }) async => false;

  @override
  Future<void> dismissEmergencyOverlay() async {}
}
