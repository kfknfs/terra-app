import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/bootstrap/app_bootstrap.dart';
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

  ThemeModeStorage themeModeStorage = InMemoryThemeModeStorage();
  AiDraftStorage aiDraftStorage = InMemoryAiDraftStorage();
  BackgroundSetupPromptStorage bgPromptStorage =
      InMemoryBackgroundSetupPromptStorage();

  try {
    final preferences = await SharedPreferences.getInstance();
    themeModeStorage = SharedPreferencesThemeModeStorage(preferences);
    aiDraftStorage = SharedPreferencesAiDraftStorage(preferences);
    bgPromptStorage = SharedPreferencesBackgroundSetupPromptStorage(preferences);
  } on Object catch (error) {
    debugPrint('TERRA: gagal memuat preferensi lokal: $error');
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

  runApp(
    ProviderScope(
      overrides: [
        themeModeStorageProvider.overrideWithValue(themeModeStorage),
        aiDraftStorageProvider.overrideWithValue(aiDraftStorage),
        backgroundSetupPromptStorageProvider.overrideWithValue(bgPromptStorage),
        localNotificationGatewayProvider.overrideWithValue(notificationGateway),
        backgroundMonitorGatewayProvider.overrideWithValue(
          backgroundMonitorGateway,
        ),
      ],
      child: TerraApp(
        bootstrapTask: (onStage) => initializeTerraServices(
          notificationGateway: notificationGateway,
          onStage: onStage,
        ),
      ),
    ),
  );
}
