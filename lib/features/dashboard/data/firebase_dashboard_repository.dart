import 'package:firebase_database/firebase_database.dart';

import '../domain/dashboard_repository.dart';
import '../domain/realtime_telemetry.dart';

/// Sumber data Dashboard dari Firebase Realtime Database.
///
/// Hanya membaca. Tidak ada penulisan ke `/realtime` maupun `/history`.
class FirebaseDashboardRepository implements DashboardRepository {
  FirebaseDashboardRepository({FirebaseDatabase? database})
    : _database = database ?? FirebaseDatabase.instance;

  final FirebaseDatabase _database;

  @override
  Stream<bool> watchConnection() {
    return _database.ref('.info/connected').onValue.map((event) {
      return event.snapshot.value == true;
    });
  }

  @override
  Stream<RealtimeTelemetry?> watchTelemetry() {
    return _database.ref('realtime').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is! Map) {
        return null;
      }

      // Firebase mengembalikan Map<dynamic, dynamic>. Ubah dengan aman tanpa
      // mengasumsikan tipe kunci tertentu.
      final map = <Object?, Object?>{};
      value.forEach((key, item) => map[key] = item);
      return RealtimeTelemetry.fromMap(map);
    });
  }

  @override
  Stream<Duration> watchServerTimeOffset() {
    return _database.ref('.info/serverTimeOffset').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is num) {
        return Duration(milliseconds: value.toInt());
      }
      return Duration.zero;
    });
  }

  @override
  Future<void> retry() async {
    // goOnline() memicu ulang koneksi; .info/connected akan mengirim status
    // terbaru ketika sambungan kembali.
    await _database.goOnline();
  }

  @override
  void dispose() {
    // Langganan stream dikelola oleh controller yang mendengarkan repository.
  }
}
