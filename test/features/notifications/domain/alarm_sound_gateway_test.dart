import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/features/notifications/domain/alarm_sound_gateway.dart';
import 'package:terra/features/notifications/providers/notification_providers.dart';

/// Fake gateway yang mencatat urutan pemanggilan untuk menguji kontrak.
class _RecordingAlarmSoundGateway implements AlarmSoundGateway {
  final List<String> calls = <String>[];

  @override
  Future<void> playWaspada() async {
    calls.add('playWaspada');
  }

  @override
  Future<void> startBahayaLoop() async {
    calls.add('startBahayaLoop');
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
  }

  @override
  Future<void> dispose() async {
    calls.add('dispose');
  }
}

void main() {
  group('NoopAlarmSoundGateway', () {
    test('semua method selesai tanpa melempar exception', () async {
      const gateway = NoopAlarmSoundGateway();

      await expectLater(gateway.playWaspada(), completes);
      await expectLater(gateway.startBahayaLoop(), completes);
      await expectLater(gateway.stop(), completes);
      await expectLater(gateway.dispose(), completes);
    });
  });

  group('kontrak AlarmSoundGateway', () {
    test('fake mencatat urutan pemanggilan method', () async {
      final gateway = _RecordingAlarmSoundGateway();

      await gateway.playWaspada();
      await gateway.startBahayaLoop();
      await gateway.stop();
      await gateway.dispose();

      expect(gateway.calls, [
        'playWaspada',
        'startBahayaLoop',
        'stop',
        'dispose',
      ]);
    });

    test('alarmSoundGatewayProvider dapat di-override di test', () {
      final fake = _RecordingAlarmSoundGateway();
      final container = ProviderContainer(
        overrides: [alarmSoundGatewayProvider.overrideWithValue(fake)],
      );
      addTearDown(container.dispose);

      expect(container.read(alarmSoundGatewayProvider), same(fake));
    });
  });
}
