import 'dart:async';
import 'dart:io';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../about/domain/app_changelog.dart';
import '../domain/app_update_gateway.dart';
import '../domain/app_update_info.dart';

/// Gerbang pembaruan aplikasi Android via Firebase RTDB (`/app_update`)
/// dan installer native (`MethodChannel` + `FileProvider`).
class AndroidAppUpdateGateway implements AppUpdateGateway {
  AndroidAppUpdateGateway({
    MethodChannel? channel,
    FirebaseDatabase? databaseOverride,
    HttpClient Function()? httpClientFactory,
  }) : _channel = channel ?? const MethodChannel(channelName),
       _database = databaseOverride,
       _httpClientFactory = httpClientFactory ?? _defaultHttpClient;

  static const String channelName = 'com.aphelion.terra/app_updater';

  final MethodChannel _channel;
  final FirebaseDatabase? _database;
  final HttpClient Function() _httpClientFactory;

  static HttpClient _defaultHttpClient() {
    return HttpClient()..connectionTimeout = const Duration(seconds: 15);
  }

  @override
  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<InstalledAppVersion> getInstalledVersion() async {
    if (!isSupported) {
      return const InstalledAppVersion(
        versionName: AppVersionMeta.versionName,
        buildNumber: AppVersionMeta.buildNumber,
      );
    }

    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'getInstalledVersion',
      );
      final name = raw?['versionName']?.toString().trim();
      final buildRaw = raw?['buildNumber'];
      final build = switch (buildRaw) {
        int v => v,
        num v => v.toInt(),
        String s => int.tryParse(s),
        _ => null,
      };
      return InstalledAppVersion(
        versionName: (name != null && name.isNotEmpty)
            ? name
            : AppVersionMeta.versionName,
        buildNumber: (build != null && build > 0)
            ? build
            : AppVersionMeta.buildNumber,
      );
    } on Object catch (error) {
      debugPrint('TERRA updater: gagal baca versi terpasang: $error');
      return const InstalledAppVersion(
        versionName: AppVersionMeta.versionName,
        buildNumber: AppVersionMeta.buildNumber,
      );
    }
  }

  @override
  Future<AppUpdateInfo?> fetchRemoteUpdate() async {
    if (!isSupported) {
      return null;
    }

    final db = _database ?? FirebaseDatabase.instance;
    final snapshot = await db
        .ref('app_update')
        .get()
        .timeout(const Duration(seconds: 8));
    if (!snapshot.exists || snapshot.value is! Map) {
      return null;
    }

    return AppUpdateInfo.fromMap(snapshot.value as Map<Object?, Object?>);
  }

  @override
  Future<String> downloadApk(
    Uri url, {
    required DownloadProgressCallback onProgress,
  }) async {
    if (!isSupported) {
      throw const AppUpdateException('Pembaruan hanya didukung di Android.');
    }
    if (url.scheme.toLowerCase() != 'https' || url.host.trim().isEmpty) {
      throw const AppUpdateException(
        'Tautan APK harus memakai protokol HTTPS yang sah.',
      );
    }

    final cacheDir = await _channel.invokeMethod<String>('getUpdateCacheDir');
    if (cacheDir == null || cacheDir.trim().isEmpty) {
      throw const AppUpdateException('Direktori unduhan tidak tersedia.');
    }

    final sep = Platform.pathSeparator;
    final partFile = File('$cacheDir${sep}terra_update.apk.part');
    final finalFile = File('$cacheDir${sep}terra_update.apk');
    if (await partFile.exists()) {
      await partFile.delete();
    }

    final client = _httpClientFactory();
    IOSink? sink;
    try {
      final request = await client
          .getUrl(url)
          .timeout(const Duration(seconds: 20));
      request.followRedirects = true;
      request.maxRedirects = 6;
      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/vnd.android.package-archive, application/octet-stream',
      );

      final response = await request.close().timeout(
        const Duration(seconds: 30),
      );
      if (response.statusCode != HttpStatus.ok) {
        final message = response.statusCode == HttpStatus.notFound
            ? 'Berkas pembaruan belum tersedia di server.'
            : 'Server pembaruan sedang bermasalah. Coba beberapa saat lagi.';
        throw AppUpdateException(message);
      }

      final totalBytes = response.contentLength > 0
          ? response.contentLength
          : null;
      var receivedBytes = 0;
      final headerBytes = <int>[];
      sink = partFile.openWrite();

      await for (final chunk in response) {
        if (headerBytes.length < 2) {
          for (final byte in chunk) {
            headerBytes.add(byte);
            if (headerBytes.length >= 2) {
              break;
            }
          }
          if (headerBytes.length >= 2 &&
              (headerBytes[0] != 0x50 || headerBytes[1] != 0x4B)) {
            throw const AppUpdateException(
              'Berkas unduhan bukan arsip APK yang sah (periksa apk_url).',
            );
          }
        }
        sink.add(chunk);
        receivedBytes += chunk.length;
        final progress = totalBytes != null && totalBytes > 0
            ? (receivedBytes / totalBytes).clamp(0.0, 1.0)
            : null;
        onProgress(progress, receivedBytes, totalBytes);
      }

      await sink.flush();
      await sink.close();
      sink = null;

      if (receivedBytes <= 0 || headerBytes.length < 2) {
        throw const AppUpdateException('Berkas pembaruan kosong.');
      }

      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      await partFile.rename(finalFile.path);
      return finalFile.path;
    } on TimeoutException {
      throw const AppUpdateException(
        'Waktu unduh habis. Periksa koneksi internet lalu coba lagi.',
      );
    } on AppUpdateException {
      rethrow;
    } on Object catch (error) {
      throw AppUpdateException('Gagal mengunduh pembaruan: $error');
    } finally {
      await sink?.close();
      client.close(force: true);
      if (await partFile.exists()) {
        try {
          await partFile.delete();
        } on Object catch (_) {}
      }
    }
  }

  @override
  Future<bool> canInstallPackages() async {
    if (!isSupported) {
      return false;
    }
    try {
      return await _channel.invokeMethod<bool>('canInstallPackages') ?? false;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> openInstallPermissionSettings() async {
    if (!isSupported) {
      return;
    }
    try {
      await _channel.invokeMethod<bool>('openInstallPermissionSettings');
    } on Object catch (error) {
      debugPrint('TERRA updater: gagal buka izin instalasi: $error');
    }
  }

  @override
  Future<bool> installApk(String filePath, {String? expectedSha256}) async {
    if (!isSupported) {
      return false;
    }
    try {
      return await _channel.invokeMethod<bool>('installApk', <String, Object?>{
            'filePath': filePath,
            'expectedSha256': expectedSha256,
          }) ??
          false;
    } on PlatformException catch (error) {
      throw AppUpdateException(
        error.message ?? 'Gagal membuka pemasang Android.',
      );
    }
  }
}

class AppUpdateException implements Exception {
  const AppUpdateException(this.message);

  final String message;

  @override
  String toString() => message;
}
