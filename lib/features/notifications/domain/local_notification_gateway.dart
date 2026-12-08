import 'status_alert_tracker.dart';

/// Kontrak pengiriman notifikasi lokal agar mudah diuji tanpa plugin native.
abstract interface class LocalNotificationGateway {
  Stream<String?> get onNotificationTap;
  Future<void> initialize();
  Future<bool?> requestPermission();
  Future<void> showStatusAlert(StatusAlertNotification alert);
}

/// Implementasi tanpa aksi untuk unit/widget test atau lingkungan non-Android.
class NoopLocalNotificationGateway implements LocalNotificationGateway {
  const NoopLocalNotificationGateway();

  @override
  Stream<String?> get onNotificationTap => const Stream<String?>.empty();

  @override
  Future<void> initialize() async {}

  @override
  Future<bool?> requestPermission() async => null;

  @override
  Future<void> showStatusAlert(StatusAlertNotification alert) async {}
}
