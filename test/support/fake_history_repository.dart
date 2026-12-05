import 'dart:async';

import 'package:terra/features/history/domain/history_entry.dart';
import 'package:terra/features/history/domain/history_repository.dart';

/// Repository Riwayat tiruan dengan kendali penuh untuk pengujian unit/widget.
class FakeHistoryRepository implements HistoryRepository {
  FakeHistoryRepository({this.initialEntries, this.initialError});

  final List<HistoryEntry>? initialEntries;
  Object? initialError;
  int watchCount = 0;

  final StreamController<List<HistoryEntry>> _controller =
      StreamController<List<HistoryEntry>>.broadcast();

  void clearInitialError() {
    initialError = null;
  }

  void emit(List<HistoryEntry> entries) {
    if (!_controller.isClosed) {
      _controller.add(entries);
    }
  }

  void emitError(Object error) {
    if (!_controller.isClosed) {
      _controller.addError(error);
    }
  }

  @override
  Stream<List<HistoryEntry>> watchHistory() async* {
    watchCount += 1;
    final error = initialError;
    if (error != null) {
      yield* Stream<List<HistoryEntry>>.error(error);
      return;
    }
    final initial = initialEntries;
    if (initial != null) {
      yield initial;
    }
    yield* _controller.stream;
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}
