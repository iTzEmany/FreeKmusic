import 'package:codecore/data/db/app_database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

// F-305: deleting a track sets playlist_import_items.track_id to NULL (ON DELETE SET NULL). Without the v29 index
// every deleted track scans the whole table. The timings are printed (not asserted: machines differ); the query
// plan is.

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// [tracks] tracks and 5000 import rows spread over them; returns the time to delete [deleted] tracks.
  Future<int> deleteMs({required bool index, required int tracks, required int deleted}) async {
    final db = AppDatabase(NativeDatabase.memory());
    if (!index) await db.customStatement('DROP INDEX playlist_import_items_track');
    await db.customStatement("INSERT INTO playlists (id, name, created_at, uuid, updated_at) VALUES (1, 'p', 1, 'u', 1)");
    await db.customStatement("INSERT INTO playlist_imports (id, playlist_id, source_name, created_at) VALUES (1, 1, 's', 1)");
    await db.batch((b) {
      for (var i = 1; i <= tracks; i++) {
        b.customStatement(
          'INSERT INTO tracks (id, path, title, album_key, format, size_bytes, mtime_ms, added_at) '
          "VALUES (?, ?, 't', 'k', 'mp3', 1, 1, 1)",
          [i, '/m/$i.mp3'],
        );
      }
      for (var i = 0; i < 5000; i++) {
        b.customStatement(
          "INSERT INTO playlist_import_items (import_id, row_index, title, artists, track_id) VALUES (1, ?, 't', 'a', ?)",
          [i, i % tracks + 1],
        );
      }
    });
    final sw = Stopwatch()..start();
    await db.transaction(() async {
      for (var i = 1; i <= deleted; i++) {
        await db.customStatement('DELETE FROM tracks WHERE id = ?', [i]);
      }
    });
    sw.stop();
    final linked = await db.customSelect('SELECT COUNT(*) c FROM playlist_import_items WHERE track_id IS NOT NULL').getSingle();
    expect(linked.read<int>('c'), 5000 - 5000 * deleted ~/ tracks, reason: 'the FK action ran');
    await db.close();
    return sw.elapsedMilliseconds;
  }

  test('the FK lookups use the v29 indexes', () async {
    final db = AppDatabase(NativeDatabase.memory());
    for (final (table, index) in [
      ('playlist_import_items', 'playlist_import_items_track'),
      ('podcast_episodes', 'podcast_episodes_track'),
    ]) {
      final plan = await db.customSelect('EXPLAIN QUERY PLAN SELECT 1 FROM $table WHERE track_id = 1').get();
      expect(plan.map((r) => r.read<String>('detail')).join(' '), contains(index), reason: table);
    }
    await db.close();
  });

  test('deleting tracks with 5000 import rows, before and after the index (printed)', () async {
    for (final (tracks, deleted) in [(1, 1), (1000, 1000)]) {
      final without = await deleteMs(index: false, tracks: tracks, deleted: deleted);
      final withIndex = await deleteMs(index: true, tracks: tracks, deleted: deleted);
      // ignore: avoid_print
      print('delete $deleted of $tracks tracks, 5000 import rows: $without ms without index, $withIndex ms with');
    }
  });
}
