import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/genre_pick_providers.dart';
import 'package:codecore/providers/startup_providers.dart';
import 'package:drift/drift.dart' show TableUpdate, driftRuntimeOptions;
import 'package:drift/native.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Counting extends GenrePickRepository {
  _Counting(super.db);
  var runs = 0;

  @override
  Future<int> refresh({int block = 200, bool Function()? cancelled}) async {
    runs++;
    return 0;
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('a burst of writes computes once', () {
    fakeAsync((time) {
      // Never queried: only its table notifications are used.
      final db = AppDatabase(NativeDatabase.memory());
      final repo = _Counting(db);
      final c = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        genrePickRepositoryProvider.overrideWithValue(repo),
        startupSettledProvider.overrideWith((ref) async {}),
      ]);
      c.read(genrePickStartProvider);
      time.flushMicrotasks();
      expect(repo.runs, 1);
      for (var i = 0; i < 20; i++) {
        db.notifyUpdates({TableUpdate.onTable(db.tracks)});
        time.elapse(const Duration(milliseconds: 20));
      }
      time.elapse(const Duration(seconds: 5));
      expect(repo.runs, 2);
      c.dispose();
      db.close();
      time.flushMicrotasks();
    });
  });
}
