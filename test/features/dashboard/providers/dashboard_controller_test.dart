import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/config/threshold_config.dart';
import 'package:terra/features/dashboard/domain/dashboard_condition.dart';
import 'package:terra/features/dashboard/domain/dashboard_view_state.dart';
import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';

import '../../../support/dashboard_fixtures.dart';
import '../../../support/fake_dashboard_repository.dart';

/// Memberi kesempatan stream async* dan microtask Riverpod untuk selesai.
Future<void> _flush() async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

ProviderContainer _container(
  FakeDashboardRepository repository,
  DateTime Function() clock,
) {
  final container = ProviderContainer(
    overrides: [
      dashboardRepositoryProvider.overrideWithValue(repository),
      clockProvider.overrideWithValue(clock),
    ],
  );
  final subscription = container.listen(
    dashboardViewModelProvider,
    (_, _) {},
    fireImmediately: true,
  );

  addTearDown(() {
    subscription.close();
    container.dispose();
    repository.dispose();
  });

  return container;
}

DashboardViewState _state(ProviderContainer container) {
  return container.read(dashboardViewModelProvider);
}

void main() {
  test('status firmware yang segar menjadi kondisi live', () async {
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman),
    );
    final container = _container(repository, () => dashboardTestNow);
    await _flush();

    expect(_state(container).condition, DashboardCondition.aman);
    expect(_state(container).hasReading, isTrue);
    expect(_state(container).telemetry?.status, TerraStatus.aman);
  });

  test('koneksi terputus menang walau data masih tersimpan', () async {
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.bahaya),
      connected: false,
    );
    final container = _container(repository, () => dashboardTestNow);
    await _flush();

    expect(_state(container).condition, DashboardCondition.koneksiTerputus);
    expect(_state(container).connected, isFalse);
  });

  test('node tanpa pembacaan menjadi menunggu data', () async {
    final repository = FakeDashboardRepository(telemetry: null);
    final container = _container(repository, () => dashboardTestNow);
    await _flush();

    expect(_state(container).condition, DashboardCondition.menungguData);
    expect(_state(container).hasReading, isFalse);
  });

  test('timestamp lama menjadi data usang', () async {
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(
        TerraStatus.waspada,
        at: dashboardTestNow.subtract(const Duration(seconds: 30)),
      ),
    );
    final container = _container(repository, () => dashboardTestNow);
    await _flush();

    expect(_state(container).condition, DashboardCondition.dataUsang);
    expect(_state(container).dataAge, const Duration(seconds: 30));
  });

  test('timer kesegaran mengubah live menjadi data usang', () async {
    var now = dashboardTestNow;
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman),
    );
    final container = _container(repository, () => now);
    await _flush();

    expect(_state(container).condition, DashboardCondition.aman);

    now = now.add(const Duration(seconds: 11));
    await Future<void>.delayed(const Duration(milliseconds: 1300));

    expect(_state(container).condition, DashboardCondition.dataUsang);
  });

  test('pembacaan baru lewat stream memperbarui status', () async {
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman),
    );
    final container = _container(repository, () => dashboardTestNow);
    await _flush();

    repository.emitTelemetry(
      telemetryFor(
        TerraStatus.bahaya,
        at: dashboardTestNow.add(const Duration(seconds: 1)),
      ),
    );
    await _flush();

    expect(_state(container).condition, DashboardCondition.bahaya);
    expect(_state(container).telemetry?.status, TerraStatus.bahaya);
  });

  test('retry meneruskan permintaan ke repository dan kembali live', () async {
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman),
      connected: false,
    );
    final container = _container(repository, () => dashboardTestNow);
    await _flush();

    expect(_state(container).condition, DashboardCondition.koneksiTerputus);

    await container.read(dashboardViewModelProvider.notifier).retry();
    await _flush();

    expect(repository.retryCount, 1);
    expect(_state(container).condition, DashboardCondition.aman);
  });

  test('ambang ML dan kapasitas buffer tren 2 Hz sesuai firmware ESP32', () async {
    expect(ThresholdConfig.tiltWaspada, 3.0);
    expect(ThresholdConfig.tiltBahaya, 14.0);
    expect(ThresholdConfig.tiltBahayaNormal, 16.0);
    expect(ThresholdConfig.soilBasahMaxAdc, 1809);
    expect(ThresholdConfig.soilLembapMaxAdc, 3369);
    expect(ThresholdConfig.maxTrendPoints, 1200);

    final start = dashboardTestNow.subtract(const Duration(seconds: 225));
    final repository = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.aman, at: start),
    );
    final container = _container(repository, () => dashboardTestNow);
    await _flush();

    for (var i = 1; i < 450; i++) {
      repository.emitTelemetry(
        telemetryFor(
          TerraStatus.aman,
          at: start.add(Duration(milliseconds: i * 500)),
        ),
      );
    }
    await _flush();

    expect(_state(container).trend.length, 450);
  });

  test('status FAULT dengan sensor_fault true tetap menungguData dan tidak dianggap AMAN', () async {
    final repository = FakeDashboardRepository(
      telemetry: RealtimeTelemetry.fromMap({
        'status': 'FAULT',
        'sensor_fault': true,
        'timestamp': dashboardTestNow.millisecondsSinceEpoch,
      }),
    );
    final container = _container(repository, () => dashboardTestNow);
    await _flush();

    expect(_state(container).condition, DashboardCondition.menungguData);
    expect(_state(container).hasReading, isFalse);
    expect(_state(container).telemetry?.isSensorFault, isTrue);
  });
}
