import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/threshold_config.dart';
import '../data/firebase_dashboard_repository.dart';
import '../data/mock_dashboard_repository.dart';
import '../domain/dashboard_condition.dart';
import '../domain/dashboard_repository.dart';
import '../domain/dashboard_view_state.dart';
import '../domain/mock_scenario.dart';
import '../domain/realtime_telemetry.dart';

/// Jam yang bisa diganti saat pengujian.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Skenario mock yang sedang dipilih. Hanya dipakai pada build debug.
final mockScenarioProvider =
    NotifierProvider<MockScenarioController, MockScenario>(
      MockScenarioController.new,
    );

class MockScenarioController extends Notifier<MockScenario> {
  @override
  MockScenario build() => MockScenario.aman;

  void select(MockScenario scenario) {
    if (state != scenario) {
      state = scenario;
    }
  }
}

/// Satu-satunya tempat pemilihan implementasi data Dashboard.
///
/// [AppConfig.useMock] sudah memaksa Firebase pada build rilis.
final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  if (AppConfig.useMock) {
    final scenario = ref.watch(mockScenarioProvider);
    final repository = MockDashboardRepository(scenario: scenario);
    ref.onDispose(repository.dispose);
    return repository;
  }

  final repository = FirebaseDashboardRepository();
  ref.onDispose(repository.dispose);
  return repository;
});

/// State Dashboard siap-render, diperbarui tiap detik oleh timer kesegaran.
final dashboardViewModelProvider =
    NotifierProvider<DashboardController, DashboardViewState>(
      DashboardController.new,
    );

class DashboardController extends Notifier<DashboardViewState> {
  final List<StreamSubscription<Object?>> _subscriptions = [];
  final List<TrendPoint> _trend = [];

  Timer? _timer;
  RealtimeTelemetry? _telemetry;
  bool _connected = true;
  Object? _connectionError;
  Object? _telemetryError;
  Duration _offset = Duration.zero;
  Duration? _latency;
  int? _lastTrendTimestamp;
  bool _initialized = false;

  @override
  DashboardViewState build() {
    final repository = ref.watch(dashboardRepositoryProvider);

    ref.onDispose(_reset);
    _reset();

    _subscriptions.add(
      repository.watchConnection().listen(
        _onConnection,
        onError: _onConnectionError,
      ),
    );
    _subscriptions.add(
      repository.watchTelemetry().listen(
        _onTelemetry,
        onError: _onTelemetryError,
      ),
    );
    _subscriptions.add(
      repository.watchServerTimeOffset().listen(_onOffset, onError: (_) {}),
    );

    // Timer inilah yang membuat data otomatis berubah menjadi usang meskipun
    // tidak ada pembacaan baru dari Firebase.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _recompute());

    final initial = _computeState();
    _initialized = true;
    return initial;
  }

  Future<void> retry() {
    return ref.read(dashboardRepositoryProvider).retry();
  }

  void _onConnection(bool connected) {
    _connected = connected;
    _connectionError = null;
    _recompute();
  }

  void _onConnectionError(Object error) {
    _connected = false;
    _connectionError = error;
    _recompute();
  }

  void _onTelemetry(RealtimeTelemetry? reading) {
    final previous = _telemetry;
    _telemetry = reading;
    _telemetryError = null;

    if (reading == null) {
      _latency = null;
    } else if (reading.hasReading) {
      final timestamp = reading.timestamp!;
      final previousTimestamp = previous?.timestamp;

      // Hanya pembacaan yang lebih baru yang dihitung sebagai data masuk.
      if (previousTimestamp == null || timestamp > previousTimestamp) {
        _latency = _serverNow().difference(reading.timestampDate!);

        if (_lastTrendTimestamp == null || timestamp > _lastTrendTimestamp!) {
          _trend.add(TrendPoint.fromTelemetry(reading));
          _lastTrendTimestamp = timestamp;
        }
      }
    }

    _trimTrend();
    _recompute();
  }

  void _onTelemetryError(Object error) {
    _telemetryError = error;
    _recompute();
  }

  void _onOffset(Duration offset) {
    _offset = offset;
    _recompute();
  }

  void _recompute() {
    if (!_initialized) {
      return;
    }
    _trimTrend();
    final next = _computeState();
    // Hindari rebuild 1 Hz sia-sia saat kondisi menunggu/putus dan usia data
    // tidak berubah atau grafik tren sedang kosong.
    if (state.condition == next.condition &&
        identical(state.telemetry, next.telemetry) &&
        state.connected == next.connected &&
        state.errorMessage == next.errorMessage &&
        state.trend.length == next.trend.length &&
        state.dataAge?.inSeconds == next.dataAge?.inSeconds &&
        (!next.condition.isLive || next.trend.isEmpty)) {
      return;
    }
    state = next;
  }

  DashboardViewState _computeState() {
    final serverNow = _serverNow();
    final reading = _telemetry;
    final connected = _connected && _telemetryError == null;
    final hasReading = reading?.hasReading ?? false;
    final age = hasReading
        ? serverNow.difference(reading!.timestampDate!)
        : null;

    final condition = resolveDashboardCondition(
      connected: connected,
      hasReading: hasReading,
      age: age,
      status: reading?.status,
    );

    return DashboardViewState(
      condition: condition,
      serverNow: serverNow,
      telemetry: reading,
      dataAge: age,
      latency: _latency,
      trend: List<TrendPoint>.unmodifiable(_trend),
      connected: connected,
      errorMessage: _telemetryError?.toString() ?? _connectionError?.toString(),
    );
  }

  void _trimTrend() {
    final cutoff = _serverNow().subtract(ThresholdConfig.trendWindow);
    _trend.removeWhere((point) => point.timestamp.isBefore(cutoff));

    final excess = _trend.length - ThresholdConfig.maxTrendPoints;
    if (excess > 0) {
      _trend.removeRange(0, excess);
    }
  }

  DateTime _serverNow() {
    return ref.read(clockProvider)().add(_offset);
  }

  void _reset() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();

    _timer?.cancel();
    _timer = null;
    _telemetry = null;
    _connected = true;
    _connectionError = null;
    _telemetryError = null;
    _offset = Duration.zero;
    _latency = null;
    _lastTrendTimestamp = null;
    _trend.clear();
    _initialized = false;
  }
}
