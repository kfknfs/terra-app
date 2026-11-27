import 'package:flutter/foundation.dart';

/// Konfigurasi global aplikasi.
abstract final class AppConfig {
  /// Nilai ini hanya dapat diubah lewat `--dart-define=USE_MOCK=true`.
  static const bool _mockDiminta = bool.fromEnvironment(
    'USE_MOCK',
    defaultValue: false,
  );

  /// Mode mock tidak pernah boleh aktif pada build rilis.
  static bool get useMock =>
      pilihModeMock(buildRilis: kReleaseMode, mockDiminta: _mockDiminta);
}

/// Logika murni pemilihan mode data agar mudah diuji.
///
/// Build rilis selalu memakai repository Firebase, bahkan jika proses build
/// tanpa sengaja menyertakan `--dart-define=USE_MOCK=true`.
bool pilihModeMock({required bool buildRilis, required bool mockDiminta}) {
  return !buildRilis && mockDiminta;
}
