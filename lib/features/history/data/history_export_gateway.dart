import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Hasil ekspor laporan CSV dari tab Riwayat.
enum HistoryExportOutcome { shared, copiedToClipboard }

/// Antarmuka ekspor CSV agar UI mudah diuji di platform apa pun.
abstract interface class HistoryExportGateway {
  Future<HistoryExportOutcome> exportCsv({
    required String fileName,
    required String csvContent,
    required String subject,
  });
}

/// Implementasi ekspor CSV memakai share sheet native Android (`FileProvider`)
/// dengan fallback salin ke papan klip di platform non-Android.
class AndroidHistoryExportGateway implements HistoryExportGateway {
  AndroidHistoryExportGateway({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'com.aphelion.terra/file_share';

  final MethodChannel _channel;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<HistoryExportOutcome> exportCsv({
    required String fileName,
    required String csvContent,
    required String subject,
  }) async {
    if (_isAndroid) {
      try {
        final shared =
            await _channel.invokeMethod<bool>('shareCsvFile', <String, Object?>{
              'fileName': fileName,
              'content': csvContent,
              'subject': subject,
            }) ??
            false;
        if (shared) {
          return HistoryExportOutcome.shared;
        }
      } on MissingPluginException {
        // Fallback aman saat diuji di environment tanpa channel native.
      }
    }

    await Clipboard.setData(ClipboardData(text: csvContent));
    return HistoryExportOutcome.copiedToClipboard;
  }
}
