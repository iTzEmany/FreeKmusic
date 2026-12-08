import 'dart:async';

import 'eta_estimator.dart';
import 'import_events.dart';

/// The rows being searched or enriched right now (a search and the tags of
/// finished downloads go on at the same time), with a stream of the changes.
class ImportStepTracker {
  final _changes = StreamController<ImportSteps>.broadcast();
  final ImportSteps _steps = {};

  ImportSteps get current => Map.unmodifiable(_steps);
  Stream<ImportSteps> get changes => _changes.stream;

  void set(int importId, int rowIndex, ImportStepKind? kind) {
    final key = (importId, rowIndex);
    if (kind == null ? _steps.remove(key) == null : _steps[key] == kind) return;
    if (kind != null) _steps[key] = kind;
    if (!_changes.isClosed) _changes.add(current);
  }

  void close() => _changes.close();
}

/// One [EtaEstimator] per import.
class ImportEtas {
  final _etas = <int, EtaEstimator>{};

  EtaEstimator of(int importId) => _etas.putIfAbsent(importId, EtaEstimator.new);

  /// Time left for [left] more rows of an import; null until it has a pace.
  Duration? remaining(int importId, int left) => _etas[importId]?.remaining(left);

  /// Stops the clock of an import that has an estimator (none is made for it).
  void pause(int importId) => _etas[importId]?.pause();
}
