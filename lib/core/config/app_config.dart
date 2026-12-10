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

  /// Kunci opsional Gemini API dari `--dart-define=GEMINI_API_KEY=...`.
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  /// Model Gemini opsional dari `--dart-define=GEMINI_MODEL=...`.
  static const String geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  );

  /// Benar apabila kunci Gemini disuntikkan saat proses build.
  static bool get hasGeminiApiKey => geminiApiKey.trim().isNotEmpty;

  /// Alamat proxy AI opsional dari `--dart-define=TERRA_AI_PROXY_URL=...`.
  /// Bila diisi, kunci Gemini tidak perlu berada di dalam APK.
  static const String aiProxyUrl = String.fromEnvironment(
    'TERRA_AI_PROXY_URL',
    defaultValue: '',
  );

  static bool get hasAiProxyUrl => aiProxyUrl.trim().isNotEmpty;
}

/// Logika murni pemilihan mode data agar mudah diuji.
///
/// Build rilis selalu memakai repository Firebase, bahkan jika proses build
/// tanpa sengaja menyertakan `--dart-define=USE_MOCK=true`.
bool pilihModeMock({required bool buildRilis, required bool mockDiminta}) {
  return !buildRilis && mockDiminta;
}
