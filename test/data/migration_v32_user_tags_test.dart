import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Migrator, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' show Database, sqlite3;

import '../fixtures/db/db_fixture.dart';
import '../support/temp_dir.dart';

// v32 (F-1871): the two label tables are dropped, nothing else changes. From every older version.

const _labels = {'user_tags', 'track_tags'};

/// The label tables of [raw] and their rows.
Map<String, List<Map<String, Object?>>> _labelRows(Database raw) => {
  for (final t in _tables(raw).where(_labels.contains)) t: _rows(raw, t),
};

List<String> _tables(Database raw) => [
  for (final r in raw.select("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'")) r['name'] as String,
];

List<Map<String, Object?>> _rows(Database raw, String table) =>
    [for (final r in raw.select('SELECT * FROM $table ORDER BY rowid')) {...r}];

/// A label on the first two tracks, where the tables exist and are empty.
void _label(Database raw) {
  if (!_tables(raw).contains('user_tags') || _rows(raw, 'user_tags').isNotEmpty) return;
  raw.execute("INSERT INTO user_tags (id, name) VALUES (1, 'gym')");
  raw.execute('INSERT INTO track_tags (track_id, tag_id) SELECT id, 1 FROM tracks ORDER BY id LIMIT 2');
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// Migrates [file] (already at its old version) and compares every table it had with what it held before.
  Future<void> check(File file, {void Function(Map<String, List<Map<String, Object?>>> before)? expected}) async {
    final raw = sqlite3.open(file.path);
    _label(raw);
    final before = {for (final t in _tables(raw)) if (!_labels.contains(t)) t: _rows(raw, t)};
    final from = raw.userVersion;
    raw.close();
    expect(before['tracks'], isNotEmpty);
    expected?.call(before);

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect(await userVersion(db), kSchemaVersion, reason: 'from v$from');
    Future<void> unchanged() async {
      final now = await dumpRows(db);
      expect(now.keys, isNot(anyOf(contains('user_tags'), contains('track_tags'))));
      for (final MapEntry(key: table, value: rows) in before.entries) {
        final cols = rows.isEmpty ? <String>[] : rows.first.keys.toList();
        expect([for (final r in now[table]!) {for (final c in cols) c: r[c]}], cols.isEmpty ? isEmpty : rows, reason: table);
      }
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    }

    await unchanged();
    // The new step run again (the older ones are not all repeatable: migration_idempotent_test).
    await db.migration.onUpgrade(Migrator(db), 31, 32);
    await unchanged();
  }

  File fixtureFile(int v, {void Function(Database raw)? extra}) {
    final file = File('${tempDir('v32_').path}/codecore.sqlite');
    final f = loadFixture(v);
    final raw = sqlite3.open(file.path);
    for (final s in (f['schema'] as List).cast<Map<String, dynamic>>()) {
      raw.execute(s['sql'] as String);
    }
    (f['rows'] as Map<String, dynamic>).forEach((table, rows) {
      for (final r in (rows as List).cast<Map<String, dynamic>>()) {
        raw.execute('INSERT INTO $table (${r.keys.join(',')}) VALUES (${List.filled(r.length, '?').join(',')})', r.values.toList());
      }
    });
    raw.userVersion = v;
    _label(raw);
    extra?.call(raw);
    raw.close();
    return file;
  }

  for (final v in kFixtureVersions) {
    test('from v$v: the labels go, every other row is equal', () => check(fixtureFile(v)));
  }

  test('from v14 (backup zip): the labels go, every other row is equal', () async {
    await check(extractV14Database(tempDir('v32_14_')), expected: (before) {
      // Orphan rows (the fixture registers no folder) are hidden by v29, D-882.
      for (final r in before['tracks']!) {
        r['missing'] = 1;
      }
    });
  });

  test('from v6 (before the label tables existed): no error, the rows are equal', () async {
    final file = File('${tempDir('v32_6_').path}/codecore.sqlite');
    sqlite3.open(file.path)
      ..execute('CREATE TABLE playlists (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, created_at INTEGER NOT NULL, cover_key TEXT)')
      ..execute('CREATE TABLE tracks (id INTEGER PRIMARY KEY AUTOINCREMENT, path TEXT NOT NULL, title TEXT NOT NULL, album_key TEXT NOT NULL, '
          'format TEXT NOT NULL, size_bytes INTEGER NOT NULL, mtime_ms INTEGER NOT NULL, added_at INTEGER NOT NULL, '
          'play_count INTEGER NOT NULL DEFAULT 0, replay_gain_db REAL, resume_position_ms INTEGER)')
      ..execute("INSERT INTO tracks (path, title, album_key, format, size_bytes, mtime_ms, added_at, play_count) VALUES ('/a.mp3', 'Old', 'k', 'mp3', 1, 1, 1, 7)")
      ..userVersion = 6
      ..close();
    await check(file);
  });

  // The blocker references user_tags with no action: with foreign keys on, the second DROP fails after the first ran.
  test('a failure inside the step leaves version 31, the labels and the file as they were', () async {
    final file = fixtureFile(31, extra: (raw) {
      raw.execute('CREATE TABLE blocker (tag_id INTEGER REFERENCES user_tags (id))');
      raw.execute('INSERT INTO blocker SELECT id FROM user_tags LIMIT 1');
    });
    final hash = sha256.convert(file.readAsBytesSync());
    var raw = sqlite3.open(file.path);
    final labels = _labelRows(raw);
    raw.close();
    expect(labels['user_tags'], isNotEmpty);
    expect(labels['track_tags'], isNotEmpty);

    final failing = AppDatabase(NativeDatabase(file, setup: (r) => r.execute('PRAGMA foreign_keys = ON')));
    await expectLater(failing.customSelect('SELECT 1').get(), throwsA(anything));
    await failing.close();

    expect(sha256.convert(file.readAsBytesSync()), hash);
    raw = sqlite3.open(file.path);
    expect(raw.userVersion, 31);
    expect(_labelRows(raw), labels);
    raw.execute('DROP TABLE blocker');
    raw.close();
    await check(file);
  });
}
