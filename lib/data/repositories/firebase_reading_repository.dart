import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import '../models/reading.dart';
import 'reading_repository.dart';

/// Membaca stream pembacaan real-time dari node `/realtime` di Firebase RTDB.
class FirebaseReadingRepository implements ReadingRepository {
  FirebaseReadingRepository({this.database});

  final FirebaseDatabase? database;

  FirebaseDatabase get _db => database ?? FirebaseDatabase.instance;

  @override
  Stream<Reading?> watchRealtime() {
    return _db.ref('realtime').onValue.map((event) {
      final raw = event.snapshot.value;
      if (raw == null) {
        return null;
      }

      try {
        return Reading.tryParse(raw);
      } on Object catch (error) {
        debugPrint('TERRA: gagal mengurai data /realtime: $error');
        return null;
      }
    });
  }
}
