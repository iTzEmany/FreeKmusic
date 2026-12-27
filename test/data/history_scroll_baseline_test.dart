// Flipped by F-1766 (fase 268): each block is read once, from where the last one ended.
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/history_queries.dart';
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
  test('10 blocks of 200 over 50,000 listens: 10 queries, 2,000 rows read', () async {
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
    final history = HistoryQueries(db);
    HistoryCursor? cursor;
    // As the screen scrolls: one block at a time.
    for (var block = 1; block <= 10; block++) {
      final page = await history.page(before: cursor);
      expect(page, hasLength(200));
      expect(page.first.play.playedAt, 1000 * (50000 - 200 * (block - 1)));
      cursor = historyCursorOf(page.last);
    }
    expect((reads.queries, reads.rows), (10, 2000));
  });
}
