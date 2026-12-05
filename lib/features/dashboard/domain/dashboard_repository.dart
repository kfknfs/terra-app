import 'realtime_telemetry.dart';

/// Kontrak sumber data Dashboard.
///
/// Implementasi Firebase dan Mock memancarkan kontrak yang sama, sehingga
/// seluruh logika kondisi dan kesegaran data berada di atas repository.
abstract interface class DashboardRepository {
  /// Pembacaan `/realtime`. `null` berarti node belum punya data.
  Stream<RealtimeTelemetry?> watchTelemetry();

  /// Status `.info/connected`; `false` berarti ponsel tidak terhubung.
  Stream<bool> watchConnection();

  /// Offset jam server RTDB dalam milidetik.
  Stream<Duration> watchServerTimeOffset();

  /// Meminta sambungan dicoba ulang dari tombol "Coba sambungkan lagi".
  Future<void> retry();

  /// Membersihkan timer dan stream internal.
  void dispose();
}
