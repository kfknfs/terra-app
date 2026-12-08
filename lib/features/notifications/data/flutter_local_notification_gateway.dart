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
/// Catatan: selain notifikasi lokal ini, pada Android tersedia
/// [TerraMonitorService] (Foreground Service) untuk tetap memantau RTDB saat
/// aplikasi ditutup dari Recent Apps (kecuali bila dihentikan lewat Force Stop).
class FlutterLocalNotificationGateway implements LocalNotificationGateway {
  FlutterLocalNotificationGateway({
    FlutterLocalNotificationsPlugin? plugin,
    this.shouldSuppressDisplay,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String channelId = 'terra_status_alerts';
  static const String channelName = 'Peringatan Status Lereng';
  static const String channelDescription =
      'Notifikasi lokal saat status lereng berubah menjadi WASPADA atau BAHAYA.';

  final FlutterLocalNotificationsPlugin _plugin;
  final bool Function()? shouldSuppressDisplay;
  final StreamController<String?> _tapController =
      StreamController<String?>.broadcast();
  bool _initialized = false;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Stream<String?> get onNotificationTap => _tapController.stream;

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
    } on Object catch (error) {
      debugPrint('TERRA: gagal menyiapkan notifikasi lokal: $error');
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
  Future<void> showStatusAlert(StatusAlertNotification alert) async {
    if (!_isAndroid) {
      return;
    }
    if (shouldSuppressDisplay?.call() == true) {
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

      final androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        icon: '@mipmap/ic_launcher',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        autoCancel: true,
        vibrationPattern: Int64List.fromList(
          isDanger
              ? const [0, 320, 140, 320, 140, 420]
              : const [0, 220, 140, 220],
        ),
        styleInformation: BigTextStyleInformation(alert.body),
        category: isDanger
            ? AndroidNotificationCategory.alarm
            : AndroidNotificationCategory.status,
        visibility: NotificationVisibility.public,
        color: isDanger ? const Color(0xFFE11D48) : const Color(0xFFD97706),
        ticker: 'Peringatan TERRA: ${alert.currentStatus.label}',
      );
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
}
