import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:drift/drift.dart' show Migrator, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/db/db_fixture.dart';

// F-309: `user_version` is written after onUpgrade, so a kill in between makes the step run again.
// And a 1.9.0 (schema 28) opening a database written by a newer app must still work (§2.4).

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<void> runOnUpgradeAgain(AppDatabase db, int from) =>
      db.migration.onUpgrade(Migrator(db), from, kSchemaVersion);

  for (final v in kFixtureVersions) {
    test('onUpgrade from v$v run a second time changes nothing', () async {
      final db = openFixture(v);
      expect(await userVersion(db), kSchemaVersion);
      final schema = await dumpSqliteMaster(db);
      final rows = await dumpRows(db);
      await runOnUpgradeAgain(db, v);
      expect(await dumpSqliteMaster(db), schema);
      expect(await dumpRows(db), rows);
      await db.close();
    });
  }

  test('onUpgrade from v14 cannot run twice: the steps below 18 are not repeatable', () async {
    // CHAR-DEFECT F-309: flips on purpose in phase 188 (onUpgrade in one transaction: a kill never leaves a half step).
    final dir = Directory.systemTemp.createTempSync('idem14_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final db = AppDatabase(NativeDatabase(extractV14Database(dir)));
    expect(await userVersion(db), kSchemaVersion);
    await expectLater(runOnUpgradeAgain(db, 14), throwsA(isA<SqliteException>()));
    await db.close();
  });

  group('the CURRENT code (kSchemaVersion, 28 in 1.9.0) opening a database of a newer app', () {
    // This runs the current code against a newer DB, not the 1.9.0 binary itself. A "kSchemaVersion + 1" database: the v28 fixture, one extra nullable column, one extra table, one extra index.
    AppDatabase openNewer() => AppDatabase(
      fixtureExecutor(
        28,
        userVersion: kSchemaVersion + 1,
        extra: (raw) {
          raw.execute('ALTER TABLE tracks ADD COLUMN hidden_at INTEGER NULL');
          raw.execute(
            'CREATE TABLE future_marks (track_id INTEGER NOT NULL, mark TEXT NOT NULL)',
          );
          raw.execute('CREATE INDEX tracks_future ON tracks (hidden_at)');
          raw.execute("INSERT INTO future_marks VALUES (1, 'x')");
        },
      ),
    );

    test(
      'opens without error, no step runs and user_version goes back to kSchemaVersion',
      () async {
        final db = openNewer();
        expect(await userVersion(db), kSchemaVersion);
        final rows = await dumpRows(db);
        expect(rows['tracks']!.length, 7);
        expect(rows['future_marks']!.single['mark'], 'x');
        await db.close();
      },
    );

    test('the newer columns, tables and indexes stay, and the app keeps reading and writing', () async {
      final db = openNewer();
      final tracks = await db.select(db.tracks).get();
      expect(tracks.length, 7);
      final cols = await db.customSelect('PRAGMA table_info(tracks)').get();
      expect(cols.map((c) => c.read<String>('name')), contains('hidden_at'));
      final idx = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
          .get();
      expect(idx.map((i) => i.read<String>('name')), contains('tracks_future'));
      // A nullable column does not stop the old app from inserting.
      await db.customStatement(
        "INSERT INTO tracks (path, title, album_key, format, size_bytes, mtime_ms, added_at) "
        "VALUES ('/music/new.mp3', 'New', 'k', 'mp3', 1, 1, 1)",
      );
      expect((await db.select(db.tracks).get()).length, 8);
      await db.close();
    });
  });
}
