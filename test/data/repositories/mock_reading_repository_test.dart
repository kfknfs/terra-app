import 'package:flutter_test/flutter_test.dart';
import 'package:terra/data/models/node_status.dart';
import 'package:terra/data/models/reading.dart';
import 'package:terra/data/repositories/mock_reading_repository.dart';

void main() {
  test('MockReadingRepository memancarkan skenario awal dan berganti skenario', () async {
    final fixedNow = DateTime(2026, 12, 4, 14, 32, 7);
    final repo = MockReadingRepository(
      initialScenario: MockScenario.aman,
      emitInterval: Duration.zero,
      now: () => fixedNow,
    );
    addTearDown(repo.dispose);

    final events = <Reading?>[];
    final sub = repo.watchRealtime().listen(events.add);
    addTearDown(sub.cancel);

    await Future<void>.delayed(Duration.zero);
    expect(events, hasLength(1));
    expect(events.last?.status, NodeStatus.aman);
    expect(events.last?.ledBlue, isTrue);

    repo.setScenario(MockScenario.waspada);
    await Future<void>.delayed(Duration.zero);
    expect(events.last?.status, NodeStatus.waspada);
    expect(events.last?.ledYellow, isTrue);

    repo.setScenario(MockScenario.bahaya);
    await Future<void>.delayed(Duration.zero);
    expect(events.last?.status, NodeStatus.bahaya);
    expect(events.last?.ledRed, isTrue);
    expect(events.last?.buzzerActive, isTrue);

    repo.setScenario(MockScenario.menunggu);
    await Future<void>.delayed(Duration.zero);
    expect(events.last, isNull);
  });
}
