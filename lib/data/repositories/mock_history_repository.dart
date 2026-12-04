import '../models/history_entry.dart';
import '../models/node_status.dart';
import 'history_repository.dart';

/// Implementasi [HistoryRepository] dengan data contoh untuk pengembangan lokal.
class MockHistoryRepository implements HistoryRepository {
  MockHistoryRepository({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  @override
  Stream<List<HistoryEntry>> watchRecent({int limit = 10}) {
    final baseMs = _now().millisecondsSinceEpoch;
    final items = <HistoryEntry>[
      HistoryEntry(
        id: 'mock_10',
        statusLama: NodeStatus.waspada,
        statusBaru: NodeStatus.bahaya,
        pemicu: 'Kemiringan dan kelembapan meningkat tajam',
        roll: 14.2,
        pitch: 34.8,
        moisture: 83.1,
        vibration: 1,
        vibrationDelta: 2.34,
        timestampMs: baseMs - const Duration(minutes: 1).inMilliseconds,
      ),
      HistoryEntry(
        id: 'mock_09',
        statusLama: NodeStatus.aman,
        statusBaru: NodeStatus.waspada,
        pemicu: 'Getaran dan kelembapan tanah naik',
        roll: 8.4,
        pitch: 21.7,
        moisture: 62.5,
        vibration: 1,
        vibrationDelta: 0.68,
        timestampMs: baseMs - const Duration(minutes: 4).inMilliseconds,
      ),
      HistoryEntry(
        id: 'mock_08',
        statusLama: NodeStatus.waspada,
        statusBaru: NodeStatus.aman,
        pemicu: 'Pembacaan sensor kembali stabil',
        roll: -2.3,
        pitch: 12.6,
        moisture: 45.2,
        vibration: 0,
        vibrationDelta: 0.02,
        timestampMs: baseMs - const Duration(minutes: 9).inMilliseconds,
      ),
      HistoryEntry(
        id: 'mock_07',
        statusLama: NodeStatus.aman,
        statusBaru: NodeStatus.waspada,
        pemicu: 'Kelembapan tanah melewati batas waspada',
        roll: 6.9,
        pitch: 18.3,
        moisture: 64.0,
        vibration: 0,
        vibrationDelta: 0.03,
        timestampMs: baseMs - const Duration(minutes: 14).inMilliseconds,
      ),
      HistoryEntry(
        id: 'mock_06',
        statusLama: NodeStatus.bahaya,
        statusBaru: NodeStatus.aman,
        pemicu: 'Kondisi lereng kembali stabil',
        roll: 1.1,
        pitch: 9.4,
        moisture: 41.0,
        vibration: 0,
        vibrationDelta: 0.03,
        timestampMs: baseMs - const Duration(minutes: 19).inMilliseconds,
      ),
      HistoryEntry(
        id: 'mock_05',
        statusLama: NodeStatus.waspada,
        statusBaru: NodeStatus.bahaya,
        pemicu: 'Getaran kejut terdeteksi pada lereng',
        roll: 12.8,
        pitch: 31.2,
        moisture: 81.5,
        vibration: 1,
        vibrationDelta: 2.15,
        timestampMs: baseMs - const Duration(minutes: 25).inMilliseconds,
      ),
      HistoryEntry(
        id: 'mock_04',
        statusLama: NodeStatus.aman,
        statusBaru: NodeStatus.waspada,
        pemicu: 'Kemiringan lereng mulai bergeser',
        roll: 9.7,
        pitch: 24.9,
        moisture: 73.2,
        vibration: 1,
        vibrationDelta: 0.62,
        timestampMs: baseMs - const Duration(minutes: 31).inMilliseconds,
      ),
      HistoryEntry(
        id: 'mock_03',
        statusLama: NodeStatus.waspada,
        statusBaru: NodeStatus.aman,
        pemicu: 'Kondisi lereng kembali normal',
        roll: -0.6,
        pitch: 8.2,
        moisture: 38.7,
        vibration: 0,
        vibrationDelta: 0.02,
        timestampMs: baseMs - const Duration(minutes: 38).inMilliseconds,
      ),
      HistoryEntry(
        id: 'mock_02',
        statusLama: NodeStatus.aman,
        statusBaru: NodeStatus.waspada,
        pemicu: 'Kelembapan tanah meningkat setelah penyiraman',
        roll: 5.2,
        pitch: 16.1,
        moisture: 60.8,
        vibration: 0,
        vibrationDelta: 0.03,
        timestampMs: baseMs - const Duration(minutes: 45).inMilliseconds,
      ),
      HistoryEntry(
        id: 'mock_01',
        statusLama: NodeStatus.aman,
        statusBaru: NodeStatus.aman,
        pemicu: 'Pemantauan dimulai',
        roll: -1.4,
        pitch: 7.5,
        moisture: 35.4,
        vibration: 0,
        vibrationDelta: 0.01,
        timestampMs: baseMs - const Duration(minutes: 52).inMilliseconds,
      ),
    ];

    final hasil = limit > 0 && items.length > limit
        ? items.sublist(0, limit)
        : items;
    return Stream<List<HistoryEntry>>.value(hasil);
  }
}
