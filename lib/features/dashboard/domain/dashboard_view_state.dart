import 'package:flutter/foundation.dart';

import 'dashboard_condition.dart';
import 'realtime_telemetry.dart';

/// Satu titik pada grafik tren lima menit.
@immutable
class TrendPoint {
  const TrendPoint({
    required this.timestamp,
    this.tilt,
    this.moisture,
    this.vibration,
  });

  final DateTime timestamp;
  final double? tilt;
  final double? moisture;
  final double? vibration;

  factory TrendPoint.fromTelemetry(RealtimeTelemetry telemetry) {
    return TrendPoint(
      timestamp:
          telemetry.timestampDate ?? DateTime.fromMillisecondsSinceEpoch(0),
      tilt: telemetry.effectiveTilt,
      moisture: telemetry.moisture,
      vibration: telemetry.vibrationGrams,
    );
  }
}

/// State siap-render untuk seluruh widget Dashboard.
@immutable
class DashboardViewState {
  const DashboardViewState({
    required this.condition,
    required this.serverNow,
    this.telemetry,
    this.dataAge,
    this.latency,
    this.trend = const [],
    this.connected = true,
    this.errorMessage,
  });

  final DashboardCondition condition;
  final DateTime serverNow;
  final RealtimeTelemetry? telemetry;
  final Duration? dataAge;

  /// Latensi saat data terbaru diterima, bukan usia data saat ini.
  final Duration? latency;
  final List<TrendPoint> trend;
  final bool connected;
  final String? errorMessage;

  bool get hasReading => telemetry?.hasReading ?? false;

  DateTime? get lastUpdated => telemetry?.timestampDate;

  /// Waktu update yang ditampilkan; hanya jika data pernah masuk.
  DateTime? get displayedUpdatedAt => hasReading ? lastUpdated : null;
}
