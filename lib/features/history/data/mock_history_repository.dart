import '../../dashboard/domain/terra_status.dart';
import '../domain/history_entry.dart';
import '../domain/history_repository.dart';

/// Sumber data riwayat tiruan untuk mode mock dan pratinjau desain.
///
/// Urutan dan angka contoh mengikuti 10 perubahan status di frame Figma
/// `docs/design/Riwayat.pdf` agar filter Semua / Aman / Waspada / Bahaya dapat
/// diuji sebelum ESP32 mengirim data ke Firebase.
class MockHistoryRepository implements HistoryRepository {
  MockHistoryRepository({DateTime? anchor, this.empty = false})
    : _anchor = anchor ?? DateTime.now();

  final DateTime _anchor;
  final bool empty;

  @override
  Stream<List<HistoryEntry>> watchHistory() {
    if (empty) {
      return Stream<List<HistoryEntry>>.value(const []);
    }
    return Stream<List<HistoryEntry>>.value(buildSampleEntries(_anchor));
  }

  @override
  void dispose() {}

  /// Membangun 10 entri riwayat contoh relatif terhadap [anchor].
  static List<HistoryEntry> buildSampleEntries(DateTime anchor) {
    int at(Duration offset) => anchor.subtract(offset).millisecondsSinceEpoch;

    return List<HistoryEntry>.unmodifiable([
      HistoryEntry(
        id: 'mock_10',
        statusLama: TerraStatus.waspada,
        statusBaru: TerraStatus.bahaya,
        roll: 14.2,
        pitch: 34.8,
        moisture: 83.1,
        vibration: 0.46,
        vibrationDelta: 0.46,
        timestamp: at(Duration.zero),
      ),
      HistoryEntry(
        id: 'mock_09',
        statusLama: TerraStatus.aman,
        statusBaru: TerraStatus.waspada,
        roll: 11.0,
        pitch: 27.6,
        moisture: 71.4,
        vibration: 0.19,
        vibrationDelta: 0.19,
        timestamp: at(const Duration(seconds: 55)),
      ),
      HistoryEntry(
        id: 'mock_08',
        statusLama: TerraStatus.waspada,
        statusBaru: TerraStatus.aman,
        roll: -2.3,
        pitch: 12.6,
        moisture: 45.2,
        vibration: 0.03,
        vibrationDelta: 0.03,
        timestamp: at(const Duration(minutes: 2, seconds: 12)),
      ),
      HistoryEntry(
        id: 'mock_07',
        statusLama: TerraStatus.aman,
        statusBaru: TerraStatus.waspada,
        roll: 6.9,
        pitch: 18.3,
        moisture: 64.0,
        vibration: 0.03,
        vibrationDelta: 0.03,
        timestamp: at(const Duration(minutes: 5, seconds: 27)),
      ),
      HistoryEntry(
        id: 'mock_06',
        statusLama: TerraStatus.bahaya,
        statusBaru: TerraStatus.aman,
        roll: 1.1,
        pitch: 9.4,
        moisture: 41.0,
        vibration: 0.03,
        vibrationDelta: 0.03,
        timestamp: at(const Duration(minutes: 7, seconds: 5)),
      ),
      HistoryEntry(
        id: 'mock_05',
        statusLama: TerraStatus.waspada,
        statusBaru: TerraStatus.bahaya,
        roll: 12.8,
        pitch: 31.2,
        moisture: 81.5,
        vibration: 0.46,
        vibrationDelta: 0.46,
        timestamp: at(const Duration(minutes: 10, seconds: 34)),
      ),
      HistoryEntry(
        id: 'mock_04',
        statusLama: TerraStatus.aman,
        statusBaru: TerraStatus.waspada,
        roll: 9.7,
        pitch: 24.9,
        moisture: 73.2,
        vibration: 0.19,
        vibrationDelta: 0.19,
        timestamp: at(const Duration(minutes: 11, seconds: 19)),
      ),
      HistoryEntry(
        id: 'mock_03',
        statusLama: TerraStatus.waspada,
        statusBaru: TerraStatus.aman,
        roll: -0.6,
        pitch: 8.2,
        moisture: 38.7,
        vibration: 0.03,
        vibrationDelta: 0.03,
        timestamp: at(const Duration(minutes: 13, seconds: 57)),
      ),
      HistoryEntry(
        id: 'mock_02',
        statusLama: TerraStatus.aman,
        statusBaru: TerraStatus.waspada,
        roll: 5.2,
        pitch: 16.1,
        moisture: 60.8,
        vibration: 0.03,
        vibrationDelta: 0.03,
        timestamp: at(const Duration(minutes: 16, seconds: 41)),
      ),
      HistoryEntry(
        id: 'mock_01',
        statusLama: null,
        statusBaru: TerraStatus.aman,
        roll: -1.4,
        pitch: 7.5,
        moisture: 35.4,
        vibration: 0.03,
        vibrationDelta: 0.03,
        timestamp: at(const Duration(minutes: 20, seconds: 7)),
      ),
    ]);
  }
}
