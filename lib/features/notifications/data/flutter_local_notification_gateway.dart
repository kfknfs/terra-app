import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../dashboard/domain/terra_status.dart';
import '../domain/local_notification_gateway.dart';
import '../domain/status_alert_tracker.dart';

/// Implementasi [LocalNotificationGateway] berbasis `flutter_local_notifications`.
///
/// Mengikuti API `flutter_local_notifications` v23 (named parameters pada
/// `initialize`, `show`, `cancel`, serta `requestNotificationsPermission`
/// Android 13+).
/// Source: https://pub.dev/documentation/flutter_local_notifications/latest/
///
/// Setiap status memakai channel Android terpisah sehingga suara WASPADA dan
/// BAHAYA dapat berbeda:
/// - WASPADA: channel `terra_alert_waspada_v2` dengan raw resource
///   `alert_waspada`, kategori status, dan `AudioAttributesUsage.notification`.
/// - BAHAYA: channel `terra_alert_bahaya_v2` dengan raw resource `alert_bahaya`,
///   kategori alarm, `AudioAttributesUsage.alarm`, bypass DND, notifikasi
///   `ongoing`, dan `FLAG_INSISTENT` (flag mentah `4`).
///
/// Catatan: selain notifikasi lokal ini, pada Android tersedia
/// `TerraMonitorService` (Foreground Service) untuk tetap memantau RTDB saat
/// aplikasi ditutup dari Recent Apps (kecuali bila dihentikan lewat Force Stop).
class FlutterLocalNotificationGateway implements LocalNotificationGateway {
  FlutterLocalNotificationGateway({
    FlutterLocalNotificationsPlugin? plugin,
    this.shouldSuppressDisplay,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String waspadaChannelId = 'terra_alert_waspada_v2';
  static const String waspadaChannelName = 'Peringatan WASPADA';
  static const String waspadaChannelDescription =
      'Bunyi peringatan saat status lereng menjadi WASPADA.';

  static const String bahayaChannelId = 'terra_alert_bahaya_v2';
  static const String bahayaChannelName = 'Alarm BAHAYA';
  static const String bahayaChannelDescription =
      'Alarm berulang saat status lereng menjadi BAHAYA.';

  /// Channel lama yang dihapus saat inisialisasi agar pengaturan suara yang
  /// sudah tidak dipakai tidak tertinggal di perangkat pengguna.
  static const List<String> legacyChannelIds = <String>[
    'terra_status_alerts',
    'terra_emergency_alarm_v2',
  ];

  /// Nilai `Notification.FLAG_INSISTENT` dari Android. Plugin belum
  /// menyediakan enum khusus, sehingga diteruskan lewat [additionalFlags].
  static const int _flagInsistent = 4;

  final FlutterLocalNotificationsPlugin _plugin;

  /// Guard tambahan dari luar: menahan notifikasi Flutter saat aplikasi di
  /// latar dan layanan native sudah memposting notifikasi yang sama.
  final bool Function()? shouldSuppressDisplay;
  final StreamController<String?> _tapController =
      StreamController<String?>.broadcast();
  bool _initialized = false;
  bool _inAppAlarmVisible = false;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Menahan notifikasi tray hanya ketika pop-up in-app benar-benar terlihat
  /// DAN aplikasi sedang di depan. Di latar, notifikasi tray tetap boleh
  /// tampil agar pengguna tidak kehilangan peringatan.
  bool get _shouldSuppressDisplay {
    if (shouldSuppressDisplay?.call() == true) {
      return true;
    }
    if (!_inAppAlarmVisible) {
      return false;
    }
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  @override
  Stream<String?> get onNotificationTap => _tapController.stream;

  @override
  void setInAppAlarmVisible(bool visible) {
    _inAppAlarmVisible = visible;
  }

  @override
  Future<void> initialize() async {
    if (!_isAndroid) {
      return;
    }

    try {
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const settings = InitializationSettings(android: androidSettings);
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          if (!_tapController.isClosed) {
            _tapController.add(response.payload);
          }
        },
      );
      _initialized = true;
      await _deleteLegacyChannels();
    } on Object catch (error) {
      debugPrint('TERRA: gagal menyiapkan notifikasi lokal: $error');
    }
  }

  Future<void> _deleteLegacyChannels() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) {
      return;
    }
    for (final channelId in legacyChannelIds) {
      try {
        await android.deleteNotificationChannel(channelId: channelId);
      } on Object catch (error) {
        debugPrint(
          'TERRA: gagal menghapus channel notifikasi lama ($channelId): $error',
        );
      }
    }
  }

  @override
  Future<bool?> requestPermission() async {
    if (!_isAndroid) {
      return null;
    }

    try {
      if (!_initialized) {
        await initialize();
      }
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.requestNotificationsPermission();
    } on Object catch (error) {
      debugPrint('TERRA: gagal meminta izin notifikasi: $error');
      return null;
    }
  }

  @override
  Future<void> cancelStatusAlerts() async {
    if (!_isAndroid) {
      return;
    }

    try {
      if (!_initialized) {
        await initialize();
      }
      await _plugin.cancel(
        id: StatusAlertNotification.waspadaNotificationId,
      );
      await _plugin.cancel(
        id: StatusAlertNotification.bahayaNotificationId,
      );
    } on Object catch (error) {
      debugPrint('TERRA: gagal membatalkan notifikasi status: $error');
    }
  }

  @override
  Future<void> showStatusAlert(StatusAlertNotification alert) async {
    if (!_isAndroid) {
      return;
    }
    if (_shouldSuppressDisplay) {
      return;
    }

    try {
      if (!_initialized) {
        await initialize();
      }

      final isDanger = alert.currentStatus == TerraStatus.bahaya;
      final supersededId = isDanger
          ? StatusAlertNotification.waspadaNotificationId
          : StatusAlertNotification.bahayaNotificationId;
      await _plugin.cancel(id: supersededId);

      final androidDetails = isDanger
          ? _buildBahayaDetails(alert)
          : _buildWaspadaDetails(alert);
      final details = NotificationDetails(android: androidDetails);

      await _plugin.show(
        id: alert.id,
        title: alert.title,
        body: alert.body,
        notificationDetails: details,
        payload: alert.payload,
      );
    } on Object catch (error) {
      debugPrint('TERRA: gagal menampilkan notifikasi status: $error');
    }
  }

  AndroidNotificationDetails _buildWaspadaDetails(
    StatusAlertNotification alert,
  ) {
    return AndroidNotificationDetails(
      waspadaChannelId,
      waspadaChannelName,
      channelDescription: waspadaChannelDescription,
      icon: '@mipmap/ic_launcher',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound('alert_waspada'),
      enableVibration: true,
      autoCancel: true,
      fullScreenIntent: true,
      vibrationPattern: Int64List.fromList(const [0, 240, 140, 240]),
      styleInformation: BigTextStyleInformation(alert.body),
      category: AndroidNotificationCategory.status,
      visibility: NotificationVisibility.public,
      color: const Color(0xFFD97706),
      ticker: 'Peringatan TERRA: ${alert.currentStatus.label}',
      audioAttributesUsage: AudioAttributesUsage.notification,
      enableLights: true,
      ledColor: const Color(0xFFD97706),
    );
  }

  AndroidNotificationDetails _buildBahayaDetails(
    StatusAlertNotification alert,
  ) {
    return AndroidNotificationDetails(
      bahayaChannelId,
      bahayaChannelName,
      channelDescription: bahayaChannelDescription,
      icon: '@mipmap/ic_launcher',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound('alert_bahaya'),
      enableVibration: true,
      // BAHAYA tetap tampil sampai pengguna menanggapi atau membukanya.
      autoCancel: false,
      ongoing: true,
      fullScreenIntent: true,
      vibrationPattern: Int64List.fromList(const [0, 400, 160, 400, 160, 500]),
      styleInformation: BigTextStyleInformation(alert.body),
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      color: const Color(0xFFE11D48),
      ticker: 'PERINGATAN TERRA: ${alert.currentStatus.label}',
      channelBypassDnd: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      enableLights: true,
      ledColor: const Color(0xFFE11D48),
      // FLAG_INSISTENT membuat suara channel diulang selama notifikasi aktif
      // pada perangkat yang mendukungnya.
      additionalFlags: Int32List.fromList(const [_flagInsistent]),
    );
  }
}
