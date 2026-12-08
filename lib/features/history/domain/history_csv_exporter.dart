import '../../../core/utils/number_format.dart';
import 'history_entry.dart';

/// Membangun file CSV siap buka di Excel (UTF-8 BOM + delimiter koma RFC 4180).
String buildHistoryCsv(List<HistoryEntry> entries) {
  final buffer = StringBuffer('\uFEFF');
  buffer.write(
    'No,Waktu,Status Sebelumnya,Status Baru,Transisi,'
    'Roll (deg),Pitch (deg),Kelembapan Tanah (%),Getaran (g)\r\n',
  );

  for (var i = 0; i < entries.length; i++) {
    final entry = entries[i];
    final row = <String>[
      '${i + 1}',
      _formatIsoLikeLocal(entry.timestampDate),
      entry.statusLama?.label ?? '-',
      entry.statusBaru.label,
      entry.transitionLabel,
      _formatDecimal(entry.roll, decimals: 1),
      _formatDecimal(entry.pitch, decimals: 1),
      _formatDecimal(entry.moisture, decimals: 1),
      _formatDecimal(entry.vibrationGrams, decimals: 2),
    ];
    buffer.write(row.map(_escapeCsvField).join(','));
    buffer.write('\r\n');
  }

  return buffer.toString();
}

/// Menghasilkan nama berkas ekspor riwayat berdasarkan waktu lokal saat ini.
String buildHistoryCsvFileName(DateTime now) {
  final local = now.toLocal();
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  final ss = local.second.toString().padLeft(2, '0');
  return 'terra_riwayat_$y$m${d}_$hh$mm$ss.csv';
}

String _formatIsoLikeLocal(DateTime? dt) {
  if (dt == null) {
    return '-';
  }
  final local = dt.toLocal();
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  return '$y-$m-$d ${formatClock(local)}';
}

String _formatDecimal(double? value, {required int decimals}) {
  if (value == null || !value.isFinite) {
    return '-';
  }
  return value.toStringAsFixed(decimals);
}

String _escapeCsvField(String raw) {
  final needsQuotes =
      raw.contains(',') ||
      raw.contains('"') ||
      raw.contains('\n') ||
      raw.contains('\r');
  if (!needsQuotes) {
    return raw;
  }
  final escaped = raw.replaceAll('"', '""');
  return '"$escaped"';
}
