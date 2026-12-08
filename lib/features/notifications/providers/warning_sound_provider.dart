import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kunci penyimpanan toggle "Suara Peringatan".
///
/// Sengaja bersifat global per perangkat (TANPA prefiks UID/email) sehingga
/// berlaku untuk semua akun yang login di perangkat ini.
const warningSoundPreferenceKey = 'warning_sound_enabled';

/// Penyimpanan status toggle suara yang bisa diganti saat pengujian.
abstract interface class WarningSoundStorage {
  /// Nilai tersimpan, atau `true` bila belum pernah diubah.
  bool read();

  /// Menyimpan status baru.
  Future<void> write(bool enabled);
}

/// Penyimpanan sementara untuk pengujian dan fallback bila
/// [SharedPreferences] gagal disiapkan.
class InMemoryWarningSoundStorage implements WarningSoundStorage {
  InMemoryWarningSoundStorage([this._enabled = true]);

  bool _enabled;

  @override
  bool read() => _enabled;

  @override
  Future<void> write(bool enabled) async {
    _enabled = enabled;
  }
}

/// Penyimpanan status toggle di [SharedPreferences].
///
/// Nilai dibaca sinkron karena instance [SharedPreferences] sudah disiapkan
/// sebelum `runApp`, sehingga tidak ada kedipan status saat aplikasi dibuka.
class SharedPreferencesWarningSoundStorage implements WarningSoundStorage {
  SharedPreferencesWarningSoundStorage(this._preferences);

  final SharedPreferences _preferences;

  @override
  bool read() {
    return _preferences.getBool(warningSoundPreferenceKey) ?? true;
  }

  @override
  Future<void> write(bool enabled) {
    return _preferences.setBool(warningSoundPreferenceKey, enabled);
  }
}

/// Storage aktif. `main()` menggantinya dengan storage SharedPreferences.
final warningSoundStorageProvider = Provider<WarningSoundStorage>((ref) {
  return InMemoryWarningSoundStorage();
});

/// Status toggle "Suara Peringatan" in-app, default aktif.
///
/// Catatan: toggle ini HANYA mematikan suara in-app (pemutar audio). Pop-up
/// visual dan haptic tetap aktif. Suara notifikasi tray mengikuti
/// channel/pengaturan sistem Android, bukan toggle ini.
///
/// Penghentian loop BAHAYA saat toggle dimatikan ditangani lapisan integrasi
/// (`MainShell`) yang mendengarkan provider ini lalu memanggil
/// `AlarmSoundGateway.stop()`. Dengan begitu controller tetap ringan dan bebas
/// plugin native saat diuji.
final warningSoundEnabledProvider =
    NotifierProvider<WarningSoundController, bool>(WarningSoundController.new);

class WarningSoundController extends Notifier<bool> {
  @override
  bool build() => ref.read(warningSoundStorageProvider).read();

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    await ref.read(warningSoundStorageProvider).write(enabled);
  }

  Future<void> toggle() => setEnabled(!state);
}
