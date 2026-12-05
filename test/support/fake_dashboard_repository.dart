import 'dart:async';

import 'package:terra/features/dashboard/domain/dashboard_repository.dart';
import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';

/// Repository Dashboard palsu untuk pengujian widget dan controller.
class FakeDashboardRepository implements DashboardRepository {
  FakeDashboardRepository({
    this.telemetry,
    this.connected = true,
    this.offset = Duration.zero,
  });

  RealtimeTelemetry? telemetry;
  bool connected;
  final Duration offset;

  final StreamController<RealtimeTelemetry?> _telemetryEvents =
      StreamController<RealtimeTelemetry?>.broadcast();
  final StreamController<bool> _connectionEvents =
      StreamController<bool>.broadcast();

  /// Berapa kali tombol "Coba sambungkan lagi" memanggil [retry].
  int retryCount = 0;
  bool disposed = false;

  @override
  Stream<bool> watchConnection() async* {
    yield connected;
    yield* _connectionEvents.stream;
  }

  @override
  Stream<RealtimeTelemetry?> watchTelemetry() async* {
    yield telemetry;
    yield* _telemetryEvents.stream;
  }

  @override
  Stream<Duration> watchServerTimeOffset() async* {
    yield offset;
  }

  void emitTelemetry(RealtimeTelemetry? value) {
    telemetry = value;
    _telemetryEvents.add(value);
  }

  void emitConnection(bool value) {
    connected = value;
    _connectionEvents.add(value);
  }

  @override
  Future<void> retry() async {
    retryCount++;
    emitConnection(true);
  }

  @override
  void dispose() {
    disposed = true;
    unawaited(_telemetryEvents.close());
    unawaited(_connectionEvents.close());
  }
}
