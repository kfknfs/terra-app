import 'package:flutter_test/flutter_test.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/history/data/mock_history_repository.dart';
import 'package:terra/features/history/domain/history_entry.dart';
import 'package:terra/features/history/domain/history_filter.dart';

void main() {
  group('HistoryEntry.tryParse', () {
    test('membaca angka int, double, dan string angka secara defensif', () {
      final entry = HistoryEntry.tryParse(
        id: 'push_1',
        map: {
          'status_lama': 'aman',
          'status_baru': ' waspada ',
          'pemicu': 'Uji sensor',
          'roll': 11,
          'pitch': 27.6,
          'moisture': '71.4',
          'vibration': 0.19,
          'timestamp': 1700000000000,
        },
      );

      expect(entry, isNotNull);
      expect(entry!.id, 'push_1');
      expect(entry.statusLama, TerraStatus.aman);
      expect(entry.statusBaru, TerraStatus.waspada);
      expect(entry.transitionLabel, 'Berubah dari AMAN');
      expect(entry.roll, 11.0);
      expect(entry.pitch, 27.6);
      expect(entry.moisture, 71.4);
      expect(entry.vibrationGrams, 0.19);
      expect(entry.timestamp, 1700000000000);
    });

    test('field hilang, null, NaN, dan infinity tidak membuat crash', () {
      final entry = HistoryEntry.tryParse(
        id: 'push_2',
        map: {
          'status_baru': 'BAHAYA',
          'roll': null,
          'pitch': double.nan,
          'moisture': double.infinity,
          'timestamp': 0,
        },
      );

      expect(entry, isNotNull);
      expect(entry!.statusLama, isNull);
      expect(entry.transitionLabel, 'Pemantauan dimulai');
      expect(entry.roll, isNull);
      expect(entry.pitch, isNull);
      expect(entry.moisture, isNull);
      expect(entry.vibrationGrams, isNull);
      expect(entry.timestampDate, isNull);
    });

    test('status_baru hilang, FAULT, atau tak dikenal menghasilkan null', () {
      expect(
        HistoryEntry.tryParse(id: 'bad_1', map: {'status_baru': 'ERROR'}),
        isNull,
      );
      expect(
        HistoryEntry.tryParse(id: 'bad_fault', map: {'status_baru': 'FAULT'}),
        isNull,
      );
      expect(HistoryEntry.tryParse(id: 'bad_2', map: {'roll': 5.0}), isNull);
    });

    test('init_log dengan status_lama sama dengan status_baru tampil sebagai '
        'Pemantauan dimulai', () {
      final entry = HistoryEntry.tryParse(
        id: 'init_log',
        map: {
          'status_lama': 'AMAN',
          'status_baru': 'AMAN',
          'pemicu': 'Inisialisasi struktur database TERRA',
          'roll': 0.0,
          'pitch': 0.0,
          'moisture': 0.0,
          'vibration': 0,
          'timestamp': 1795592144222,
        },
      );

      expect(entry, isNotNull);
      expect(entry!.transitionLabel, 'Pemantauan dimulai');
      expect(entry.vibrationGrams, 0.0);
    });

    test('vibration_delta diprioritaskan di atas flag vibration 0/1 dan toMap bersih', () {
      final withDelta = HistoryEntry.tryParse(
        id: 'v1',
        map: {'status_baru': 'WASPADA', 'vibration': 1, 'vibration_delta': 0.25},
      );
      expect(withDelta!.vibrationGrams, 0.25);
      expect(withDelta.toMap()['vibration_delta'], 0.25);
      expect(withDelta.toMap().containsKey('vibration'), isFalse);

      final flagOnly = HistoryEntry.tryParse(
        id: 'v2',
        map: {'status_baru': 'WASPADA', 'vibration': 1},
      );
      expect(flagOnly!.vibrationGrams, 0.0);
    });
  });

  group('parseHistorySnapshot', () {
    test('mengurutkan terbaru dulu, melewati entri rusak, dan membatasi 10', () {
      final raw = <Object?, Object?>{
        'init_log': {
          'status_lama': 'AMAN',
          'status_baru': 'AMAN',
          'timestamp': 1000,
        },
        'rusak_bukan_map': 'teks',
        'rusak_status': {'status_baru': 'TIDAK_VALID', 'timestamp': 999999},
      };

      for (var i = 1; i <= 12; i++) {
        raw['entry_$i'] = {
          'status_lama': 'AMAN',
          'status_baru': i.isEven ? 'WASPADA' : 'BAHAYA',
          'roll': i.toDouble(),
          'timestamp': 1000 + i * 1000,
        };
      }

      final entries = parseHistorySnapshot(raw, limit: 10);

      expect(entries.length, 10);
      expect(entries.first.id, 'entry_12');
      expect(entries.last.id, 'entry_3');
      for (var i = 1; i < entries.length; i++) {
        expect(entries[i - 1].timestamp!, greaterThan(entries[i].timestamp!));
      }
    });

    test('snapshot null menghasilkan daftar kosong', () {
      expect(parseHistorySnapshot(null), isEmpty);
    });
  });

  group('filterHistoryEntries', () {
    final anchor = DateTime(2026, 11, 20, 14, 32, 7);
    final entries = MockHistoryRepository.buildSampleEntries(anchor);

    test('menyaring sesuai status tanpa mengubah urutan terbaru dulu', () {
      expect(filterHistoryEntries(entries, HistoryFilter.semua).length, 10);

      final aman = filterHistoryEntries(entries, HistoryFilter.aman);
      expect(aman.length, 4);
      expect(aman.every((e) => e.statusBaru == TerraStatus.aman), isTrue);

      final waspada = filterHistoryEntries(entries, HistoryFilter.waspada);
      expect(waspada.length, 4);
      expect(waspada.every((e) => e.statusBaru == TerraStatus.waspada), isTrue);

      final bahaya = filterHistoryEntries(entries, HistoryFilter.bahaya);
      expect(bahaya.length, 2);
      expect(bahaya.every((e) => e.statusBaru == TerraStatus.bahaya), isTrue);
      expect(bahaya.first.id, 'mock_10');
    });
  });
}
