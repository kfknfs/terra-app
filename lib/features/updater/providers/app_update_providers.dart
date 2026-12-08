import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../about/domain/app_changelog.dart';
import '../data/android_app_update_gateway.dart';
import '../domain/app_update_gateway.dart';
import '../domain/app_update_info.dart';

/// Gerbang pembaruan aktif: mode mock saat pengujian / tanpa Firebase, dan
/// [AndroidAppUpdateGateway] saat berjalan di Android produksi.
final appUpdateGatewayProvider = Provider<AppUpdateGateway>((ref) {
  if (AppConfig.useMock || kIsWeb) {
    return const MockAppUpdateGateway();
  }
  return AndroidAppUpdateGateway();
});

enum AppUpdatePhase {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  permissionRequired,
  installing,
  error,
}

@immutable
class AppUpdateState {
  const AppUpdateState({
    this.phase = AppUpdatePhase.idle,
    this.installed = const InstalledAppVersion(
      versionName: AppVersionMeta.versionName,
      buildNumber: AppVersionMeta.buildNumber,
    ),
    this.availableUpdate,
    this.progress,
    this.receivedBytes = 0,
    this.totalBytes,
    this.downloadedFilePath,
    this.errorMessage,
    this.dismissedBuild,
  });

  final AppUpdatePhase phase;
  final InstalledAppVersion installed;
  final AppUpdateInfo? availableUpdate;
  final double? progress;
  final int receivedBytes;
  final int? totalBytes;
  final String? downloadedFilePath;
  final String? errorMessage;
  final int? dismissedBuild;

  bool get hasAvailableUpdate =>
      availableUpdate != null &&
      availableUpdate!.isNewerThan(installed.buildNumber);

  bool get isForceUpdate =>
      availableUpdate != null &&
      availableUpdate!.isForceUpdate(installed.buildNumber);

  bool get shouldPresentPrompt {
    if (!hasAvailableUpdate) {
      return false;
    }
    final activePhase =
        phase == AppUpdatePhase.available ||
        phase == AppUpdatePhase.downloading ||
        phase == AppUpdatePhase.permissionRequired ||
        phase == AppUpdatePhase.installing ||
        phase == AppUpdatePhase.error;
    if (!activePhase) {
      return false;
    }
    if (isForceUpdate) {
      return true;
    }
    return dismissedBuild != availableUpdate!.buildNumber;
  }

  AppUpdateState copyWith({
    AppUpdatePhase? phase,
    InstalledAppVersion? installed,
    AppUpdateInfo? availableUpdate,
    bool clearAvailableUpdate = false,
    double? progress,
    bool clearProgress = false,
    int? receivedBytes,
    int? totalBytes,
    bool clearTotalBytes = false,
    String? downloadedFilePath,
    bool clearDownloadedFilePath = false,
    String? errorMessage,
    bool clearErrorMessage = false,
    int? dismissedBuild,
    bool clearDismissedBuild = false,
  }) {
    return AppUpdateState(
      phase: phase ?? this.phase,
      installed: installed ?? this.installed,
      availableUpdate: clearAvailableUpdate
          ? null
          : (availableUpdate ?? this.availableUpdate),
      progress: clearProgress ? null : (progress ?? this.progress),
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: clearTotalBytes ? null : (totalBytes ?? this.totalBytes),
      downloadedFilePath: clearDownloadedFilePath
          ? null
          : (downloadedFilePath ?? this.downloadedFilePath),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      dismissedBuild: clearDismissedBuild
          ? null
          : (dismissedBuild ?? this.dismissedBuild),
    );
  }
}

final appUpdateControllerProvider =
    NotifierProvider<AppUpdateController, AppUpdateState>(
      AppUpdateController.new,
    );

class AppUpdateController extends Notifier<AppUpdateState> {
  bool _disposed = false;

  @override
  AppUpdateState build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    return const AppUpdateState();
  }

  Future<void> checkForUpdate({bool silent = false}) async {
    if (state.phase == AppUpdatePhase.checking ||
        state.phase == AppUpdatePhase.downloading) {
      return;
    }

    final gateway = ref.read(appUpdateGatewayProvider);
    final installed = await gateway.getInstalledVersion();
    if (_disposed) {
      return;
    }

    if (!gateway.isSupported) {
      state = state.copyWith(installed: installed, phase: AppUpdatePhase.idle);
      return;
    }

    if (!silent) {
      state = state.copyWith(
        installed: installed,
        phase: AppUpdatePhase.checking,
        clearErrorMessage: true,
      );
    }

    try {
      final remote = await gateway.fetchRemoteUpdate();
      if (_disposed) {
        return;
      }

      if (remote != null && remote.isNewerThan(installed.buildNumber)) {
        state = state.copyWith(
          installed: installed,
          availableUpdate: remote,
          phase: AppUpdatePhase.available,
          clearErrorMessage: true,
          clearDismissedBuild: !silent,
        );
      } else {
        state = state.copyWith(
          installed: installed,
          clearAvailableUpdate: true,
          phase: silent ? AppUpdatePhase.idle : AppUpdatePhase.upToDate,
          clearErrorMessage: true,
        );
      }
    } on Object catch (error) {
      if (_disposed) {
        return;
      }
      if (silent) {
        state = state.copyWith(installed: installed, phase: AppUpdatePhase.idle);
      } else {
        state = state.copyWith(
          installed: installed,
          phase: AppUpdatePhase.error,
          errorMessage: 'Gagal memeriksa pembaruan: $error',
        );
      }
    }
  }

  Future<void> startDownloadAndInstall() async {
    final update = state.availableUpdate;
    if (update == null ||
        state.phase == AppUpdatePhase.downloading ||
        state.phase == AppUpdatePhase.installing) {
      return;
    }

    final gateway = ref.read(appUpdateGatewayProvider);
    if (!update.isValidHttpsUrl) {
      state = state.copyWith(
        phase: AppUpdatePhase.error,
        errorMessage: 'URL pembaruan tidak valid.',
      );
      return;
    }

    state = state.copyWith(
      phase: AppUpdatePhase.downloading,
      progress: 0,
      receivedBytes: 0,
      clearTotalBytes: true,
      clearErrorMessage: true,
      clearDismissedBuild: true,
    );

    try {
      final path = await gateway.downloadApk(
        update.apkUrl,
        onProgress: (progress, received, total) {
          if (_disposed) {
            return;
          }
          state = state.copyWith(
            progress: progress,
            receivedBytes: received,
            totalBytes: total,
          );
        },
      );
      if (_disposed) {
        return;
      }

      state = state.copyWith(downloadedFilePath: path);
      await _proceedToInstall(gateway, path, update.sha256);
    } on Object catch (error) {
      if (_disposed) {
        return;
      }
      state = state.copyWith(
        phase: AppUpdatePhase.error,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> openInstallPermissionSettings() async {
    final gateway = ref.read(appUpdateGatewayProvider);
    await gateway.openInstallPermissionSettings();
  }

  Future<void> resumeInstallAfterPermission() async {
    if (state.phase != AppUpdatePhase.permissionRequired) {
      return;
    }
    final path = state.downloadedFilePath;
    final update = state.availableUpdate;
    if (path == null || update == null) {
      return;
    }

    final gateway = ref.read(appUpdateGatewayProvider);
    final allowed = await gateway.canInstallPackages();
    if (_disposed || !allowed) {
      return;
    }
    await _proceedToInstall(gateway, path, update.sha256);
  }

  Future<void> _proceedToInstall(
    AppUpdateGateway gateway,
    String path,
    String? expectedSha256,
  ) async {
    final allowed = await gateway.canInstallPackages();
    if (_disposed) {
      return;
    }
    if (!allowed) {
      state = state.copyWith(
        phase: AppUpdatePhase.permissionRequired,
        clearErrorMessage: true,
      );
      return;
    }

    state = state.copyWith(
      phase: AppUpdatePhase.installing,
      clearErrorMessage: true,
    );

    try {
      final launched = await gateway.installApk(
        path,
        expectedSha256: expectedSha256,
      );
      if (_disposed) {
        return;
      }
      if (!launched) {
        state = state.copyWith(
          phase: AppUpdatePhase.error,
          errorMessage: 'Tidak dapat membuka pemasang Android.',
        );
      }
    } on Object catch (error) {
      if (_disposed) {
        return;
      }
      state = state.copyWith(
        phase: AppUpdatePhase.error,
        errorMessage: error.toString(),
      );
    }
  }

  void dismissPrompt() {
    if (state.isForceUpdate) {
      return;
    }
    final update = state.availableUpdate;
    state = state.copyWith(
      dismissedBuild: update?.buildNumber ?? state.dismissedBuild,
      phase: AppUpdatePhase.available,
      clearErrorMessage: true,
    );
  }
}
