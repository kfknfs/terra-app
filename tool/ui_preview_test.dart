import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/bootstrap/terra_splash_gate.dart';
import 'package:terra/core/config/threshold_config.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/core/theme/terra_palette.dart';
import 'package:terra/core/theme/theme_mode_provider.dart';
import 'package:terra/features/about/presentation/about_screen.dart';
import 'package:terra/features/ai_agent/domain/terra_ai_gateway.dart';
import 'package:terra/features/ai_agent/domain/geo_actions.dart';
import 'package:terra/features/ai_agent/domain/geo_motion_spec.dart';
import 'package:terra/features/ai_agent/domain/geo_weather.dart';
import 'package:terra/features/ai_agent/domain/terra_local_advisor.dart';
import 'package:terra/features/ai_agent/presentation/widgets/geo_annotation_overlay.dart';
import 'package:terra/features/ai_agent/presentation/widgets/geo_living_mascot.dart';
import 'package:terra/features/ai_agent/providers/geo_companion_providers.dart';
import 'package:terra/features/auth/domain/app_user.dart';
import 'package:terra/features/ai_agent/domain/terra_ai_models.dart';
import 'package:terra/features/ai_agent/presentation/ai_agent_screen.dart';
import 'package:terra/features/ai_agent/providers/ai_agent_providers.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/auth/presentation/login_screen.dart';
import 'package:terra/features/auth/providers/auth_providers.dart';
import 'package:terra/features/dashboard/domain/dashboard_condition.dart';
import 'package:terra/features/dashboard/domain/dashboard_repository.dart';
import 'package:terra/features/dashboard/domain/dashboard_view_state.dart';
import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/presentation/dashboard_screen.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/history/data/mock_history_repository.dart';
import 'package:terra/features/history/presentation/history_screen.dart';
import 'package:terra/features/history/providers/history_providers.dart';
import 'package:terra/features/notifications/domain/alarm_sound_gateway.dart';
import 'package:terra/features/notifications/domain/background_monitor_gateway.dart';
import 'package:terra/features/notifications/domain/status_alert_tracker.dart';
import 'package:terra/features/notifications/presentation/status_alarm_dialog.dart';
import 'package:terra/features/notifications/providers/notification_providers.dart';
import 'package:terra/features/notifications/providers/warning_sound_provider.dart';
import 'package:terra/features/shell/presentation/widgets/terra_bottom_nav.dart';
import 'package:terra/features/updater/domain/app_update_info.dart';
import 'package:terra/features/updater/presentation/app_update_dialog.dart';
import 'package:terra/features/updater/providers/app_update_providers.dart';

final DateTime _previewNow = DateTime(2026, 11, 20, 14, 32, 7);
bool _fontsLoaded = false;

Directory? _findMaterialFontsDir() {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null && flutterRoot.isNotEmpty) {
    final candidate = Directory(
      '$flutterRoot${Platform.pathSeparator}bin'
      '${Platform.pathSeparator}cache'
      '${Platform.pathSeparator}artifacts'
      '${Platform.pathSeparator}material_fonts',
    );
    if (candidate.existsSync()) {
      return candidate;
    }
  }

  var current = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++) {
    final direct = Directory(
      '${current.path}${Platform.pathSeparator}artifacts'
      '${Platform.pathSeparator}material_fonts',
    );
    if (direct.existsSync()) {
      return direct;
    }

    final fromRoot = Directory(
      '${current.path}${Platform.pathSeparator}bin'
      '${Platform.pathSeparator}cache'
      '${Platform.pathSeparator}artifacts'
      '${Platform.pathSeparator}material_fonts',
    );
    if (fromRoot.existsSync()) {
      return fromRoot;
    }

    final parent = current.parent;
    if (parent.path == current.path) {
      break;
    }
    current = parent;
  }

  return null;
}

Future<void> _loadRealFonts() async {
  if (_fontsLoaded) {
    return;
  }

  final fontDir = _findMaterialFontsDir();
  if (fontDir == null) {
    return;
  }

  final sep = Platform.pathSeparator;
  final roboto = FontLoader('Roboto');
  final monospace = FontLoader('monospace');
  var hasRoboto = false;
  var hasMonospace = false;
  for (final name in [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
    'roboto-black.ttf',
  ]) {
    final file = File('${fontDir.path}$sep$name');
    if (file.existsSync()) {
      final bytes = file.readAsBytesSync();
      roboto.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      hasRoboto = true;
      if (name != 'roboto-black.ttf') {
        monospace.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
        hasMonospace = true;
      }
    }
  }
  if (hasRoboto) {
    await roboto.load();
  }
  if (hasMonospace) {
    await monospace.load();
  }

  final iconFile = File('${fontDir.path}${sep}materialicons-regular.otf');
  if (iconFile.existsSync()) {
    final icons = FontLoader('MaterialIcons');
    final bytes = iconFile.readAsBytesSync();
    icons.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    await icons.load();
  }

  Future<void> loadBundle(String family, List<String> files) async {
    final loader = FontLoader(family);
    var loadedAny = false;
    for (final name in files) {
      final f = File('assets${sep}fonts$sep$name');
      if (f.existsSync()) {
        final bytes = f.readAsBytesSync();
        loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
        loadedAny = true;
      }
    }
    if (loadedAny) {
      await loader.load();
    }
  }

  await loadBundle('IBMPlexSans', const [
    'IBMPlexSans-Regular.ttf',
    'IBMPlexSans-Medium.ttf',
    'IBMPlexSans-SemiBold.ttf',
    'IBMPlexSans-Bold.ttf',
  ]);
  await loadBundle('JetBrainsMono', const [
    'JetBrainsMono-Regular.ttf',
    'JetBrainsMono-Medium.ttf',
    'JetBrainsMono-SemiBold.ttf',
    'JetBrainsMono-Bold.ttf',
  ]);

  _fontsLoaded = true;
}

Future<void> _pumpAndWarm(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 30));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 80)),
  );
  await tester.pump(const Duration(milliseconds: 160));
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump(const Duration(milliseconds: 120));
}

void _configurePhoneViewport(WidgetTester tester, {double height = 1600}) {
  tester.view.physicalSize = Size(720, height);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _StaticDashboardRepository implements DashboardRepository {
  const _StaticDashboardRepository({
    this.status = TerraStatus.aman,
    this.connected = true,
    this.age = Duration.zero,
    this.waiting = false,
  });

  final TerraStatus status;
  final bool connected;
  final Duration age;
  final bool waiting;

  @override
  Stream<bool> watchConnection() => Stream<bool>.value(connected);

  @override
  Stream<Duration> watchServerTimeOffset() =>
      Stream<Duration>.value(Duration.zero);

  @override
  Stream<RealtimeTelemetry?> watchTelemetry() async* {
    if (waiting) {
      yield null;
      return;
    }

    final anchor = _previewNow.subtract(age);
    for (var i = 30; i >= 0; i--) {
      final timestamp = anchor.subtract(Duration(seconds: i * 10));
      yield _readingFor(status, timestamp, phase: i);
    }
  }

  @override
  Future<void> retry() async {}

  @override
  void dispose() {}

  static RealtimeTelemetry _readingFor(
    TerraStatus status,
    DateTime timestamp, {
    required int phase,
  }) {
    final (baseRoll, basePitch, baseMoisture, baseVibration, baseTemp, baseAirHum) =
        switch (status) {
          TerraStatus.aman => (-2.3, 12.6, 45.2, 0.02, 28.4, 71.0),
          TerraStatus.waspada => (8.4, 21.7, 62.5, 0.18, 29.1, 78.0),
          TerraStatus.bahaya => (14.2, 34.8, 83.1, 0.46, 27.8, 86.0),
        };

    final wobble = phase == 0 ? 0.0 : math.sin(phase * 0.45);
    final roll = baseRoll + wobble * 0.35;
    final pitch = basePitch + wobble * 0.45;
    final moisture = (baseMoisture + wobble * 1.4).clamp(0.0, 100.0).toDouble();
    final vibration = math.max(0.0, baseVibration + wobble * 0.015).toDouble();
    final airTemp = baseTemp + wobble * 0.12;
    final airHumidity = (baseAirHum + wobble * 0.6).clamp(0.0, 100.0).toDouble();
    final soilRawAdc =
        (4095 - (moisture / 100.0) * (4095 - 800)).round().clamp(800, 4095);
    final soilZone = soilRawAdc < ThresholdConfig.soilBasahMaxAdc
        ? TerraSoilZone.basah
        : (soilRawAdc < ThresholdConfig.soilLembapMaxAdc
              ? TerraSoilZone.lembap
              : TerraSoilZone.kering);
    final baseTilt3d = switch (status) {
      TerraStatus.aman => 1.2,
      TerraStatus.waspada => 8.6,
      TerraStatus.bahaya => 18.4,
    };
    final tilt3d = math.max(0.0, baseTilt3d + wobble * 0.25);
    final tiltMed2s = math.max(0.0, tilt3d - 0.3);

    return RealtimeTelemetry(
      status: status,
      roll: roll,
      pitch: pitch,
      tilt3d: tilt3d,
      tiltMed2s: tiltMed2s,
      moisture: moisture,
      soilRawAdc: soilRawAdc,
      soilZone: soilZone,
      vibrationDelta: vibration,
      airTemp: airTemp,
      airHumidity: airHumidity,
      ledBlue: status == TerraStatus.aman ? 1 : 0,
      ledYellow: status == TerraStatus.waspada ? 1 : 0,
      ledRed: status == TerraStatus.bahaya ? 1 : 0,
      buzzerActive: status == TerraStatus.aman ? 0 : 1,
      sensorFault: false,
      timestamp: timestamp.millisecondsSinceEpoch,
    );
  }
}

Widget _shellPreviewApp({
  required ThemeData theme,
  required int navIndex,
  required Widget body,
  required DashboardRepository dashboardRepository,
  MockAuthRepository? authRepository,
  MockHistoryRepository? historyRepository,
  ThemeModeStorage? themeModeStorage,
  StatusAlertNotification? notificationOverlay,
  StatusAlertNotification? popupAlarmOverlay,
  BackgroundMonitorGateway? backgroundMonitorGateway,
  TerraAiGateway? aiGateway,
  AiAgentState? aiInitialState,
  GeoCompanionState? geoInitialState,
  bool showAboutBadge = false,
  Widget? customOverlay,
}) {
  return ProviderScope(
    overrides: [
      dashboardRepositoryProvider.overrideWithValue(dashboardRepository),
      clockProvider.overrideWithValue(() => _previewNow),
      if (authRepository != null)
        authRepositoryProvider.overrideWithValue(authRepository),
      if (historyRepository != null)
        historyRepositoryProvider.overrideWithValue(historyRepository),
      if (themeModeStorage != null)
        themeModeStorageProvider.overrideWithValue(themeModeStorage),
      if (backgroundMonitorGateway != null)
        backgroundMonitorGatewayProvider.overrideWithValue(
          backgroundMonitorGateway,
        ),
      alarmSoundGatewayProvider.overrideWithValue(
        const NoopAlarmSoundGateway(),
      ),
      warningSoundStorageProvider.overrideWithValue(
        InMemoryWarningSoundStorage(),
      ),
      if (aiGateway != null) terraAiGatewayProvider.overrideWithValue(aiGateway),
      if (aiInitialState != null)
        aiAgentControllerProvider.overrideWith(
          () => _PreviewAiAgentController(aiInitialState),
        ),
      if (geoInitialState != null)
        geoCompanionControllerProvider.overrideWith(
          () => _PreviewGeoCompanionController(geoInitialState),
        ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: Builder(
        builder: (context) {
          final palette = TerraPalette.of(context);
          final scaffold = Scaffold(
            backgroundColor: palette.background,
            body: body,
            bottomNavigationBar: TerraBottomNavigationBar(
              index: navIndex,
              showAboutBadge: showAboutBadge,
              onChanged: (_) {},
            ),
          );
          if (customOverlay != null) {
            return Stack(
              children: [
                scaffold,
                Positioned.fill(
                  child: IgnorePointer(
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: 0.64),
                    ),
                  ),
                ),
                Center(child: customOverlay),
              ],
            );
          }
          if (popupAlarmOverlay != null) {
            return _withPopupAlarmOverlay(
              scaffold,
              popupAlarmOverlay,
              isOnDashboard: navIndex == 0,
            );
          }
          if (notificationOverlay == null) {
            return scaffold;
          }
          return _withNotificationOverlay(scaffold, notificationOverlay);
        },
      ),
    ),
  );
}

StatusAlertNotification _buildNotificationAlert(
  TerraStatus from,
  TerraStatus to,
) {
  final tracker = StatusAlertTracker();
  DashboardViewState liveFor(TerraStatus status) => DashboardViewState(
    condition: switch (status) {
      TerraStatus.aman => DashboardCondition.aman,
      TerraStatus.waspada => DashboardCondition.waspada,
      TerraStatus.bahaya => DashboardCondition.bahaya,
    },
    serverNow: _previewNow,
    telemetry: _StaticDashboardRepository._readingFor(
      status,
      _previewNow,
      phase: 0,
    ),
  );

  tracker.evaluate(liveFor(from));
  return tracker.evaluate(liveFor(to))!;
}

StatusAlertNotification _buildColdStartAlert(TerraStatus status) {
  final tracker = StatusAlertTracker();
  final liveState = DashboardViewState(
    condition: switch (status) {
      TerraStatus.aman => DashboardCondition.aman,
      TerraStatus.waspada => DashboardCondition.waspada,
      TerraStatus.bahaya => DashboardCondition.bahaya,
    },
    serverNow: _previewNow,
    telemetry: _StaticDashboardRepository._readingFor(
      status,
      _previewNow,
      phase: 0,
    ),
  );
  return tracker.evaluateDetailed(liveState).popupAlert!;
}

Widget _withPopupAlarmOverlay(
  Widget screen,
  StatusAlertNotification alert, {
  required bool isOnDashboard,
}) {
  return Stack(
    children: [
      screen,
      Positioned.fill(
        child: IgnorePointer(
          child: ColoredBox(color: Colors.black.withValues(alpha: 0.72)),
        ),
      ),
      Center(
        child: StatusAlarmDialog(
          alertOverride: alert,
          isOnDashboard: isOnDashboard,
        ),
      ),
    ],
  );
}

Widget _withNotificationOverlay(Widget screen, StatusAlertNotification alert) {
  return Stack(
    children: [
      screen,
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: 235,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.72),
                  Colors.black.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
      ),
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: _AndroidNotificationOverlay(alert: alert),
      ),
    ],
  );
}

class _AndroidNotificationOverlay extends StatelessWidget {
  const _AndroidNotificationOverlay({required this.alert});

  final StatusAlertNotification alert;

  @override
  Widget build(BuildContext context) {
    final isDanger = alert.currentStatus == TerraStatus.bahaya;
    final accent = isDanger ? const Color(0xFFE11D48) : const Color(0xFFD97706);

    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  const Text(
                    '14:32',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFF1F5F9),
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.signal_cellular_alt_rounded,
                    size: 13,
                    color: Color(0xFFE2E8F0),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.wifi_rounded,
                    size: 13,
                    color: Color(0xFFE2E8F0),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.battery_5_bar_rounded,
                    size: 14,
                    color: Color(0xFFE2E8F0),
                  ),
                  const SizedBox(width: 3),
                  const Text(
                    '92%',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFE2E8F0),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: const Color(0xFF182235),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: accent.withValues(alpha: 0.55),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.48),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.asset(
                          'assets/images/Logo.png',
                          width: 20,
                          height: 20,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'TERRA · Peringatan Status Lereng · baru saja',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_up_rounded,
                        size: 18,
                        color: Color(0xFF94A3B8),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Icon(
                          isDanger
                              ? Icons.error_outline_rounded
                              : Icons.warning_amber_rounded,
                          size: 20,
                          color: accent,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              alert.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.2,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFF8FAFC),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              alert.body,
                              style: const TextStyle(
                                fontSize: 11.5,
                                height: 1.4,
                                color: Color(0xFFCBD5E1),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _NotifMetaChip(
                        label: 'Channel: terra_status_alerts',
                        accent: accent,
                      ),
                      _NotifMetaChip(
                        label: 'ID #${alert.id}',
                        accent: accent,
                      ),
                      _NotifMetaChip(
                        label: 'Importance.max',
                        accent: accent,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotifMetaChip extends StatelessWidget {
  const _NotifMetaChip({required this.label, required this.accent});

  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.32)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9.5,
          height: 1,
          fontWeight: FontWeight.w600,
          color: Color.lerp(accent, Colors.white, 0.35),
        ),
      ),
    );
  }
}

void main() {
  const user = MockAuthRepository.mockUser;

  testWidgets('render preview Dashboard AMAN (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester, height: 2160);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.aman);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 0,
        body: const DashboardScreen(user: user),
        dashboardRepository: dashRepo,
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/dashboard_aman_dark.png'),
    );
  });

  testWidgets('render preview Dashboard AMAN (Terang)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester, height: 2160);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.aman);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.light,
        navIndex: 0,
        body: const DashboardScreen(user: user),
        dashboardRepository: dashRepo,
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/dashboard_aman_light.png'),
    );
  });

  testWidgets('render preview Dashboard BAHAYA (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester, height: 2160);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.bahaya);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 0,
        body: const DashboardScreen(user: user),
        dashboardRepository: dashRepo,
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/dashboard_bahaya_dark.png'),
    );
  });

  testWidgets('render preview Dashboard BAHAYA (Terang)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester, height: 2160);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.bahaya);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.light,
        navIndex: 0,
        body: const DashboardScreen(user: user),
        dashboardRepository: dashRepo,
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/dashboard_bahaya_light.png'),
    );
  });

  testWidgets('render preview Dashboard Data usang (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester, height: 3700);
    const dashRepo = _StaticDashboardRepository(
      status: TerraStatus.waspada,
      age: Duration(minutes: 3),
    );

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 0,
        body: const DashboardScreen(user: user),
        dashboardRepository: dashRepo,
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/dashboard_usang_dark.png'),
    );
  });

  testWidgets('render preview Dashboard Koneksi terputus (Gelap)', (
    tester,
  ) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester, height: 3840);
    const dashRepo = _StaticDashboardRepository(
      status: TerraStatus.waspada,
      connected: false,
      age: Duration(minutes: 3),
    );

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 0,
        body: const DashboardScreen(user: user),
        dashboardRepository: dashRepo,
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/dashboard_offline_dark.png'),
    );
  });

  testWidgets('render preview Dashboard Menunggu data (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester, height: 2920);
    const dashRepo = _StaticDashboardRepository(waiting: true);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 0,
        body: const DashboardScreen(user: user),
        dashboardRepository: dashRepo,
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/dashboard_menunggu_dark.png'),
    );
  });

  testWidgets('render preview Riwayat (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository();
    final histRepo = MockHistoryRepository(anchor: _previewNow);
    addTearDown(histRepo.dispose);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 1,
        body: const HistoryScreen(user: user),
        dashboardRepository: dashRepo,
        historyRepository: histRepo,
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/riwayat_dark.png'),
    );
  });

  testWidgets('render preview Riwayat (Terang)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository();
    final histRepo = MockHistoryRepository(anchor: _previewNow);
    addTearDown(histRepo.dispose);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.light,
        navIndex: 1,
        body: const HistoryScreen(user: user),
        dashboardRepository: dashRepo,
        historyRepository: histRepo,
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/riwayat_light.png'),
    );
  });

  testWidgets('render preview Tentang (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository();
    final authRepo = MockAuthRepository(initialUser: user);
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 2,
        body: const AboutScreen(user: user),
        dashboardRepository: dashRepo,
        authRepository: authRepo,
        themeModeStorage: InMemoryThemeModeStorage(ThemeMode.dark),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/tentang_dark.png'),
    );
  });

  testWidgets('render preview Tentang (Terang)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository();
    final authRepo = MockAuthRepository(initialUser: user);
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.light,
        navIndex: 2,
        body: const AboutScreen(user: user),
        dashboardRepository: dashRepo,
        authRepository: authRepo,
        themeModeStorage: InMemoryThemeModeStorage(ThemeMode.light),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/tentang_light.png'),
    );
  });

  testWidgets('render preview Tentang Background Monitor (Gelap)', (
    tester,
  ) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository();
    final authRepo = MockAuthRepository(initialUser: user);
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 2,
        body: const AboutScreen(user: user),
        dashboardRepository: dashRepo,
        authRepository: authRepo,
        themeModeStorage: InMemoryThemeModeStorage(ThemeMode.dark),
        backgroundMonitorGateway: const NoopBackgroundMonitorGateway(
          initialStatus: BackgroundMonitorStatus(
            isSupported: true,
            isRunning: true,
            monitorEnabled: true,
            notificationsEnabled: true,
            overlayEnabled: false,
            fullScreenIntentEnabled: false,
            ignoringBatteryOptimizations: true,
            androidSdkInt: 34,
          ),
        ),
      ),
    );
    await _pumpAndWarm(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -450));
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/tentang_bg_monitor_dark.png'),
    );
  });

  testWidgets('render preview Tentang Background Monitor (Terang)', (
    tester,
  ) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository();
    final authRepo = MockAuthRepository(initialUser: user);
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.light,
        navIndex: 2,
        body: const AboutScreen(user: user),
        dashboardRepository: dashRepo,
        authRepository: authRepo,
        themeModeStorage: InMemoryThemeModeStorage(ThemeMode.light),
        backgroundMonitorGateway: const NoopBackgroundMonitorGateway(
          initialStatus: BackgroundMonitorStatus(
            isSupported: true,
            isRunning: true,
            monitorEnabled: true,
            notificationsEnabled: true,
            overlayEnabled: true,
            fullScreenIntentEnabled: true,
            ignoringBatteryOptimizations: false,
            androidSdkInt: 34,
          ),
        ),
      ),
    );
    await _pumpAndWarm(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -450));
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/tentang_bg_monitor_light.png'),
    );
  });

  testWidgets('render preview Floating Geo Chat Sheet (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester, height: 1520);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.waspada);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 0,
        body: _geoChatSheetBody(user),
        dashboardRepository: dashRepo,
        aiInitialState: _previewForecastState(),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/geo_chat_sheet_dark.png'),
    );
  });

  testWidgets('render preview Floating Geo Chat Sheet (Terang)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester, height: 1520);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.waspada);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.light,
        navIndex: 0,
        body: _geoChatSheetBody(user),
        dashboardRepository: dashRepo,
        aiInitialState: _previewForecastState(),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/geo_chat_sheet_light.png'),
    );
  });

  testWidgets('render preview Floating Geo Dashboard (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester, height: 1520);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.aman);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 0,
        body: _geoDockBody(user),
        dashboardRepository: dashRepo,
        geoInitialState: const GeoCompanionState(
          whisperText: 'Cek cuaca GPS...',
        ),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/geo_dock_dark.png'),
    );
  });

  testWidgets('render preview Floating Geo Dashboard (Terang)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester, height: 1520);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.aman);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.light,
        navIndex: 0,
        body: _geoDockBody(user),
        dashboardRepository: dashRepo,
        geoInitialState: const GeoCompanionState(
          whisperText: 'Cek cuaca GPS...',
        ),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/geo_dock_light.png'),
    );
  });

  testWidgets('render preview Floating Geo Anotasi Coretan (Gelap)', (
    tester,
  ) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester, height: 1520);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.aman);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 0,
        body: _geoGuideBody(user),
        dashboardRepository: dashRepo,
        geoInitialState: _previewGuideState(),
      ),
    );
    await _pumpAndWarm(tester);
    await _pumpGeoGuide(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/geo_annotation_dark.png'),
    );
  });

  testWidgets('render preview Floating Geo Anotasi Coretan (Terang)', (
    tester,
  ) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester, height: 1520);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.aman);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.light,
        navIndex: 0,
        body: _geoGuideBody(user),
        dashboardRepository: dashRepo,
        geoInitialState: _previewGuideState(),
      ),
    );
    await _pumpAndWarm(tester);
    await _pumpGeoGuide(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/geo_annotation_light.png'),
    );
  });

  testWidgets('render preview Login (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    final authRepo = MockAuthRepository();
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          themeModeStorageProvider.overrideWithValue(
            InMemoryThemeModeStorage(ThemeMode.dark),
          ),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: ref.watch(themeModeProvider),
              home: const LoginScreen(),
            );
          },
        ),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/login_dark.png'),
    );
  });

  testWidgets('render preview Login (Terang)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    final authRepo = MockAuthRepository();
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          themeModeStorageProvider.overrideWithValue(
            InMemoryThemeModeStorage(ThemeMode.light),
          ),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: ref.watch(themeModeProvider),
              home: const LoginScreen(),
            );
          },
        ),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/login_light.png'),
    );
  });

  testWidgets('render preview Notifikasi WASPADA (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.waspada);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 0,
        body: const DashboardScreen(user: user),
        dashboardRepository: dashRepo,
        notificationOverlay: _buildNotificationAlert(
          TerraStatus.aman,
          TerraStatus.waspada,
        ),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/notif_waspada_dark.png'),
    );
  });

  testWidgets('render preview Notifikasi BAHAYA (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.bahaya);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 0,
        body: const DashboardScreen(user: user),
        dashboardRepository: dashRepo,
        notificationOverlay: _buildNotificationAlert(
          TerraStatus.waspada,
          TerraStatus.bahaya,
        ),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/notif_bahaya_dark.png'),
    );
  });

  testWidgets('render preview Notifikasi Lintas Tab Riwayat (Gelap)', (
    tester,
  ) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.bahaya);
    final histRepo = MockHistoryRepository(anchor: _previewNow);
    addTearDown(histRepo.dispose);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 1,
        body: const HistoryScreen(user: user),
        dashboardRepository: dashRepo,
        historyRepository: histRepo,
        notificationOverlay: _buildNotificationAlert(
          TerraStatus.waspada,
          TerraStatus.bahaya,
        ),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/notif_riwayat_bahaya_dark.png'),
    );
  });

  testWidgets('render preview Pop-Up Alarm WASPADA (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.waspada);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 0,
        body: const DashboardScreen(user: user),
        dashboardRepository: dashRepo,
        popupAlarmOverlay: _buildNotificationAlert(
          TerraStatus.aman,
          TerraStatus.waspada,
        ),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/popup_alarm_waspada_dark.png'),
    );
  });

  testWidgets('render preview Pop-Up Alarm BAHAYA (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.bahaya);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 0,
        body: const DashboardScreen(user: user),
        dashboardRepository: dashRepo,
        popupAlarmOverlay: _buildNotificationAlert(
          TerraStatus.waspada,
          TerraStatus.bahaya,
        ),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/popup_alarm_bahaya_dark.png'),
    );
  });

  testWidgets('render preview Pop-Up Alarm BAHAYA (Terang)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.bahaya);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.light,
        navIndex: 0,
        body: const DashboardScreen(user: user),
        dashboardRepository: dashRepo,
        popupAlarmOverlay: _buildNotificationAlert(
          TerraStatus.waspada,
          TerraStatus.bahaya,
        ),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/popup_alarm_bahaya_light.png'),
    );
  });

  testWidgets('render preview Pop-Up Alarm Lintas Tab Riwayat (Gelap)', (
    tester,
  ) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.bahaya);
    final histRepo = MockHistoryRepository(anchor: _previewNow);
    addTearDown(histRepo.dispose);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 1,
        body: const HistoryScreen(user: user),
        dashboardRepository: dashRepo,
        historyRepository: histRepo,
        popupAlarmOverlay: _buildNotificationAlert(
          TerraStatus.waspada,
          TerraStatus.bahaya,
        ),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../build/ui_previews/popup_alarm_riwayat_bahaya_dark.png',
      ),
    );
  });

  testWidgets('render preview Pop-Up Alarm Cold-Start BAHAYA (Gelap)', (
    tester,
  ) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository(status: TerraStatus.bahaya);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 0,
        body: const DashboardScreen(user: user),
        dashboardRepository: dashRepo,
        popupAlarmOverlay: _buildColdStartAlert(TerraStatus.bahaya),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../build/ui_previews/popup_alarm_cold_start_bahaya_dark.png',
      ),
    );
  });

  testWidgets('render preview Tentang Updater & Changelog (Gelap)', (
    tester,
  ) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester, height: 2200);
    const dashRepo = _StaticDashboardRepository();
    final authRepo = MockAuthRepository(initialUser: user);
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 2,
        showAboutBadge: true,
        body: const AboutScreen(user: user),
        dashboardRepository: dashRepo,
        authRepository: authRepo,
        themeModeStorage: InMemoryThemeModeStorage(ThemeMode.dark),
      ),
    );
    await _pumpAndWarm(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -480));
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/tentang_updater_dark.png'),
    );
  });

  testWidgets('render preview Modal Auto-Updater (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository();
    final authRepo = MockAuthRepository(initialUser: user);
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.dark,
        navIndex: 2,
        showAboutBadge: true,
        body: const AboutScreen(user: user),
        dashboardRepository: dashRepo,
        authRepository: authRepo,
        customOverlay: AppUpdateDialog(overrideState: _previewUpdateState()),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/modal_updater_dark.png'),
    );
  });

  testWidgets('render preview Modal Auto-Updater (Terang)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);
    const dashRepo = _StaticDashboardRepository();
    final authRepo = MockAuthRepository(initialUser: user);
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      _shellPreviewApp(
        theme: AppTheme.light,
        navIndex: 2,
        showAboutBadge: true,
        body: const AboutScreen(user: user),
        dashboardRepository: dashRepo,
        authRepository: authRepo,
        customOverlay: AppUpdateDialog(overrideState: _previewUpdateState()),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/modal_updater_light.png'),
    );
  });

  testWidgets('render preview Splash Screen TERRA (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const TerraSplashScreen(
          statusMessage: 'Menyinkronkan sensor lereng...',
          animate: false,
        ),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/splash_dark.png'),
    );
  });

  testWidgets('render preview Splash Screen TERRA (Terang)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const TerraSplashScreen(
          statusMessage: 'Menyinkronkan sensor lereng...',
          animate: false,
        ),
      ),
    );
    await _pumpAndWarm(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/ui_previews/splash_light.png'),
    );
  });
}

AppUpdateState _previewUpdateState() {
  return AppUpdateState(
    phase: AppUpdatePhase.available,
    installed: const InstalledAppVersion(versionName: '1.1.0', buildNumber: 2),
    availableUpdate: AppUpdateInfo(
      latestVersion: '1.2.0',
      buildNumber: 3,
      apkUrl: Uri.parse('https://github.com/aphelion-iot/terra-releases/releases/download/v1.2.0/terra.apk'),
      releaseNotes: const [
        'Kalibrasi kompensasi suhu probe tanah v2.',
        'Maskot AI Geo mendukung ringkasan 48 jam.',
        'Optimalisasi layanan latar Android 15.',
      ],
    ),
  );
}

class _PreviewAiAgentController extends AiAgentController {
  _PreviewAiAgentController(this._preset);

  final AiAgentState _preset;

  @override
  AiAgentState build() => _preset;
}

class _PreviewGeoCompanionController extends GeoCompanionController {
  _PreviewGeoCompanionController(this._preset);

  final GeoCompanionState _preset;

  @override
  GeoCompanionState build() => _preset;
}

GeoCompanionState _previewGuideState() {
  return GeoCompanionState(
    mood: GeoCompanionMood.guiding,
    guide: GeoGuideSession(
      steps: terraQuickTourSteps,
    ),
  );
}

/// Dashboard dengan Geo melayang di atasnya, seperti di `MainShell`.
Widget _geoDockBody(AppUser user) {
  return Stack(
    fit: StackFit.expand,
    children: [
      DashboardScreen(user: user),
      Positioned.fill(
        child: GeoFloatingDock(onOpenChat: () {}, topInset: 12),
      ),
    ],
  );
}

/// Dashboard dengan lapisan anotasi Geo yang sudah berisi satu panduan.
Widget _geoGuideBody(AppUser user) {
  return Stack(
    fit: StackFit.expand,
    children: [
      DashboardScreen(user: user),
      Positioned.fill(
        child: GeoAnnotationOverlay(onAskGeo: () {}, topInset: 12),
      ),
    ],
  );
}

/// Sheet chat Geo di atas Dashboard yang diredupkan.
Widget _geoChatSheetBody(AppUser user) {
  return Builder(
    builder: (context) {
      final palette = TerraPalette.of(context);
      return Stack(
        fit: StackFit.expand,
        children: [
          DashboardScreen(user: user),
          ColoredBox(color: Colors.black.withValues(alpha: 0.5)),
          Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: 560,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                child: ColoredBox(
                  color: palette.surface,
                  child: AiAgentScreen(
                    user: user,
                    isSheet: true,
                    onClose: () {},
                    onActionSelected: (_) {},
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// Memberi waktu terbang, ukur, dan gambar coretan Geo selesai sepenuhnya.
Future<void> _pumpGeoGuide(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 80)),
  );
  await tester.pump(const Duration(milliseconds: 120));
}

/// Percakapan contoh: pertanyaan perkiraan dan jawaban berisi tombol aksi Geo.
AiAgentState _previewForecastState() {
  final reading = _StaticDashboardRepository._readingFor(
    TerraStatus.waspada,
    _previewNow,
    phase: 0,
  );
  final context = TerraSensorContext(
    condition: DashboardCondition.waspada,
    telemetry: reading,
    dataAge: Duration.zero,
    serverNow: _previewNow,
    trend: [
      TrendPoint(
        timestamp: _previewNow.subtract(const Duration(minutes: 4)),
        tilt: 4.1,
        moisture: 58,
      ),
      TrendPoint(
        timestamp: _previewNow.subtract(const Duration(minutes: 2)),
        tilt: 4.9,
        moisture: 61,
      ),
      TrendPoint(timestamp: _previewNow, tilt: 5.6, moisture: 64),
    ],
    weather: const TerraWeatherForecast(
      coordinates: GeoCoordinates.semarangDefault,
      maxRainChance6h: 80,
      maxRainChance24h: 90,
      rainMm6h: 12,
      rainMm24h: 24,
    ),
  );
  final reply = TerraLocalAdvisor.respondRich(
    question: 'Perkiraan kondisi lereng hari ini',
    context: context,
  );
  return AiAgentState(
    messages: [
      AiChatMessage(
        id: 'u1',
        role: AiMessageRole.user,
        text: 'Perkiraan kondisi lereng hari ini',
        timestamp: _previewNow.subtract(const Duration(seconds: 20)),
        usedLiveContext: true,
      ),
      AiChatMessage(
        id: 'a1',
        role: AiMessageRole.assistant,
        text: reply.text,
        timestamp: _previewNow,
        usedLiveContext: true,
        actions: reply.actions,
      ),
    ],
  );
}
