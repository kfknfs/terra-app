import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../dashboard/domain/mock_scenario.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../data/firebase_history_repository.dart';
import '../data/history_export_gateway.dart';
import '../data/mock_history_repository.dart';
import '../domain/history_entry.dart';
import '../domain/history_filter.dart';
import '../domain/history_repository.dart';

/// Satu-satunya tempat pemilihan implementasi data Riwayat.
///
/// [AppConfig.useMock] sudah memaksa Firebase pada build rilis.
final historyRepositoryProvider = Provider<HistoryRepository>((ref) {
  if (AppConfig.useMock) {
    final scenario = ref.watch(mockScenarioProvider);
    final now = ref.read(clockProvider)();
    final repository = MockHistoryRepository(
      anchor: now,
      empty: scenario == MockScenario.menungguData,
    );
    ref.onDispose(repository.dispose);
    return repository;
  }

  final repository = FirebaseHistoryRepository();
  ref.onDispose(repository.dispose);
  return repository;
});

/// Stream daftar riwayat terbaru dari repository aktif.
///
/// Retry dinonaktifkan agar error seperti `permission-denied` langsung tampil
/// sebagai pesan yang jelas di UI alih-alih tertahan di status loading.
final historyEntriesProvider = StreamProvider<List<HistoryEntry>>((ref) {
  final repository = ref.watch(historyRepositoryProvider);
  return repository.watchHistory();
}, retry: (_, _) => null);

/// Filter status aktif pada tab Riwayat.
final historyFilterProvider =
    NotifierProvider<HistoryFilterController, HistoryFilter>(
      HistoryFilterController.new,
    );

class HistoryFilterController extends Notifier<HistoryFilter> {
  @override
  HistoryFilter build() => HistoryFilter.semua;

  void select(HistoryFilter filter) {
    if (state != filter) {
      state = filter;
    }
  }
}

/// Gateway ekspor laporan CSV dari tab Riwayat.
final historyExportGatewayProvider = Provider<HistoryExportGateway>(
  (ref) => AndroidHistoryExportGateway(),
);
