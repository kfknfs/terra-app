import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import '../../features/notifications/data/flutter_local_notification_gateway.dart';
import '../config/app_config.dart';

/// Hasil inisialisasi layanan latar belakang saat aplikasi dibuka.
@immutable
class AppBootstrapResult {
  const AppBootstrapResult({this.startupError});

  final Object? startupError;
}

typedef BootstrapStageCallback = void Function(String message);
typedef AppBootstrapTask =
    Future<AppBootstrapResult> Function(BootstrapStageCallback onStage);

/// Menyiapkan Firebase dan notifikasi lokal secara paralel setelah frame
/// pertama agar layar splash langsung tampil tanpa menunggu I/O blocking.
Future<AppBootstrapResult> initializeTerraServices({
  required FlutterLocalNotificationGateway notificationGateway,
  required BootstrapStageCallback onStage,
}) async {
  onStage('Menyiapkan layanan TERRA...');

  if (AppConfig.useMock) {
    debugPrint('TERRA: mode MOCK aktif, Firebase tidak diinisialisasi.');
    await notificationGateway.initialize();
    onStage('Siap memantau');
    return const AppBootstrapResult();
  }

  Object? startupError;
  await Future.wait<void>([
    _initFirebase(onStage).then((error) => startupError = error),
    notificationGateway.initialize(),
  ]);

  onStage('Siap memantau');
  return AppBootstrapResult(startupError: startupError);
}

Future<Object?> _initFirebase(BootstrapStageCallback onStage) async {
  try {
    await Firebase.initializeApp();

    // Cache pembacaan terakhir agar Dashboard masih punya data tersimpan saat
    // ponsel kehilangan koneksi. Guard terpisah mencegah error bila
    // TerraMonitorService lebih dulu mengaktifkan persistence di proses sama.
    final database = FirebaseDatabase.instance;
    try {
      database.setPersistenceEnabled(true);
    } on Object catch (error) {
      debugPrint('TERRA: persistence Firebase sudah aktif: $error');
    }

    onStage('Menyinkronkan sensor lereng...');
    unawaited(_keepSyncedSafely(database.ref('realtime')));
    unawaited(
      _keepSyncedSafely(
        database.ref('history').orderByChild('timestamp').limitToLast(10),
      ),
    );
    return null;
  } catch (error, stackTrace) {
    debugPrint('TERRA: gagal menginisialisasi Firebase: $error');
    debugPrintStack(stackTrace: stackTrace);
    return error;
  }
}

Future<void> _keepSyncedSafely(Query query) async {
  try {
    await query.keepSynced(true);
  } on Object catch (error) {
    debugPrint('TERRA: gagal mengaktifkan keepSynced Firebase: $error');
  }
}
