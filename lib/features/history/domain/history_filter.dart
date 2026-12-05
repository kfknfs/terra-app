import '../../dashboard/domain/terra_status.dart';
import 'history_entry.dart';

/// Filter status yang tersedia pada tab Riwayat.
enum HistoryFilter {
  semua('Semua', null),
  aman('Aman', TerraStatus.aman),
  waspada('Waspada', TerraStatus.waspada),
  bahaya('Bahaya', TerraStatus.bahaya);

  const HistoryFilter(this.label, this.status);

  final String label;
  final TerraStatus? status;

  bool matches(HistoryEntry entry) {
    return status == null || entry.statusBaru == status;
  }
}

/// Menyaring daftar riwayat berdasarkan filter aktif tanpa mengubah urutan.
List<HistoryEntry> filterHistoryEntries(
  List<HistoryEntry> entries,
  HistoryFilter filter,
) {
  if (filter == HistoryFilter.semua) {
    return entries;
  }
  return entries.where(filter.matches).toList(growable: false);
}
