import 'status_alert_tracker.dart';

/// Kontrak pengiriman notifikasi lokal agar mudah diuji tanpa plugin native.
abstract interface class LocalNotificationGateway {
  Stream<String?> get onNotificationTap;
  Future<void> initialize();
  Future<bool?> requestPermission();
  Future<void> showStatusAlert(StatusAlertNotification alert);

  /// Membatalkan notifikasi tray WASPADA dan BAHAYA yang masih tampil.
  ///
  /// Dipakai saat pop-up in-app mengambil alih (supaya tidak ada dua sumber
  /// suara) dan saat pengguna menanggapi atau status kembali AMAN.
  Future<void> cancelStatusAlerts();

  /// Menandai apakah pop-up peringatan in-app sedang tampil.
  ///
  /// Implementasi Android memakai flag ini (bersama status lifecycle) untuk
  /// menahan notifikasi tray selama pop-up terlihat, agar suara tidak ganda.
  void setInAppAlarmVisible(bool visible);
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

  @override
  Future<void> cancelStatusAlerts() async {}

  @override
  void setInAppAlarmVisible(bool visible) {}
}
