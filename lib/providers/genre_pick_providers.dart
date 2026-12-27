import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/fire_and_log.dart';
import 'database_providers.dart';
import 'startup_providers.dart' show startupSettledProvider;

/// Computes the genres of the songs that need it (phase 273): once the app has settled, then each time the
/// songs or their tags are written. Watched from the app's root.
final genrePickStartProvider = Provider<void>((ref) {
  var disposed = false, running = false, again = false;
  StreamSubscription<Object?>? changes;
  ref.onDispose(() {
    disposed = true;
    changes?.cancel();
  });

  Future<void> run() async {
    again = true;
    if (running) return;
    running = true;
    try {
      final picks = ref.read(genrePickRepositoryProvider);
      while (again && !disposed) {
        again = false;
        final n = await picks.refresh(cancelled: () => disposed);
        if (n > 0) AppLog.d('genres: $n songs computed');
      }
    } on Object catch (e, st) {
      AppLog.w('genres not computed, will carry on at the next change', e, st);
    } finally {
      running = false;
    }
  }

  ref.read(startupSettledProvider.future).then((_) {
    if (disposed) return;
    final db = ref.read(databaseProvider);
    changes = db.tableUpdates(TableUpdateQuery.onAllTables([db.tracks, db.trackGenres])).listen((_) => fireAndLog(run(), 'genres'));
    fireAndLog(run(), 'genres');
  });
});
