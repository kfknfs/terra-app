import 'package:firebase_database/firebase_database.dart';

import '../domain/history_entry.dart';
import '../domain/history_repository.dart';

/// Sumber data Riwayat dari node `/history` Firebase Realtime Database.
///
/// Hanya membaca. Data diambil dengan `orderByChild('timestamp').limitToLast`
/// lalu diurutkan ulang dari yang terbaru di sisi klien agar urutan selalu
/// konsisten.
class FirebaseHistoryRepository implements HistoryRepository {
  FirebaseHistoryRepository({FirebaseDatabase? database, this.limit = 10})
    : _database = database ?? FirebaseDatabase.instance;

  final FirebaseDatabase _database;
  final int limit;

  @override
  Stream<List<HistoryEntry>> watchHistory() {
    return _database
        .ref('history')
        .orderByChild('timestamp')
        .limitToLast(limit)
        .onValue
        .map(
          (event) => parseHistorySnapshot(event.snapshot.value, limit: limit),
        );
  }

  @override
  void dispose() {
    // Langganan stream dikelola oleh provider yang mendengarkan repository.
  }
}
