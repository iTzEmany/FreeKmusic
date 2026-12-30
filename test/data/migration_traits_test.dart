import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:drift/drift.dart' show Migrator, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/db/db_fixture.dart';
import '../support/temp_dir.dart';

// v34 (phase 281): one new empty table and its trigger; nothing existing changes.

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('from v33 with data: every table keeps its rows, the new one is empty', () async {
    final f = loadFixture(33);
    final db = openFixture(33);
    addTearDown(db.close);
    expect(await userVersion(db), kSchemaVersion);
    final after = await dumpRows(db);
    final rows = f['rows'] as Map<String, dynamic>;
    expect(after.keys.toSet(), {...rows.keys, 'track_traits', for (final k in after.keys) if (after[k]!.isEmpty) k});
    for (final table in rows.keys) {
      expect(after[table], unorderedEquals(fixtureRows(f, table)), reason: table);
    }
    expect(after['track_traits'], isEmpty);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    expect(await dumpSqliteMaster(db), contains('-- trigger traits_stale_text (tracks)'));
  });

  test('opening twice and running the step again change nothing', () async {
    final dir = tempDir('traits34_');
    final file = File('${dir.path}/db.sqlite');
    final first = AppDatabase(
      NativeDatabase(
        file,
        setup: (raw) {
          if (raw.userVersion != 0) return;
          final f = loadFixture(33);
          for (final s in (f['schema'] as List).cast<Map<String, dynamic>>()) {
            raw.execute(s['sql'] as String);
          }
          (f['rows'] as Map<String, dynamic>).forEach((table, rows) {
            for (final r in (rows as List).cast<Map<String, dynamic>>()) {
              raw.execute(
                'INSERT INTO $table (${r.keys.join(',')}) VALUES (${List.filled(r.length, '?').join(',')})',
                r.values.toList(),
              );
            }
          });
          raw.userVersion = 33;
        },
      ),
    );
    final rows = await dumpRows(first);
    final schema = await dumpSqliteMaster(first);
    await first.close();
    final second = AppDatabase(NativeDatabase(file));
    addTearDown(second.close);
    expect(await dumpRows(second), rows);
    await second.migration.onUpgrade(Migrator(second), 33, kSchemaVersion);
    expect(await dumpRows(second), rows);
    expect(await dumpSqliteMaster(second), schema);
  });
}
