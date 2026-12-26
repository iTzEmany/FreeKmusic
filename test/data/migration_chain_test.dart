
import 'package:codecore/data/db/app_database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

import '../fixtures/db/db_fixture.dart';
import '../support/temp_dir.dart';

// Every starting version migrates to the current one keeping every row, value by value. The fixtures
// (test/fixtures/db/schema_v*.json) were produced by the code of the commit that introduced each
// schema version, on synthetic data (shadow rows, discs, streams, tombstones, offline files...).

// Dropped by the v32 step (F-1871): migration_v32_user_tags_test.dart.
const _labels = {'user_tags', 'track_tags'};

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Set<String> freshTables;
  setUpAll(() async {
    final db = AppDatabase(NativeDatabase.memory());
    freshTables = (await describeSchema(db)).keys.toSet();
    await db.close();
  });

  for (final v in kFixtureVersions) {
    group('from v$v', () {
      late AppDatabase db;
      late Map<String, dynamic> f;
      setUp(() {
        f = loadFixture(v);
        db = openFixture(v);
      });
      tearDown(() => db.close());

      test('reaches the current version with every table', () async {
        expect(f['version'], v);
        expect(await userVersion(db), kSchemaVersion);
        final tables = (await describeSchema(db)).keys.toSet();
        expect(tables, freshTables);
      });

      test('keeps every row, value by value', () async {
        final rows = f['rows'] as Map<String, dynamic>;
        expect(rows['tracks'], isNotEmpty, reason: 'the fixture is not empty');
        for (final table in rows.keys.where((t) => !_labels.contains(t))) {
          final before = fixtureRows(f, table);
          if (before.isEmpty) continue;
          final cols = before.first.keys.join(', ');
          final after = await db
              .customSelect('SELECT $cols FROM $table ORDER BY rowid')
              .get();
          expect(
            after.map((r) => r.data).toList(),
            before,
            reason: 'table $table',
          );
        }
      });

      test('new columns hold their default and new tables are empty', () async {
        final rows = f['rows'] as Map<String, dynamic>;
        for (final table in freshTables) {
          if (!rows.containsKey(table)) {
            expect(
              (await db
                      .customSelect('SELECT COUNT(*) c FROM $table')
                      .getSingle())
                  .read<int>('c'),
              0,
              reason: table,
            );
            continue;
          }
          final before = fixtureRows(f, table);
          if (before.isEmpty) continue;
          for (final c
              in await db.customSelect("PRAGMA table_info('$table')").get()) {
            final name = c.read<String>('name');
            if (before.first.containsKey(name)) continue;
            final dflt = c.data['dflt_value'] ?? 'NULL';
            final off = await db
                .customSelect(
                  'SELECT COUNT(*) c FROM $table WHERE $name IS NOT $dflt',
                )
                .getSingle();
            expect(off.read<int>('c'), 0, reason: '$table.$name default $dflt');
          }
        }
      });
    });
  }

  test('from v14 (backup zip): reaches the current version keeping every row, value by value', () async {
    final dir = tempDir('chain14_');
    final file = extractV14Database(dir);
    final raw = sqlite3.open(file.path);
    final tables = [
      for (final r in raw.select("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"))
        r['name'] as String,
    ];
    final before = {
      for (final t in tables) t: [for (final r in raw.select('SELECT * FROM $t ORDER BY rowid')) {...r}],
    };
    expect(raw.userVersion, 14);
    raw.close();
    expect(before['tracks'], isNotEmpty);
    final db = AppDatabase(NativeDatabase(file));
    expect(await userVersion(db), kSchemaVersion);
    // The v14 fixture registers no folder, so its music rows are orphans: v29 hides them (missing too, D-882).
    expect(before['folders'], isEmpty);
    for (final r in before['tracks']!) {
      expect([r['folder_id'], r['kind'], r['missing']], [null, 0, 0]);
      r['missing'] = 1;
    }
    for (final t in tables) {
      if (before[t]!.isEmpty || _labels.contains(t)) continue;
      final after = await db.customSelect('SELECT ${before[t]!.first.keys.join(', ')} FROM $t ORDER BY rowid').get();
      expect(after.map((r) => r.data).toList(), before[t], reason: 'table $t');
    }
    final hidden = await db.customSelect('SELECT COUNT(*) c FROM tracks WHERE hidden_by_folder = 1').getSingle();
    expect(hidden.read<int>('c'), before['tracks']!.length);
    await db.close();
  });

  test('v19: shadow rows stay hidden (saved = 0) and the playlist keeps its shadow track', () async {
    final db = openFixture(19);
    final t = await db
        .customSelect(
          "SELECT kind, saved FROM tracks WHERE path = 'stream:SHADOW00001'",
        )
        .getSingle();
    expect(t.read<int>('kind'), 2);
    expect(t.read<int>('saved'), 0);
    final pt = await db
        .customSelect(
          'SELECT COUNT(*) c FROM playlist_tracks WHERE track_id = 5',
        )
        .getSingle();
    expect(pt.read<int>('c'), 1);
    await db.close();
  });

  test('v19: podcasts keep their source and followed flag, episodes get a null link', () async {
    final db = openFixture(19);
    final p = await db
        .customSelect('SELECT source, followed FROM podcasts ORDER BY id')
        .get();
    expect(
      p.map((r) => [r.read<int>('source'), r.read<int>('followed')]).toList(),
      [
        [0, 1],
        [1, 0],
      ],
    );
    final e = await db.customSelect('SELECT link FROM podcast_episodes').get();
    expect(e.map((r) => r.data['link']).toList(), [null, null]);
    await db.close();
  });
}
