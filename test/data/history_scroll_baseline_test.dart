// Flipped by F-1766 (fase 268)
// Today every block of the History screen is a new `LIMIT n` query that reads again from the newest listen.
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir.dart';

class _Reads extends QueryInterceptor {
  int queries = 0, rows = 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(QueryExecutor e, String sql, List<Object?> args) async {
    final r = await super.runSelect(e, sql, args);
    if (sql.contains('plays')) {
      queries++;
      rows += r.length;
    }
    return r;
  }
}

void main() {
  test('10 blocks of 200 over 50,000 listens: 10 queries, 11,000 rows read', () async {
    final reads = _Reads();
    final db = track(AppDatabase(NativeDatabase.memory().interceptWith(reads)));
    await db.batch((b) {
      b.insertAll(db.tracks, [
        for (var i = 0; i < 2000; i++)
          TracksCompanion.insert(
              id: Value(i + 1), path: '/m/$i.mp3', title: 'Song $i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1),
      ]);
      b.insertAll(db.plays, [
        for (var i = 0; i < 50000; i++) PlaysCompanion.insert(trackId: 1 + i % 2000, playedAt: 1000 * (i + 1)),
      ]);
    });
    reads
      ..queries = 0
      ..rows = 0;
    final history = PlayHistoryRepository(db);
    // As the screen scrolls: historyProvider(200), then 400, ... 2000.
    for (var block = 1; block <= 10; block++) {
      final shown = await history.watchHistory(limit: 200 * block).first;
      expect(shown, hasLength(200 * block));
      expect(shown.first.play.playedAt, 50000000);
    }
    expect((reads.queries, reads.rows), (10, 11000));
  });
}
