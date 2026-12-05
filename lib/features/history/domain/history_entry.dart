import 'package:flutter/foundation.dart';

import '../../dashboard/domain/terra_status.dart';

/// Satu catatan perubahan status dari node `/history/{pushId}`.
///
/// Seluruh angka dibaca secara defensif sebagai `num?` atau string angka agar
/// data int maupun double dari Firebase tidak pernah membuat aplikasi crash.
/// Field `pemicu` ikut disimpan sebagai data mentah bila ada, tetapi tidak
/// ditampilkan di UI sesuai Catatan Developer.
@immutable
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.statusBaru,
    this.statusLama,
    this.pemicu,
    this.roll,
    this.pitch,
    this.moisture,
    this.vibration,
    this.vibrationDelta,
    this.timestamp,
  });

  final String id;
  final TerraStatus statusBaru;
  final TerraStatus? statusLama;
  final String? pemicu;
  final double? roll;
  final double? pitch;
  final double? moisture;

  /// Field lama 0/1 atau intensitas getaran (g) pada firmware terbaru.
  final double? vibration;

  /// Intensitas getaran (g) opsional dari ADXL345. Diprioritaskan bila ada.
  final double? vibrationDelta;

  /// Epoch milidetik dari server RTDB.
  final int? timestamp;

  /// Membaca satu entri map dari Firebase secara defensif.
  ///
  /// Mengembalikan `null` jika `status_baru` hilang atau tidak dikenal agar
  /// entri rusak tidak pernah dianggap sebagai `AMAN`.
  static HistoryEntry? tryParse({
    required String id,
    required Map<Object?, Object?> map,
  }) {
    final statusBaru = TerraStatus.parse(map['status_baru']);
    if (statusBaru == null) {
      return null;
    }

    final rawPemicu = map['pemicu']?.toString().trim();
    return HistoryEntry(
      id: id,
      statusBaru: statusBaru,
      statusLama: TerraStatus.parse(map['status_lama']),
      pemicu: rawPemicu == null || rawPemicu.isEmpty ? null : rawPemicu,
      roll: _asDouble(map['roll']),
      pitch: _asDouble(map['pitch']),
      moisture: _asDouble(map['moisture']),
      vibration: _asDouble(map['vibration']),
      vibrationDelta: _asDouble(map['vibration_delta']),
      timestamp: _asInt(map['timestamp']),
    );
  }

  DateTime? get timestampDate {
    final value = timestamp;
    if (value == null || value <= 0) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(value);
  }

  /// Kalimat perubahan status pada kartu riwayat.
  ///
  /// Jika `status_lama` kosong atau sama dengan `status_baru` (misalnya entri
  /// awal `init_log`), ditampilkan sebagai "Pemantauan dimulai".
  String get transitionLabel {
    final previous = statusLama;
    if (previous == null || previous == statusBaru) {
      return 'Pemantauan dimulai';
    }
    return 'Berubah dari ${previous.label}';
  }

  /// Intensitas getaran (g) mengikuti aturan yang sama dengan Dashboard.
  double? get vibrationGrams {
    final delta = vibrationDelta;
    if (delta != null) {
      return delta;
    }
    final raw = vibration;
    if (raw == null) {
      return null;
    }
    if (raw == 0 || raw == 1) {
      return 0;
    }
    return raw;
  }

  Map<String, Object?> toMap() {
    return {
      'status_lama': statusLama?.label,
      'status_baru': statusBaru.label,
      'pemicu': pemicu,
      'roll': roll,
      'pitch': pitch,
      'moisture': moisture,
      'vibration': vibration,
      'vibration_delta': vibrationDelta,
      'timestamp': timestamp,
    };
  }
}

/// Mengubah snapshot mentah node `/history` menjadi daftar terurut terbaru dulu.
///
/// Entri yang rusak atau memiliki status tak dikenal dicatat di log dan
/// dilewati agar tidak membuat layar gagal dimuat.
List<HistoryEntry> parseHistorySnapshot(Object? raw, {int limit = 10}) {
  if (raw == null || limit <= 0) {
    return const [];
  }

  final entries = <HistoryEntry>[];

  void collect(String id, Object? value) {
    if (value is! Map) {
      debugPrint('TERRA: entri history "$id" bukan map, dilewati.');
      return;
    }

    final map = <Object?, Object?>{};
    value.forEach((key, item) => map[key] = item);
    final parsed = HistoryEntry.tryParse(id: id, map: map);
    if (parsed == null) {
      debugPrint('TERRA: entri history "$id" tidak memiliki status valid.');
      return;
    }
    entries.add(parsed);
  }

  if (raw is Map) {
    raw.forEach((key, value) {
      if (key != null) {
        collect(key.toString(), value);
      }
    });
  } else if (raw is List) {
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      if (item != null) {
        collect('$i', item);
      }
    }
  } else {
    debugPrint('TERRA: format snapshot history tidak dikenali.');
    return const [];
  }

  entries.sort((a, b) {
    final timeCompare = (b.timestamp ?? 0).compareTo(a.timestamp ?? 0);
    if (timeCompare != 0) {
      return timeCompare;
    }
    return b.id.compareTo(a.id);
  });

  if (entries.length <= limit) {
    return List<HistoryEntry>.unmodifiable(entries);
  }
  return List<HistoryEntry>.unmodifiable(entries.take(limit));
}

double? _asDouble(Object? value) {
  if (value is num) {
    final result = value.toDouble();
    return result.isFinite ? result : null;
  }
  if (value is String) {
    final result = double.tryParse(value.trim());
    return result != null && result.isFinite ? result : null;
  }
  return null;
}

int? _asInt(Object? value) {
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value.trim());
  }
  return null;
}
