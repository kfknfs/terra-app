import 'package:flutter_test/flutter_test.dart';
import 'package:terra/data/models/history_entry.dart';
import 'package:terra/data/models/node_status.dart';
import 'package:terra/data/models/reading.dart';

void main() {
  group('parseNodeStatus', () {
    test('mengenali AMAN, WASPADA, dan BAHAYA dengan spasi atau huruf kecil', () {
      expect(parseNodeStatus('AMAN'), NodeStatus.aman);
      expect(parseNodeStatus(' waspada '), NodeStatus.waspada);
      expect(parseNodeStatus('Bahaya'), NodeStatus.bahaya);
    });

    test('mengembalikan null untuk nilai tidak dikenal atau bukan String', () {
      expect(parseNodeStatus(null), isNull);
      expect(parseNodeStatus(''), isNull);
      expect(parseNodeStatus('DARURAT'), isNull);
      expect(parseNodeStatus(123), isNull);
    });
  });

  group('Reading.tryParse', () {
    test('mengurai campuran int dan double serta mengabaikan field tak dikenal', () {
      final raw = <Object?, Object?>{
        'status': ' waspada ',
        'roll': -2,
        'pitch': 21.7,
        'mpu_roll': -1.9,
        'mpu_pitch': 21.5,
        'adxl_roll': -2.1,
        'adxl_pitch': 21.9,
        'moisture': 62,
        'soil_raw_adc': 2470.4,
        'vibration': 1,
        'vibration_delta': 0.68,
        'air_temp': 28,
        'air_humidity': 74.5,
        'led_blue': 0,
        'led_yellow': 1,
        'led_red': false,
        'buzzer_active': true,
        'timestamp': 1795592144222,
        'field_baru_masa_depan': 'diabaikan',
      };

      final reading = Reading.tryParse(raw);
      expect(reading, isNotNull);
      expect(reading!.status, NodeStatus.waspada);
      expect(reading.roll, -2.0);
      expect(reading.pitch, 21.7);
      expect(reading.mpuRoll, -1.9);
      expect(reading.adxlPitch, 21.9);
      expect(reading.moisture, 62.0);
      expect(reading.soilRawAdc, 2470);
      expect(reading.vibration, 1.0);
      expect(reading.vibrationDelta, 0.68);
      expect(reading.airTemp, 28.0);
      expect(reading.airHumidity, 74.5);
      expect(reading.ledBlue, isFalse);
      expect(reading.ledYellow, isTrue);
      expect(reading.ledRed, isFalse);
      expect(reading.buzzerActive, isTrue);
      expect(reading.timestampMs, 1795592144222);
      expect(reading.sudutEfektif, 21.7);
      expect(reading.adaGetaran, isTrue);
      expect(reading.valid, isTrue);
    });

    test('tahan terhadap field hilang, null, NaN, dan timestamp 0', () {
      final reading = Reading.tryParse(<Object?, Object?>{
        'status': 'TIDAK_DIKENAL',
        'roll': double.nan,
        'pitch': 'bukan_angka',
        'moisture': null,
        'timestamp': 0,
      });

      expect(reading, isNotNull);
      expect(reading!.status, isNull);
      expect(reading.roll, isNull);
      expect(reading.pitch, isNull);
      expect(reading.moisture, isNull);
      expect(reading.timestampMs, isNull);
      expect(reading.sudutEfektif, isNull);
      expect(reading.adaGetaran, isFalse);
      expect(reading.valid, isFalse);
    });

    test('mengembalikan null jika snapshot bukan Map', () {
      expect(Reading.tryParse(null), isNull);
      expect(Reading.tryParse('teks'), isNull);
      expect(Reading.tryParse([1, 2, 3]), isNull);
    });
  });

  group('HistoryEntry.tryParse', () {
    test('mengurai entri /history dengan aman', () {
      final entry = HistoryEntry.tryParse('log_01', <Object?, Object?>{
        'status_lama': 'AMAN',
        'status_baru': 'BAHAYA',
        'pemicu': ' Getaran tinggi ',
        'roll': 14,
        'pitch': 34.8,
        'moisture': 83.1,
        'vibration': 1,
        'vibration_delta': 2.34,
        'timestamp': 1795592144222,
      });

      expect(entry, isNotNull);
      expect(entry!.id, 'log_01');
      expect(entry.statusLama, NodeStatus.aman);
      expect(entry.statusBaru, NodeStatus.bahaya);
      expect(entry.pemicu, 'Getaran tinggi');
      expect(entry.roll, 14.0);
      expect(entry.pitch, 34.8);
      expect(entry.moisture, 83.1);
      expect(entry.vibrationDelta, 2.34);
      expect(entry.timestampMs, 1795592144222);
    });

    test('mengembalikan null jika nilai entri bukan Map', () {
      expect(HistoryEntry.tryParse('log_02', null), isNull);
      expect(HistoryEntry.tryParse('log_02', 42), isNull);
    });
  });
}
