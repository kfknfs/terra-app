import 'history_entry.dart';

/// Kontrak sumber data riwayat perubahan status dari `/history`.
abstract class HistoryRepository {
  /// Mengalirkan hingga 10 perubahan status terbaru, terurut dari yang terbaru.
  Stream<List<HistoryEntry>> watchHistory();

  void dispose();
}
