import 'package:flutter/foundation.dart';

import 'node_status.dart';

/// Satu catatan perubahan status dari node `/history/{pushId}`.
@immutable
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    this.statusLama,
    this.statusBaru,
    this.pemicu,
    this.roll,
    this.pitch,
    this.moisture,
    this.vibration,
    this.vibrationDelta,
    this.timestampMs,
  });

  final String id;
  final NodeStatus? statusLama;
  final NodeStatus? statusBaru;
  final String? pemicu;
  final double? roll;
  final double? pitch;
  final double? moisture;
  final double? vibration;
  final double? vibrationDelta;
  final int? timestampMs;

  /// Mengurai satu entri snapshot `/history` menjadi [HistoryEntry].
  ///
  /// Mengembalikan `null` jika [raw] bukan `Map`.
  static HistoryEntry? tryParse(String id, Object? raw) {
    if (raw is! Map<Object?, Object?>) {
      return null;
    }

    final rawTimestamp = _asInt(raw['timestamp']);
    final timestampMs = (rawTimestamp != null && rawTimestamp > 0)
        ? rawTimestamp
        : null;
    final rawPemicu = raw['pemicu'];
    final pemicu = rawPemicu is String && rawPemicu.trim().isNotEmpty
        ? rawPemicu.trim()
        : null;

    return HistoryEntry(
      id: id,
      statusLama: parseNodeStatus(raw['status_lama']),
      statusBaru: parseNodeStatus(raw['status_baru']),
      pemicu: pemicu,
      roll: _asDouble(raw['roll']),
      pitch: _asDouble(raw['pitch']),
      moisture: _asDouble(raw['moisture']),
      vibration: _asDouble(raw['vibration']),
      vibrationDelta: _asDouble(raw['vibration_delta']),
      timestampMs: timestampMs,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is HistoryEntry &&
            id == other.id &&
            statusLama == other.statusLama &&
            statusBaru == other.statusBaru &&
            pemicu == other.pemicu &&
            roll == other.roll &&
            pitch == other.pitch &&
            moisture == other.moisture &&
            vibration == other.vibration &&
            vibrationDelta == other.vibrationDelta &&
            timestampMs == other.timestampMs;
  }

  @override
  int get hashCode => Object.hash(
    id,
    statusLama,
    statusBaru,
    pemicu,
    roll,
    pitch,
    moisture,
    vibration,
    vibrationDelta,
    timestampMs,
  );
}

double? _asDouble(Object? value) {
  if (value is num) {
    final result = value.toDouble();
    return result.isFinite ? result : null;
  }
  return null;
}

int? _asInt(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num && value.isFinite) {
    return value.round();
  }
  return null;
}
