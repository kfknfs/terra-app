import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/theme/theme_mode_provider.dart';
import 'features/notifications/data/flutter_local_notification_gateway.dart';
import 'features/notifications/providers/notification_providers.dart';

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

      // Cache pembacaan terakhir agar Dashboard masih punya data tersimpan
      // saat ponsel kehilangan koneksi (varian "Koneksi terputus").
      final database = FirebaseDatabase.instance;
      database.setPersistenceEnabled(true);
      await database.ref('realtime').keepSynced(true);
      await database
          .ref('history')
          .orderByChild('timestamp')
          .limitToLast(10)
          .keepSynced(true);
    } catch (error, stackTrace) {
      startupError = error;
      debugPrint('TERRA: gagal menginisialisasi Firebase: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  final notificationGateway = FlutterLocalNotificationGateway();
  await notificationGateway.initialize();

  runApp(
    ProviderScope(
      overrides: [
        themeModeStorageProvider.overrideWithValue(themeModeStorage),
        localNotificationGatewayProvider.overrideWithValue(notificationGateway),
      ],
      child: TerraApp(startupError: startupError),
    ),
  );
}
