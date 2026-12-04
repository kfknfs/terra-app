import '../models/history_entry.dart';

/// Kontrak pembacaan riwayat perubahan status dari node `/history`.
abstract interface class HistoryRepository {
  Stream<List<HistoryEntry>> watchRecent({int limit = 10});
}
