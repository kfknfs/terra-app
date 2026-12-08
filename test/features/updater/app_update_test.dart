import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/features/about/domain/app_changelog.dart';
import 'package:terra/features/updater/domain/app_update_gateway.dart';
import 'package:terra/features/updater/domain/app_update_info.dart';
import 'package:terra/features/updater/presentation/app_update_dialog.dart';
import 'package:terra/features/updater/providers/app_update_providers.dart';

class _ScriptedUpdateGateway implements AppUpdateGateway {
  _ScriptedUpdateGateway({
    this.remoteUpdate,
    this.throwOnFetch = false,
    this.canInstall = true,
  });

  @override
  bool get isSupported => true;

  final InstalledAppVersion installed = const InstalledAppVersion(
    versionName: '1.1.0',
    buildNumber: 2,
  );
  final AppUpdateInfo? remoteUpdate;
  final bool throwOnFetch;
  bool canInstall;
  int installCalls = 0;
  int openSettingsCalls = 0;

  @override
  Future<InstalledAppVersion> getInstalledVersion() async => installed;

  @override
  Future<AppUpdateInfo?> fetchRemoteUpdate() async {
    if (throwOnFetch) {
      throw StateError('network timeout');
    }
    return remoteUpdate;
  }

  @override
  Future<String> downloadApk(
    Uri url, {
    required DownloadProgressCallback onProgress,
  }) async {
    onProgress(0.4, 400 * 1024, 1000 * 1024);
    onProgress(1.0, 1000 * 1024, 1000 * 1024);
    return '/cache/updates/terra_update.apk';
  }

  @override
  Future<bool> canInstallPackages() async => canInstall;

  @override
  Future<void> openInstallPermissionSettings() async {
    openSettingsCalls++;
  }

  @override
  Future<bool> installApk(String filePath, {String? expectedSha256}) async {
    installCalls++;
    return true;
  }
}

void main() {
  test('AppUpdateInfo.fromMap memvalidasi HTTPS, notes, SHA-256, dan mandatory', () {
    final valid = AppUpdateInfo.fromMap({
      'latest_version': 'v1.2.0',
      'build_number': 3,
      'apk_url': 'https://github.com/aphelion-iot/terra-releases/releases/download/v1.2.0/terra.apk',
      'release_notes': ['Perbaikan sensor', 'Mode Geo baru'],
      'mandatory': true,
      'min_supported_build': 2,
      'sha256': 'A' * 64,
    });
    expect(valid, isNotNull);
    expect(valid!.normalizedVersionLabel, 'v1.2.0');
    expect(valid.isNewerThan(2), isTrue);
    expect(valid.isNewerThan(3), isFalse);
    expect(valid.isForceUpdate(2), isTrue);
    expect(valid.releaseNotes, ['Perbaikan sensor', 'Mode Geo baru']);
    expect(valid.sha256, 'a' * 64);

    final httpRejected = AppUpdateInfo.fromMap({
      'latest_version': '1.2.0',
      'build_number': 3,
      'apk_url': 'http://insecure.example.com/terra.apk',
    });
    expect(httpRejected, isNull);

    final stringNotes = AppUpdateInfo.fromMap({
      'latestVersion': '1.2.1',
      'buildNumber': '4',
      'apkUrl': 'https://example.com/terra.apk',
      'releaseNotes': 'Baris 1\nBaris 2\n',
    });
    expect(stringNotes, isNotNull);
    expect(stringNotes!.releaseNotes, ['Baris 1', 'Baris 2']);
  });

  test('AppUpdateController mengelola check, izin instalasi, resume, dan dismiss', () async {
    final update = AppUpdateInfo(
      latestVersion: '1.2.0',
      buildNumber: 3,
      apkUrl: Uri.parse('https://example.com/terra-v1.2.0.apk'),
      releaseNotes: const ['Performa lebih cepat'],
    );
    final gateway = _ScriptedUpdateGateway(
      remoteUpdate: update,
      canInstall: false,
    );
    final container = ProviderContainer(
      overrides: [appUpdateGatewayProvider.overrideWithValue(gateway)],
    );
    addTearDown(container.dispose);

    final controller = container.read(appUpdateControllerProvider.notifier);
    await controller.checkForUpdate(silent: true);
    var state = container.read(appUpdateControllerProvider);
    expect(state.phase, AppUpdatePhase.available);
    expect(state.hasAvailableUpdate, isTrue);
    expect(state.shouldPresentPrompt, isTrue);

    controller.dismissPrompt();
    expect(container.read(appUpdateControllerProvider).shouldPresentPrompt, isFalse);

    await controller.startDownloadAndInstall();
    state = container.read(appUpdateControllerProvider);
    expect(state.phase, AppUpdatePhase.permissionRequired);
    expect(gateway.installCalls, 0);

    gateway.canInstall = true;
    await controller.resumeInstallAfterPermission();
    state = container.read(appUpdateControllerProvider);
    expect(state.phase, AppUpdatePhase.installing);
    expect(gateway.installCalls, 1);

    final errorGateway = _ScriptedUpdateGateway(throwOnFetch: true);
    final silentContainer = ProviderContainer(
      overrides: [appUpdateGatewayProvider.overrideWithValue(errorGateway)],
    );
    addTearDown(silentContainer.dispose);
    await silentContainer
        .read(appUpdateControllerProvider.notifier)
        .checkForUpdate(silent: true);
    expect(
      silentContainer.read(appUpdateControllerProvider).phase,
      AppUpdatePhase.idle,
    );
  });

  testWidgets('AppUpdateDialog menampilkan versi, catatan rilis, dan menyembunyikan Nanti saat wajib', (
    tester,
  ) async {
    final optionalUpdate = AppUpdateInfo(
      latestVersion: '1.2.0',
      buildNumber: 3,
      apkUrl: Uri.parse('https://example.com/terra.apk'),
      releaseNotes: const ['Maskot Geo baru', 'Perbaikan alarm latar'],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appUpdateGatewayProvider.overrideWithValue(
            const MockAppUpdateGateway(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: AppUpdateDialog(
              overrideState: AppUpdateState(
                phase: AppUpdatePhase.available,
                availableUpdate: optionalUpdate,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Pembaruan TERRA Tersedia'), findsOneWidget);
    expect(
      find.text('${AppVersionMeta.displayVersion} -> v1.2.0 (Build 3)'),
      findsOneWidget,
    );
    expect(find.text('Maskot Geo baru'), findsOneWidget);
    expect(find.text('Unduh & Pasang'), findsOneWidget);
    expect(find.text('Nanti'), findsOneWidget);

    final mandatoryUpdate = AppUpdateInfo(
      latestVersion: '2.0.0',
      buildNumber: 5,
      apkUrl: Uri.parse('https://example.com/terra-v2.apk'),
      releaseNotes: const ['Wajib sinkronisasi firmware baru'],
      mandatory: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appUpdateGatewayProvider.overrideWithValue(
            const MockAppUpdateGateway(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: AppUpdateDialog(
              overrideState: AppUpdateState(
                phase: AppUpdatePhase.permissionRequired,
                availableUpdate: mandatoryUpdate,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Pembaruan Wajib TERRA'), findsOneWidget);
    expect(find.text('Buka Izin Instalasi'), findsOneWidget);
    expect(find.text('Sudah Diizinkan, Pasang Sekarang'), findsOneWidget);
    expect(find.text('Nanti'), findsNothing);
  });
}
