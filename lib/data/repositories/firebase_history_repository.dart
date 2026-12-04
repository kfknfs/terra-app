import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import '../models/history_entry.dart';
import 'history_repository.dart';

/// Membaca entri terbaru dari node `/history` di Firebase RTDB.
///
/// Query mengurutkan berdasarkan field `timestamp` (indeks sudah aktif di
/// `database.rules.json`), lalu hasil diurutkan ulang dari yang terbaru.
class FirebaseHistoryRepository implements HistoryRepository {
  FirebaseHistoryRepository({this.database});

  final FirebaseDatabase? database;

  FirebaseDatabase get _db => database ?? FirebaseDatabase.instance;

  @override
  Stream<List<HistoryEntry>> watchRecent({int limit = 10}) {
    final query = _db
        .ref('history')
        .orderByChild('timestamp')
        .limitToLast(limit);

    return query.onValue.map((event) {
      final raw = event.snapshot.value;
      if (raw is! Map<Object?, Object?>) {
        return const <HistoryEntry>[];
      }

      final entries = <HistoryEntry>[];
      for (final item in raw.entries) {
        final key = item.key?.toString();
        if (key == null || key.isEmpty) {
          continue;
        }
        try {
          final parsed = HistoryEntry.tryParse(key, item.value);
          if (parsed != null) {
            entries.add(parsed);
          }
        } on Object catch (error) {
          debugPrint('TERRA: gagal mengurai entri /history/$key: $error');
        }
      }

      entries.sort((a, b) => (b.timestampMs ?? 0).compareTo(a.timestampMs ?? 0));
      return entries;
    });
  }
}
