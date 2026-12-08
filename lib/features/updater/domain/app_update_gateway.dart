import '../../about/domain/app_changelog.dart';
import 'app_update_info.dart';

typedef DownloadProgressCallback =
    void Function(double? progress, int receivedBytes, int? totalBytes);

/// Kontrak gerbang pembaruan aplikasi TERRA di Android maupun mode mock/test.
abstract interface class AppUpdateGateway {
  bool get isSupported;

  Future<InstalledAppVersion> getInstalledVersion();

  Future<AppUpdateInfo?> fetchRemoteUpdate();

  Future<String> downloadApk(
    Uri url, {
    required DownloadProgressCallback onProgress,
  });

  Future<bool> canInstallPackages();

  Future<void> openInstallPermissionSettings();

  Future<bool> installApk(String filePath, {String? expectedSha256});
}

/// Implementasi mock/no-op aman untuk mode tanpa Firebase atau pengujian.
class MockAppUpdateGateway implements AppUpdateGateway {
  const MockAppUpdateGateway({
    this.isSupported = true,
    this.installed = const InstalledAppVersion(
      versionName: AppVersionMeta.versionName,
      buildNumber: AppVersionMeta.buildNumber,
    ),
    this.remoteUpdate,
    this.installPermissionGranted = true,
    this.simulatedApkPath = '/cache/updates/terra_update.apk',
  });

  @override
  final bool isSupported;

  final InstalledAppVersion installed;
  final AppUpdateInfo? remoteUpdate;
  final bool installPermissionGranted;
  final String simulatedApkPath;

  @override
  Future<InstalledAppVersion> getInstalledVersion() async => installed;

  @override
  Future<AppUpdateInfo?> fetchRemoteUpdate() async => remoteUpdate;

  @override
  Future<String> downloadApk(
    Uri url, {
    required DownloadProgressCallback onProgress,
  }) async {
    onProgress(0.5, 512000, 1024000);
    onProgress(1.0, 1024000, 1024000);
    return simulatedApkPath;
  }

  @override
  Future<bool> canInstallPackages() async => installPermissionGranted;

  @override
  Future<void> openInstallPermissionSettings() async {}

  @override
  Future<bool> installApk(String filePath, {String? expectedSha256}) async =>
      true;
}
