import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:drift/drift.dart' show Migrator, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/db/db_fixture.dart';

// v33 (phase 273): three new empty tables and their triggers; nothing existing changes.

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<List<String>> triggers(AppDatabase db) async => [
    for (final r in await db.customSelect("SELECT sql FROM sqlite_master WHERE type = 'trigger' ORDER BY name").get())
      r.read<String>('sql'),
  ];

  for (final v in kFixtureVersions) {
    test('from v$v: the triggers of a fresh database, genres computed, tags untouched', () async {
      final fresh = AppDatabase(NativeDatabase.memory());
      final db = openFixture(v);
      addTearDown(fresh.close);
      addTearDown(db.close);
      expect(await triggers(db), await triggers(fresh));
      expect(await triggers(db), hasLength(5));
      final before = await dumpRows(db);
      final music = before['tracks']!.where((t) => t['kind'] != 1).length;
      expect(await GenrePickRepository(db).refresh(), music);
      final after = await dumpRows(db);
      expect(after['tracks'], before['tracks']);
      expect(after['track_genres'], before['track_genres']);
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
      // The step run again keeps what was computed.
      await db.migration.onUpgrade(Migrator(db), 32, kSchemaVersion);
      expect(await dumpRows(db), after);
    });
  }

  test('the migrated schema is the one of the snapshot', () async {
    final db = openFixture(31);
    addTearDown(db.close);
    final file = File('test/fixtures/db/schema_v33.sql');
    final dump = await dumpSqliteMaster(db);
    expect(dump, file.readAsStringSync());
  });
}
