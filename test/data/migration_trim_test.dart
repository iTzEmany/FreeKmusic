import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:drift/drift.dart' show Migrator, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/db/db_fixture.dart';

// v31 (D-1062): tracks.trim_start_ms / trim_end_ms / trim_updated_at, null everywhere after the step.
// Starts from schema_v30.sql (the sqlite_master of a fresh v30 database) plus a few rows.

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  AppDatabase openV30() {
    final blocks = File('test/fixtures/db/schema_v30.sql').readAsStringSync().split('\n\n').where((b) => b.trim().isNotEmpty);
    return AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          for (final b in blocks) {
            raw.execute(b.substring(b.indexOf('\n') + 1));
          }
          for (var id = 1; id <= 3; id++) {
            raw.execute(
              'INSERT INTO tracks (id, path, title, album_key, format, size_bytes, mtime_ms, added_at, play_count, duration_ms) '
              "VALUES (?, '/m/$id.mp3', 't$id', 'k', 'mp3', 1, 1, 1, ?, 240000)",
              [id, id * 10],
            );
          }
          raw.execute('INSERT INTO plays (track_id, played_at, ms_played) VALUES (2, 5, 1000)');
          raw.userVersion = 30;
        },
      ),
    );
  }

  Future<List<Map<String, Object?>>> tracks(AppDatabase db) async => [
    for (final r in await db.customSelect('SELECT * FROM tracks ORDER BY id').get()) {...r.data},
  ];

  test('from v30 every track has null points, the rest is intact, the schema matches a fresh database', () async {
    final db = openV30();
    final after = await tracks(db);
    expect(await userVersion(db), kSchemaVersion);
    for (final c in ['trim_start_ms', 'trim_end_ms', 'trim_updated_at']) {
      expect(after.map((r) => r[c]), [null, null, null], reason: c);
    }
    expect(after.map((r) => r['play_count']), [10, 20, 30]);
    expect(after.map((r) => r['duration_ms']), [240000, 240000, 240000]);
    expect(await db.customSelect('SELECT COUNT(*) c FROM plays').getSingle().then((r) => r.read<int>('c')), 1);
    expect(await dumpSqliteMaster(db), File('test/fixtures/db/schema_v31.sql').readAsStringSync());
    await db.close();
  });

  test('the step run a second time has no effect, also with a trim set', () async {
    final db = openV30();
    await db.customStatement('UPDATE tracks SET trim_start_ms = 1000, trim_end_ms = 9000 WHERE id = 2');
    final rows = await dumpRows(db);
    final schema = await dumpSqliteMaster(db);
    await db.migration.onUpgrade(Migrator(db), 30, kSchemaVersion);
    expect(await dumpRows(db), rows);
    expect(await dumpSqliteMaster(db), schema);
    expect((await tracks(db)).map((r) => r['trim_start_ms']), [null, 1000, null]);
    await db.close();
  });
}
