import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/theme/theme_mode_provider.dart';
import 'features/ai_agent/domain/ai_draft_storage.dart';
import 'features/ai_agent/providers/ai_agent_providers.dart';
import 'features/notifications/data/android_background_monitor_gateway.dart';
import 'features/notifications/data/flutter_local_notification_gateway.dart';
import 'features/notifications/domain/background_monitor_gateway.dart';
import 'features/notifications/providers/notification_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Object? startupError;
  ThemeModeStorage themeModeStorage = InMemoryThemeModeStorage();
  AiDraftStorage aiDraftStorage = InMemoryAiDraftStorage();

  try {
    final preferences = await SharedPreferences.getInstance();
    themeModeStorage = SharedPreferencesThemeModeStorage(preferences);
    aiDraftStorage = SharedPreferencesAiDraftStorage(preferences);
  } on Object catch (error) {
    debugPrint('TERRA: gagal memuat preferensi lokal: $error');
  }

  if (AppConfig.useMock) {
    debugPrint('TERRA: mode MOCK aktif, Firebase tidak diinisialisasi.');
  } else {
    try {
      await Firebase.initializeApp();

      // Cache pembacaan terakhir agar Dashboard masih punya data tersimpan
      // saat ponsel kehilangan koneksi (varian "Koneksi terputus").
      // Guard terpisah mencegah error bila TerraMonitorService lebih dulu
      // mengaktifkan persistence di proses yang sama.
      final database = FirebaseDatabase.instance;
      try {
        database.setPersistenceEnabled(true);
      } on Object catch (error) {
        debugPrint('TERRA: persistence Firebase sudah aktif: $error');
      }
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

  final BackgroundMonitorGateway backgroundMonitorGateway = AppConfig.useMock
      ? const NoopBackgroundMonitorGateway()
      : AndroidBackgroundMonitorGateway();
  final notificationGateway = FlutterLocalNotificationGateway(
    shouldSuppressDisplay: () {
      if (AppConfig.useMock ||
          !backgroundMonitorGateway.isMonitoringActiveSync) {
        return false;
      }
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      return lifecycle != null && lifecycle != AppLifecycleState.resumed;
    },
  );
  await notificationGateway.initialize();

  runApp(
    ProviderScope(
      overrides: [
        themeModeStorageProvider.overrideWithValue(themeModeStorage),
        aiDraftStorageProvider.overrideWithValue(aiDraftStorage),
        localNotificationGatewayProvider.overrideWithValue(notificationGateway),
        backgroundMonitorGatewayProvider.overrideWithValue(
          backgroundMonitorGateway,
        ),
      ],
      child: TerraApp(startupError: startupError),
    ),
  );
}
