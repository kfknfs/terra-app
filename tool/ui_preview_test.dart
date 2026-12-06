import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/core/theme/terra_palette.dart';
import 'package:terra/core/theme/theme_mode_provider.dart';
import 'package:terra/features/about/presentation/about_screen.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/auth/presentation/login_screen.dart';
import 'package:terra/features/auth/providers/auth_providers.dart';
import 'package:terra/features/dashboard/domain/dashboard_repository.dart';
import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/presentation/dashboard_screen.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/history/data/mock_history_repository.dart';
import 'package:terra/features/history/presentation/history_screen.dart';
import 'package:terra/features/history/providers/history_providers.dart';
import 'package:terra/features/shell/presentation/widgets/terra_bottom_nav.dart';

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

  _fontsLoaded = true;
}

Future<void> _pumpAndWarm(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 30));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 80)),
  );
  await tester.pump(const Duration(milliseconds: 30));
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

    return RealtimeTelemetry(
      status: status,
      roll: roll,
      pitch: pitch,
      moisture: moisture,
      soilRawAdc: (380 + moisture * 3).round(),
      vibrationDelta: vibration,
      airTemp: airTemp,
      airHumidity: airHumidity,
      ledBlue: status == TerraStatus.aman ? 1 : 0,
      ledYellow: status == TerraStatus.waspada ? 1 : 0,
      ledRed: status == TerraStatus.bahaya ? 1 : 0,
      buzzerActive: status == TerraStatus.aman ? 0 : 1,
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
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: Builder(
        builder: (context) {
          final palette = TerraPalette.of(context);
          return Scaffold(
            backgroundColor: palette.background,
            body: body,
            bottomNavigationBar: TerraBottomNavigationBar(
              index: navIndex,
              onChanged: (_) {},
            ),
          );
        },
      ),
    ),
  );
}

void main() {
  const user = MockAuthRepository.mockUser;

  testWidgets('render preview Dashboard AMAN (Gelap)', (tester) async {
    await _loadRealFonts();
    _configurePhoneViewport(tester, height: 4480);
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
    _configurePhoneViewport(tester, height: 4480);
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
    _configurePhoneViewport(tester, height: 4480);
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
}
