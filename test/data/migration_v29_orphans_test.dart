import 'package:codecore/data/db/app_database.dart';
import 'package:drift/drift.dart' show Migrator, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/db/db_fixture.dart';

// v29 data step (F-304, D-882): a music row with no folder, or with the id of a folder removed by 1.9.0, goes to
// the longest registered folder holding its path; with none it is hidden (hidden_by_folder = 1, missing = 1).

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // The v28 fixture has folders 1 /music/a and 2 /music/b, and tracks 1..7 (none orphan).
  AppDatabase openWithOrphans() => AppDatabase(
    fixtureExecutor(
      28,
      extra: (raw) {
        raw.execute("INSERT INTO folders (id, path, added_at) VALUES (3, '/music/a/live', 1)");
        void track(int id, String path, int? folderId, {int kind = 0}) => raw.execute(
          'INSERT INTO tracks (id, path, folder_id, title, album_key, format, size_bytes, mtime_ms, added_at, kind) '
          "VALUES (?, ?, ?, 't$id', 'k', 'mp3', 1, 1, 1, ?)",
          [id, path, folderId, kind],
        );
        track(10, '/music/a/live/x.mp3', null); // longest folder wins: 3, not 1
        track(11, '/music/ab/y.mp3', 99); // removed folder; /music/a does not hold /music/ab
        track(12, '/music/a/z.mp3', 99); // removed folder id, path still under folder 1
        track(13, '/elsewhere/w.mp3', null); // no folder holds it
        track(14, '/elsewhere/ep.mp3', null, kind: 1); // an episode: not a library row, untouched
        track(15, '/music/a/live', null); // not inside folder 3 (its own path), inside folder 1
        raw.execute("INSERT INTO plays (track_id, played_at, ms_played) VALUES (11, 5, 1000)");
      },
    ),
  );

  Future<Map<int, List<Object?>>> state(AppDatabase db) async => {
    for (final r in await db.customSelect('SELECT id, folder_id, hidden_by_folder, missing FROM tracks ORDER BY id').get())
      r.read<int>('id'): [r.data['folder_id'], r.read<int>('hidden_by_folder'), r.read<int>('missing')],
  };

  const expected = {
    1: [1, 0, 0],
    2: [1, 0, 0],
    3: [2, 0, 1],
    4: [2, 0, 0],
    5: [null, 0, 0],
    6: [null, 0, 0],
    7: [null, 0, 0],
    10: [3, 0, 0],
    11: [null, 1, 1],
    12: [1, 0, 0],
    13: [null, 1, 1],
    14: [null, 0, 0],
    15: [1, 0, 0],
  };

  test('orphans go to the longest folder on whole segments, the others are hidden, nothing is deleted', () async {
    final db = openWithOrphans();
    expect(await state(db), expected);
    final plays = await db.customSelect('SELECT track_id FROM plays WHERE track_id = 11').get();
    expect(plays, hasLength(1), reason: 'the hidden track keeps its listens');
    await db.close();
  });

  test('the step run again changes nothing', () async {
    final db = openWithOrphans();
    await db.migration.onUpgrade(Migrator(db), 28, kSchemaVersion);
    expect(await state(db), expected);
    await db.close();
  });

  test('a hidden row comes back to a folder registered later (1.9.0 round trip)', () async {
    final db = openWithOrphans();
    await db.customStatement("INSERT INTO folders (path, added_at) VALUES ('/elsewhere', 2)");
    await db.adoptOrHideOrphanTracks();
    final s = await state(db);
    final elsewhere = (await db.customSelect("SELECT id FROM folders WHERE path = '/elsewhere'").getSingle()).read<int>('id');
    expect(s[13], [elsewhere, 0, 1], reason: 'missing stays until the next scan finds the file');
    expect(s[14], [null, 0, 0]);
    await db.close();
  });

  test('a row with a valid folder is never left hidden (hidden on v29, re-added by 1.9.0, back to v29)', () async {
    final db = AppDatabase(fixtureExecutor(28, extra: (raw) {
      raw.execute('ALTER TABLE tracks ADD COLUMN hidden_by_folder INTEGER NOT NULL DEFAULT 0');
      raw.execute('UPDATE tracks SET hidden_by_folder = 1 WHERE id IN (1, 5)'); // 1 has folder 1; 5 has none
    }));
    final s = await state(db);
    expect(s[1], [1, 0, 0]);
    expect(s[5], [null, 1, 0], reason: 'no folder: the flag stays (kind is not music, never adopted)');
    await db.close();
  });

  test('more orphans than one IN chunk (500) are all handled', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await db.customStatement("INSERT INTO folders (id, path, added_at) VALUES (1, '/m', 1)");
    await db.batch((b) {
      for (var i = 0; i < 1201; i++) {
        b.customStatement(
          'INSERT INTO tracks (path, folder_id, title, album_key, format, size_bytes, mtime_ms, added_at) '
          "VALUES (?, 7, 't', 'k', 'mp3', 1, 1, 1)",
          [i.isEven ? '/m/$i.mp3' : '/x/$i.mp3'],
        );
      }
    });
    await db.adoptOrHideOrphanTracks();
    final counts = await db
        .customSelect('SELECT folder_id, hidden_by_folder h, COUNT(*) c FROM tracks GROUP BY 1, 2 ORDER BY 1')
        .get();
    expect([for (final r in counts) [r.data['folder_id'], r.read<int>('h'), r.read<int>('c')]], [
      [null, 1, 600],
      [1, 0, 601],
    ]);
    await db.close();
  });
}
