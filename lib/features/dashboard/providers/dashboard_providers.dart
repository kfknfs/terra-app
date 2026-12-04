import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../data/models/reading.dart';
import '../../../data/repositories/firebase_history_repository.dart';
import '../../../data/repositories/firebase_reading_repository.dart';
import '../../../data/repositories/history_repository.dart';
import '../../../data/repositories/mock_history_repository.dart';
import '../../../data/repositories/mock_reading_repository.dart';
import '../../../data/repositories/reading_repository.dart';

/// Instance tunggal [MockReadingRepository] agar panel debug dan stream
/// Dashboard membaca sumber mock yang sama.
final mockReadingRepositoryProvider = Provider<MockReadingRepository>((ref) {
  final repo = MockReadingRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

/// Satu-satunya titik pemilihan implementasi [ReadingRepository].
///
/// Build rilis selalu memaksa [FirebaseReadingRepository] lewat
/// [AppConfig.useMock].
final readingRepositoryProvider = Provider<ReadingRepository>((ref) {
  if (AppConfig.useMock) {
    return ref.watch(mockReadingRepositoryProvider);
  }
  return FirebaseReadingRepository();
});

/// Satu-satunya titik pemilihan implementasi [HistoryRepository].
final historyRepositoryProvider = Provider<HistoryRepository>((ref) {
  if (AppConfig.useMock) {
    return MockHistoryRepository();
  }
  return FirebaseHistoryRepository();
});

/// Pengendali skenario aktif untuk panel debug mode mock.
final mockScenarioProvider =
    NotifierProvider<MockScenarioController, MockScenario>(
      MockScenarioController.new,
    );

class MockScenarioController extends Notifier<MockScenario> {
  @override
  MockScenario build() => ref.watch(mockReadingRepositoryProvider).scenario;

  void select(MockScenario next) {
    state = next;
    ref.read(mockReadingRepositoryProvider).setScenario(next);
  }
}

/// Stream pembacaan sensor real-time dari repository terpilih.
///
/// Auto-retry Riverpod dinonaktifkan agar kesalahan seperti `permission-denied`
/// langsung tampil jelas di layar bersama tombol `Coba lagi`.
final readingProvider = StreamProvider<Reading?>(
  (ref) => ref.watch(readingRepositoryProvider).watchRealtime(),
  retry: (_, _) => null,
);
