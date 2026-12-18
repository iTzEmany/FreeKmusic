import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:drift/drift.dart' show Migrator, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/db/db_fixture.dart';

// v30 (D-1047): tracks.exclude_from_stats, 0 everywhere after the step; the rest of every row is intact.
// Starts from schema_v29.sql (the sqlite_master of a fresh v29 database) plus a few rows.

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  AppDatabase openV29() {
    final blocks = File('test/fixtures/db/schema_v29.sql').readAsStringSync().split('\n\n').where((b) => b.trim().isNotEmpty);
    return AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          for (final b in blocks) {
            raw.execute(b.substring(b.indexOf('\n') + 1));
          }
          for (var id = 1; id <= 3; id++) {
            raw.execute(
              'INSERT INTO tracks (id, path, title, album_key, format, size_bytes, mtime_ms, added_at, play_count) '
              "VALUES (?, '/m/$id.mp3', 't$id', 'k', 'mp3', 1, 1, 1, ?)",
              [id, id * 10],
            );
          }
          raw.execute('INSERT INTO plays (track_id, played_at, ms_played) VALUES (2, 5, 1000)');
          raw.userVersion = 29;
        },
      ),
    );
  }

  Future<List<Map<String, Object?>>> tracks(AppDatabase db) async => [
    for (final r in await db.customSelect('SELECT * FROM tracks ORDER BY id').get()) {...r.data},
  ];

  test('from v29 every track gets 0, the rest is intact, the column matches a fresh database', () async {
    final db = openV29();
    final after = await tracks(db);
    expect(await userVersion(db), kSchemaVersion);
    expect(after.map((r) => r['exclude_from_stats']), [0, 0, 0]);
    expect(after.map((r) => r['exclude_from_stats_at']), [null, null, null]);
    expect(after.map((r) => r['play_count']), [10, 20, 30]);
    expect(after.map((r) => r['title']), ['t1', 't2', 't3']);
    expect(await db.customSelect('SELECT COUNT(*) c FROM plays').getSingle().then((r) => r.read<int>('c')), 1);
    expect(await dumpSqliteMaster(db), File('test/fixtures/db/schema_v31.sql').readAsStringSync());
    await db.close();
  });

  test('the step run a second time has no effect, also with a flag set', () async {
    final db = openV29();
    await db.customStatement('UPDATE tracks SET exclude_from_stats = 1 WHERE id = 2');
    final rows = await dumpRows(db);
    final schema = await dumpSqliteMaster(db);
    await db.migration.onUpgrade(Migrator(db), 29, kSchemaVersion);
    expect(await dumpRows(db), rows);
    expect(await dumpSqliteMaster(db), schema);
    expect((await tracks(db)).map((r) => r['exclude_from_stats']), [0, 1, 0]);
    await db.close();
  });
}
