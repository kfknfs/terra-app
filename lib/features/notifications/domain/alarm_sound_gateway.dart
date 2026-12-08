/// Kontrak pemutar suara peringatan in-app untuk status WASPADA dan BAHAYA.
///
/// Implementasi wajib menelan (try/catch) setiap kegagalan plugin audio agar
/// aplikasi tidak pernah crash karena masalah pemutaran suara. Semua method
/// bersifat idempoten dan aman dipanggil berulang.
abstract interface class AlarmSoundGateway {
  /// Memutar suara WASPADA satu kali.
  ///
  /// Suara yang sedang berjalan dihentikan lebih dulu agar tidak menumpuk.
  Future<void> playWaspada();

  /// Memulai loop suara BAHAYA.
  ///
  /// Bila loop sudah aktif, pemanggilan berikutnya tidak membuat pemutar baru.
  Future<void> startBahayaLoop();

  /// Menghentikan seluruh suara (WASPADA maupun loop BAHAYA).
  Future<void> stop();

  /// Melepaskan seluruh sumber daya pemutar. Tidak boleh dipanggil ulang.
  Future<void> dispose();
}

/// Implementasi tanpa aksi untuk unit/widget test atau lingkungan non-Android.
class NoopAlarmSoundGateway implements AlarmSoundGateway {
  const NoopAlarmSoundGateway();

  @override
  Future<void> playWaspada() async {}

  @override
  Future<void> startBahayaLoop() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}
