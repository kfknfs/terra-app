import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/bootstrap/app_bootstrap.dart';
import 'core/config/app_config.dart';
import 'core/theme/theme_mode_provider.dart';
import 'features/ai_agent/domain/ai_draft_storage.dart';
import 'features/ai_agent/data/open_meteo_weather_gateway.dart';
import 'features/ai_agent/providers/ai_agent_providers.dart';
import 'features/ai_agent/providers/geo_companion_providers.dart';
import 'features/dashboard/providers/location_providers.dart';
import 'features/notifications/data/android_background_monitor_gateway.dart';
import 'features/notifications/data/flutter_local_notification_gateway.dart';
import 'features/notifications/domain/background_monitor_gateway.dart';
import 'features/notifications/providers/notification_providers.dart';
import 'features/notifications/providers/warning_sound_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  ThemeModeStorage themeModeStorage = InMemoryThemeModeStorage();
  WarningSoundStorage warningSoundStorage = InMemoryWarningSoundStorage();
  AiDraftStorage aiDraftStorage = InMemoryAiDraftStorage();
  GeoDockStorage geoDockStorage = InMemoryGeoDockStorage();
  DashboardLocationCardStorage locationCardStorage =
      InMemoryDashboardLocationCardStorage();
  BackgroundSetupPromptStorage bgPromptStorage =
      InMemoryBackgroundSetupPromptStorage();

  try {
    final preferences = await SharedPreferences.getInstance();
    themeModeStorage = SharedPreferencesThemeModeStorage(preferences);
    warningSoundStorage = SharedPreferencesWarningSoundStorage(preferences);
    aiDraftStorage = SharedPreferencesAiDraftStorage(preferences);
    geoDockStorage = SharedPreferencesGeoDockStorage(preferences);
    locationCardStorage = SharedPreferencesDashboardLocationCardStorage(
      preferences,
    );
    bgPromptStorage = SharedPreferencesBackgroundSetupPromptStorage(preferences);
  } on Object catch (error) {
    debugPrint('TERRA: gagal memuat preferensi lokal: $error');
  }

  final BackgroundMonitorGateway backgroundMonitorGateway = AppConfig.useMock
      ? const NoopBackgroundMonitorGateway()
      : AndroidBackgroundMonitorGateway();
  // Notifikasi tray memakai channel terpisah, menahan suara ganda saat pop-up
  // in-app terlihat, dan ditahan saat layanan latar sudah memposting alarm.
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
        warningSoundStorageProvider.overrideWithValue(warningSoundStorage),
        aiDraftStorageProvider.overrideWithValue(aiDraftStorage),
        geoDockStorageProvider.overrideWithValue(geoDockStorage),
        dashboardLocationCardStorageProvider.overrideWithValue(
          locationCardStorage,
        ),
        if (!AppConfig.useMock)
          terraWeatherGatewayProvider.overrideWithValue(
            OpenMeteoWeatherGateway(
              locationGateway: AndroidDeviceLocationGateway(),
            ),
          ),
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
