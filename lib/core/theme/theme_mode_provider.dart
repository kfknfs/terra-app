import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kunci penyimpanan pilihan tema di [SharedPreferences].
const themeModePreferenceKey = 'terra.theme_mode';

/// Penyimpanan pilihan tema yang bisa diganti saat pengujian.
abstract interface class ThemeModeStorage {
  /// Pilihan tersimpan, atau [ThemeMode.system] bila belum pernah memilih.
  ThemeMode read();

  /// Menyimpan pilihan baru.
  Future<void> write(ThemeMode mode);
}

/// Penyimpanan sementara untuk pengujian dan sebagai fallback bila
/// [SharedPreferences] gagal disiapkan.
class InMemoryThemeModeStorage implements ThemeModeStorage {
  InMemoryThemeModeStorage([this._mode = ThemeMode.system]);

  ThemeMode _mode;

  @override
  ThemeMode read() => _mode;

  @override
  Future<void> write(ThemeMode mode) async {
    _mode = mode;
  }
}

/// Penyimpanan pilihan tema di [SharedPreferences].
///
/// Nilai dimuat sinkron karena instance [SharedPreferences] sudah disiapkan
/// sebelum `runApp`, sehingga tidak ada kedipan tema saat aplikasi dibuka.
class SharedPreferencesThemeModeStorage implements ThemeModeStorage {
  SharedPreferencesThemeModeStorage(this._preferences);

  final SharedPreferences _preferences;

  @override
  ThemeMode read() {
    return _themeModeFromName(_preferences.getString(themeModePreferenceKey));
  }

  @override
  Future<void> write(ThemeMode mode) {
    if (mode == ThemeMode.system) {
      return _preferences.remove(themeModePreferenceKey);
    }

    return _preferences.setString(themeModePreferenceKey, mode.name);
  }
}

ThemeMode _themeModeFromName(String? value) {
  return switch (value) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
}

/// Storage aktif. `main()` menggantinya dengan storage SharedPreferences.
final themeModeStorageProvider = Provider<ThemeModeStorage>((ref) {
  return InMemoryThemeModeStorage();
});

/// Pengelola tema aplikasi: terang, gelap, atau mengikuti sistem.
final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.read(themeModeStorageProvider).read();

  /// Menyimpan dan mengaktifkan [ThemeMode] tertentu (`light`, `dark`, `system`).
  Future<void> setMode(ThemeMode mode) async {
    if (state == mode) {
      return;
    }
    state = mode;
    await ref.read(themeModeStorageProvider).write(mode);
  }

  /// Berpindah ke tema kebalikan dari yang sedang tampil.
  ///
  /// Saat mode mengikuti sistem, acuannya adalah brightness perangkat agar
  /// hasil ketukan selalu kebalikan dari tampilan saat itu.
  Future<void> toggle() async {
    final next = _currentBrightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;

    state = next;
    await ref.read(themeModeStorageProvider).write(next);
  }

  Brightness get _currentBrightness {
    return switch (state) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness,
    };
  }
}
