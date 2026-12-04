import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/theme/theme_mode_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Object? startupError;
  ThemeModeStorage themeModeStorage = InMemoryThemeModeStorage();

  try {
    final preferences = await SharedPreferences.getInstance();
    themeModeStorage = SharedPreferencesThemeModeStorage(preferences);
  } on Object catch (error) {
    debugPrint('TERRA: gagal memuat pilihan tema tersimpan: $error');
  }

  if (AppConfig.useMock) {
    debugPrint('TERRA: mode MOCK aktif, Firebase tidak diinisialisasi.');
  } else {
    try {
      await Firebase.initializeApp();
    } catch (error, stackTrace) {
      startupError = error;
      debugPrint('TERRA: gagal menginisialisasi Firebase: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  runApp(
    ProviderScope(
      overrides: [themeModeStorageProvider.overrideWithValue(themeModeStorage)],
      child: TerraApp(startupError: startupError),
    ),
  );
}
