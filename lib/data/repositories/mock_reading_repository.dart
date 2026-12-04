import 'dart:async';
import 'dart:math' as math;

import '../models/node_status.dart';
import '../models/reading.dart';
import 'reading_repository.dart';

/// Skenario data tiruan untuk pengembangan Dashboard tanpa alat fisik.
enum MockScenario { aman, waspada, bahaya, menunggu }

extension MockScenarioInfo on MockScenario {
  String get label {
    return switch (this) {
      MockScenario.aman => 'Aman',
      MockScenario.waspada => 'Waspada',
      MockScenario.bahaya => 'Bahaya',
      MockScenario.menunggu => 'Menunggu',
    };
  }
}

/// Implementasi [ReadingRepository] berbasis data contoh lokal.
///
/// Memancarkan pembacaan sesuai [scenario] aktif secara berkala selama ada
/// pendengar. Jika [emitInterval] adalah [Duration.zero], timer berkala tidak
/// dijalankan sehingga mudah diuji secara deterministik.
class MockReadingRepository implements ReadingRepository {
  MockReadingRepository({
    MockScenario initialScenario = MockScenario.aman,
    this.emitInterval = const Duration(seconds: 1),
    DateTime Function()? now,
  }) : _scenario = initialScenario,
       _now = now ?? DateTime.now {
    _controller = StreamController<Reading?>.broadcast(
      onListen: _mulaiTimer,
      onCancel: _hentikanTimer,
    );
  }

  final Duration emitInterval;
  final DateTime Function() _now;

  late final StreamController<Reading?> _controller;
  MockScenario _scenario;
  Timer? _timer;
  int _tick = 0;
  bool _disposed = false;

  MockScenario get scenario => _scenario;

  @override
  Stream<Reading?> watchRealtime() async* {
    yield _buatPembacaan();
    yield* _controller.stream;
  }

  /// Mengganti skenario aktif dan segera memancarkan data baru.
  void setScenario(MockScenario next) {
    if (_disposed) {
      return;
    }
    _scenario = next;
    _tick = 0;
    if (_controller.hasListener) {
      _controller.add(_buatPembacaan());
    }
  }

  void _mulaiTimer() {
    if (_disposed || emitInterval <= Duration.zero) {
      return;
    }
    _timer?.cancel();
    _timer = Timer.periodic(emitInterval, (_) {
      if (_disposed || !_controller.hasListener) {
        return;
      }
      _tick++;
      _controller.add(_buatPembacaan());
    });
  }

  void _hentikanTimer() {
    _timer?.cancel();
    _timer = null;
  }

  Reading? _buatPembacaan() {
    if (_scenario == MockScenario.menunggu) {
      return null;
    }

    final ts = _now().millisecondsSinceEpoch;
    // Variasi kecil deterministik agar pembaruan stream terlihat hidup.
    final drift = math.sin(_tick * 0.7) * 0.2;
    final vibDrift = (_tick % 3) * 0.01;

    return switch (_scenario) {
      MockScenario.aman => Reading(
        status: NodeStatus.aman,
        roll: -2.3 + drift,
        pitch: 12.6 + drift,
        moisture: 45.2 + drift,
        soilRawAdc: 2890,
        vibration: 0,
        vibrationDelta: 0.02 + vibDrift,
        airTemp: 28.4,
        airHumidity: 68.0,
        ledBlue: true,
        ledYellow: false,
        ledRed: false,
        buzzerActive: false,
        timestampMs: ts,
      ),
      MockScenario.waspada => Reading(
        status: NodeStatus.waspada,
        roll: 8.4 + drift,
        pitch: 21.7 + drift,
        moisture: 62.5 + drift,
        soilRawAdc: 2470,
        vibration: 1,
        vibrationDelta: 0.68 + vibDrift,
        airTemp: 27.6,
        airHumidity: 74.5,
        ledBlue: false,
        ledYellow: true,
        ledRed: false,
        buzzerActive: true,
        timestampMs: ts,
      ),
      MockScenario.bahaya => Reading(
        status: NodeStatus.bahaya,
        roll: 14.2 + drift,
        pitch: 34.8 + drift,
        moisture: 83.1 + drift,
        soilRawAdc: 1965,
        vibration: 1,
        vibrationDelta: 2.34 + vibDrift,
        airTemp: 26.8,
        airHumidity: 82.0,
        ledBlue: false,
        ledYellow: false,
        ledRed: true,
        buzzerActive: true,
        timestampMs: ts,
      ),
      MockScenario.menunggu => null,
    };
  }

  /// Menghentikan timer dan menutup stream.
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _hentikanTimer();
    _controller.close();
  }
}
