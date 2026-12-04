import '../models/reading.dart';

/// Kontrak pembacaan data sensor real-time dari node `/realtime`.
///
/// Memiliki dua implementasi: [MockReadingRepository] untuk pengembangan tanpa
/// alat dan [FirebaseReadingRepository] untuk Firebase RTDB nyata.
abstract interface class ReadingRepository {
  Stream<Reading?> watchRealtime();
}
