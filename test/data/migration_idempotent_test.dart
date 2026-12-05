import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Migrator, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' show Database, sqlite3;

import '../fixtures/db/db_fixture.dart';

// F-309: every step from v19 on is repeatable (a 1.9.0 puts user_version back to 28 and the step 29 runs again),
// and the whole onUpgrade is one transaction. A database of a newer app: test/data/migration_guard_test.dart.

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

  group('onUpgrade is one transaction (F-309)', () {
    // A table with the name of a v29 index makes the last step fail after every earlier step has run.
    const blocker = 'CREATE TABLE playlist_import_items_track (x INTEGER)';

    test('a failure in the last step from v24 leaves the v24 schema, rows and user_version', () async {
      late Database raw;
      final f = loadFixture(24);
      final db = AppDatabase(fixtureExecutor(24, extra: (r) => (raw = r)..execute(blocker)));
      await expectLater(db.customSelect('SELECT 1').get(), throwsA(anything));
      expect(raw.userVersion, 24);
      final schema = [
        for (final r in raw.select("SELECT sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%' ORDER BY rowid"))
          r['sql'],
      ];
      expect(schema, [for (final s in (f['schema'] as List).cast<Map<String, dynamic>>()) s['sql'], blocker],
          reason: 'steps 25..29 (video_id, offline_files, device tables, hidden_by_folder) rolled back');
      for (final table in (f['rows'] as Map<String, dynamic>).keys) {
        expect(raw.select('SELECT * FROM $table ORDER BY rowid').map((r) => {...r}).toList(), fixtureRows(f, table),
            reason: table);
      }
      await db.close();
    });

    test('a failed migration from v14 leaves the file byte for byte; once fixed it migrates', () async {
      // Flipped CHAR-DEFECT F-309: the steps below 18 are still not repeatable, but user_version is now written
      // in the same transaction as the steps, so a kill can no longer leave them done with the old version.
      final dir = Directory.systemTemp.createTempSync('idem14_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = extractV14Database(dir);
      sqlite3.open(file.path)
        ..execute(blocker)
        ..close();
      final before = sha256.convert(file.readAsBytesSync());
      final failing = AppDatabase(NativeDatabase(file));
      await expectLater(failing.customSelect('SELECT 1').get(), throwsA(anything));
      await failing.close();
      expect(sha256.convert(file.readAsBytesSync()), before);
      sqlite3.open(file.path)
        ..execute('DROP TABLE playlist_import_items_track')
        ..close();
      final db = AppDatabase(NativeDatabase(file));
      expect(await userVersion(db), kSchemaVersion);
      expect(await db.select(db.tracks).get(), isNotEmpty);
      await db.close();
    });
  });
}
