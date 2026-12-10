import 'dart:async';
import 'dart:math' as math;

import '../../../core/config/threshold_config.dart';
import '../domain/dashboard_repository.dart';
import '../domain/mock_scenario.dart';
import '../domain/realtime_telemetry.dart';
import '../domain/terra_status.dart';

/// Sumber data tiruan yang memancarkan skenario realistis tiap detik.
///
/// Skenario live mengirim riwayat lima menit lebih dulu agar grafik langsung
/// terisi, lalu melanjutkan pembacaan baru tiap [interval]. Skenario usang
/// hanya mengirim satu pembacaan lama, sedangkan skenario offline mengirim
/// data tersimpan terakhir.
class MockDashboardRepository implements DashboardRepository {
  MockDashboardRepository({
    required this.scenario,
    this.interval = const Duration(seconds: 1),
  }) : _liveScenario = scenario == MockScenario.koneksiTerputus
           ? MockScenario.waspada
           : scenario {
    _connected = scenario != MockScenario.koneksiTerputus;
    _current = _initialReading();
    _startTickerIfNeeded();
  }

  final MockScenario scenario;
  final Duration interval;

  final StreamController<bool> _connection = StreamController<bool>.broadcast();
  final StreamController<RealtimeTelemetry?> _telemetry =
      StreamController<RealtimeTelemetry?>.broadcast();

  late bool _connected;
  late RealtimeTelemetry? _current;
  late MockScenario _liveScenario;
  Timer? _ticker;
  int _phase = 0;
  bool _disposed = false;

  @override
  Stream<bool> watchConnection() async* {
    yield _connected;
    yield* _connection.stream;
  }

  @override
  Stream<RealtimeTelemetry?> watchTelemetry() async* {
    // Isi grafik dengan riwayat lima menit yang berakhir pada pembacaan
    // terakhir. Untuk data usang dan offline, riwayat tetap berhenti di
    // pembacaan tersimpan agar sumbu waktu jujur.
    final anchor = _current?.timestampDate;
    final historyScenario = _historyScenario();
    if (anchor != null && historyScenario != null) {
      for (var i = 60; i >= 1; i--) {
        yield _reading(
          historyScenario,
          anchor.subtract(Duration(seconds: i * 5)),
          phase: i,
        );
      }
    }

    yield _current;
    yield* _telemetry.stream;
  }

  MockScenario? _historyScenario() {
    if (_isLiveScenario(_liveScenario)) {
      return _liveScenario;
    }
    if (_liveScenario == MockScenario.dataUsang) {
      return MockScenario.dataUsang;
    }
    return null;
  }

  @override
  Stream<Duration> watchServerTimeOffset() =>
      Stream<Duration>.value(Duration.zero);

  @override
  Future<void> retry() async {
    if (_disposed) {
      return;
    }

    if (!_connected) {
      _connected = true;
      _connection.add(true);
      _liveScenario = MockScenario.waspada;
      _current = _reading(_liveScenario, DateTime.now(), phase: _phase++);
      _telemetry.add(_current);
      _startTickerIfNeeded();
      return;
    }

    // Saat sudah tersambung, kirim ulang pembacaan terbaru sebagai isyarat.
    _current = _reading(_liveScenario, DateTime.now(), phase: _phase++);
    _telemetry.add(_current);
    _startTickerIfNeeded();
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _ticker = null;
    unawaited(_connection.close());
    unawaited(_telemetry.close());
  }

  RealtimeTelemetry? _initialReading() {
    final now = DateTime.now();
    return switch (scenario) {
      MockScenario.menungguData => null,
      MockScenario.koneksiTerputus => _reading(
        MockScenario.waspada,
        now.subtract(const Duration(seconds: 90)),
        phase: 7,
      ),
      MockScenario.dataUsang => _reading(
        MockScenario.waspada,
        now.subtract(const Duration(seconds: 12)),
        phase: 7,
      ),
      MockScenario.aman ||
      MockScenario.waspada ||
      MockScenario.bahaya => _reading(scenario, now, phase: 0),
    };
  }

  void _startTickerIfNeeded() {
    _ticker?.cancel();
    _ticker = null;

    if (_disposed || !_isLiveScenario(_liveScenario) || !_connected) {
      return;
    }

    _ticker = Timer.periodic(interval, (_) {
      if (_disposed) {
        return;
      }
      _current = _reading(_liveScenario, DateTime.now(), phase: _phase++);
      _telemetry.add(_current);
    });
  }

  RealtimeTelemetry _reading(
    MockScenario scenario,
    DateTime timestamp, {
    required int phase,
  }) {
    final wobble = math.sin(phase * 0.65);
    final (status, roll, pitch, moisture, vibration, airTemp, airHumidity) =
        switch (scenario) {
          MockScenario.aman => (
            TerraStatus.aman,
            -2.3,
            12.6,
            45.2,
            0.02,
            28.4,
            71.0,
          ),
          MockScenario.waspada => (
            TerraStatus.waspada,
            8.4,
            21.7,
            62.5,
            0.18,
            29.1,
            78.0,
          ),
          MockScenario.bahaya => (
            TerraStatus.bahaya,
            14.2,
            34.8,
            83.1,
            0.46,
            27.8,
            86.0,
          ),
          MockScenario.dataUsang || MockScenario.koneksiTerputus => (
            TerraStatus.waspada,
            8.4,
            21.7,
            62.5,
            0.18,
            29.1,
            78.0,
          ),
          MockScenario.menungguData => (
            TerraStatus.aman,
            -2.3,
            12.6,
            45.2,
            0.02,
            28.4,
            71.0,
          ),
        };

    final adjustedRoll = roll + wobble * 0.18;
    final adjustedPitch = pitch + wobble * 0.22;
    final adjustedMoisture = (moisture + wobble * 0.7).clamp(0, 100).toDouble();
    final adjustedVibration = math
        .max(0, vibration + wobble * 0.008)
        .toDouble();
    final adjustedAirTemp = airTemp + wobble * 0.1;
    final adjustedAirHumidity = (airHumidity + wobble * 0.5)
        .clamp(0, 100)
        .toDouble();
    final soilRawAdc =
        (4095 - (adjustedMoisture / 100.0) * (4095 - 800)).round().clamp(
          800,
          4095,
        );
    final soilZone = soilRawAdc < ThresholdConfig.soilBasahMaxAdc
        ? TerraSoilZone.basah
        : (soilRawAdc < ThresholdConfig.soilLembapMaxAdc
              ? TerraSoilZone.lembap
              : TerraSoilZone.kering);
    final tilt3d = math.max(adjustedRoll.abs(), adjustedPitch.abs());
    final tiltMed2s = math.max(0.0, tilt3d - 0.3);

    return RealtimeTelemetry(
      status: status,
      roll: adjustedRoll,
      pitch: adjustedPitch,
      tilt3d: tilt3d,
      tiltMed2s: tiltMed2s,
      moisture: adjustedMoisture,
      soilRawAdc: soilRawAdc,
      soilZone: soilZone,
      vibrationDelta: adjustedVibration,
      airTemp: adjustedAirTemp,
      airHumidity: adjustedAirHumidity,
      gpsLat: -7.05210 + wobble * 0.00002,
      gpsLng: 110.43550 + wobble * 0.00002,
      gpsSats: 8,
      gpsValid: true,
      ledBlue: status == TerraStatus.aman ? 1 : 0,
      ledYellow: status == TerraStatus.waspada ? 1 : 0,
      ledRed: status == TerraStatus.bahaya ? 1 : 0,
      buzzerActive: status == TerraStatus.aman ? 0 : 1,
      sensorFault: false,
      timestamp: timestamp.millisecondsSinceEpoch,
    );
  }

  bool _isLiveScenario(MockScenario value) {
    return value == MockScenario.aman ||
        value == MockScenario.waspada ||
        value == MockScenario.bahaya;
  }
}
