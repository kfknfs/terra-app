import 'package:flutter/foundation.dart';

/// Versi aplikasi TERRA yang terpasang pada perangkat saat ini.
@immutable
class InstalledAppVersion {
  const InstalledAppVersion({
    required this.versionName,
    required this.buildNumber,
  });

  final String versionName;
  final int buildNumber;

  String get displayVersion {
    final trimmed = versionName.trim();
    if (trimmed.isEmpty) {
      return 'v1.0.0';
    }
    return trimmed.startsWith('v') || trimmed.startsWith('V')
        ? 'v${trimmed.substring(1)}'
        : 'v$trimmed';
  }
}

/// Metadata rilis pembaruan TERRA dari Firebase RTDB (`/app_update`).
@immutable
class AppUpdateInfo {
  const AppUpdateInfo({
    required this.latestVersion,
    required this.buildNumber,
    required this.apkUrl,
    required this.releaseNotes,
    this.mandatory = false,
    this.minSupportedBuild = 1,
    this.sha256,
  });

  final String latestVersion;
  final int buildNumber;
  final Uri apkUrl;
  final List<String> releaseNotes;
  final bool mandatory;
  final int minSupportedBuild;
  final String? sha256;

  bool get isValidHttpsUrl =>
      apkUrl.scheme.toLowerCase() == 'https' && apkUrl.host.trim().isNotEmpty;

  bool isNewerThan(int currentBuild) =>
      isValidHttpsUrl && buildNumber > currentBuild;

  bool isForceUpdate(int currentBuild) =>
      mandatory || currentBuild < minSupportedBuild;

  String get normalizedVersionLabel {
    final clean = latestVersion.trim();
    if (clean.isEmpty) {
      return 'v$buildNumber';
    }
    if (clean.startsWith('v') || clean.startsWith('V')) {
      return 'v${clean.substring(1)}';
    }
    return 'v$clean';
  }

  static AppUpdateInfo? fromMap(Map<Object?, Object?>? raw) {
    if (raw == null || raw.isEmpty) {
      return null;
    }

    final version = _readString(raw['latest_version'] ?? raw['latestVersion']);
    final build = _readInt(raw['build_number'] ?? raw['buildNumber']);
    final urlText = _readString(raw['apk_url'] ?? raw['apkUrl']);
    if (version == null || build == null || build <= 0 || urlText == null) {
      return null;
    }

    final uri = Uri.tryParse(urlText);
    if (uri == null ||
        uri.scheme.toLowerCase() != 'https' ||
        uri.host.trim().isEmpty) {
      return null;
    }

    final notes = _readNotes(raw['release_notes'] ?? raw['releaseNotes']);
    final mandatory = _readBool(raw['mandatory']);
    final minSupported =
        _readInt(raw['min_supported_build'] ?? raw['minSupportedBuild']) ?? 1;
    final rawSha = _readString(raw['sha256'])?.toLowerCase();
    final validSha =
        rawSha != null && RegExp(r'^[a-f0-9]{64}$').hasMatch(rawSha)
        ? rawSha
        : null;

    return AppUpdateInfo(
      latestVersion: version,
      buildNumber: build,
      apkUrl: uri,
      releaseNotes: notes,
      mandatory: mandatory,
      minSupportedBuild: minSupported,
      sha256: validSha,
    );
  }

  static String? _readString(Object? value) {
    if (value is! String) {
      return null;
    }
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static int? _readInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value.trim());
    }
    return null;
  }

  static bool _readBool(Object? value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    if (value is String) {
      final lower = value.trim().toLowerCase();
      return lower == 'true' || lower == '1' || lower == 'yes';
    }
    return false;
  }

  static List<String> _readNotes(Object? value) {
    if (value is List) {
      return value
          .map((item) => item?.toString().trim() ?? '')
          .where((line) => line.isNotEmpty)
          .toList(growable: false);
    }
    if (value is Map) {
      return value.values
          .map((item) => item?.toString().trim() ?? '')
          .where((line) => line.isNotEmpty)
          .toList(growable: false);
    }
    if (value is String) {
      return value
          .split(RegExp(r'\r?\n'))
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList(growable: false);
    }
    return const [];
  }
}
