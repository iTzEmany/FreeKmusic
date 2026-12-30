import 'dart:convert';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart' show Database;

/// Schema versions that have a `schema_v<N>.json` fixture (v14 is the zip in `fixtures/backup`).
const kFixtureVersions = [19, 20, 24, 25, 28, 31, 33];

/// `schema_v<N>.json`: `{version, schema: [{type,name,tbl_name,sql}], rows: {table: [row]}}`,
/// produced by that version's own code on synthetic data.
Map<String, dynamic> loadFixture(int v) =>
    jsonDecode(File('test/fixtures/db/schema_v$v.json').readAsStringSync())
        as Map<String, dynamic>;

/// Rows of a table as stored in the fixture.
List<Map<String, dynamic>> fixtureRows(Map<String, dynamic> f, String table) =>
    ((f['rows'] as Map<String, dynamic>)[table] as List)
        .cast<Map<String, dynamic>>();

/// An in-memory database that looks exactly like the fixture's version (schema, rows, user_version),
/// built before drift reads the version, so opening it with [AppDatabase] runs the real migration.
NativeDatabase fixtureExecutor(
  int v, {
  int? userVersion,
  void Function(Database raw)? extra,
}) {
  final f = loadFixture(v);
  return NativeDatabase.memory(
    setup: (raw) {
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
      extra?.call(raw);
      raw.userVersion = userVersion ?? f['version'] as int;
    },
  );
}

AppDatabase openFixture(int v) => AppDatabase(fixtureExecutor(v));

/// Per-table structure used to compare two databases; the column order is ignored.
Future<Map<String, Map<String, Object>>> describeSchema(AppDatabase db) async {
  final out = <String, Map<String, Object>>{};
  final tables = await db
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
      )
      .get();
  for (final t in tables) {
    final n = t.read<String>('name');
    final cols = {
      for (final c in await db.customSelect("PRAGMA table_info('$n')").get())
        c.read<String>(
          'name',
        ): '${c.read<String>('type')}|notnull=${c.read<int>('notnull')}|default=${c.data['dflt_value']}|pk=${c.read<int>('pk')}',
    };
    final fks = [
      for (final r
          in await db.customSelect("PRAGMA foreign_key_list('$n')").get())
        '${r.read<String>('from')}->${r.read<String>('table')}.${r.data['to']} '
            'del=${r.read<String>('on_delete')} upd=${r.read<String>('on_update')}',
    ]..sort();
    final idx = <String>[];
    for (final i in await db.customSelect("PRAGMA index_list('$n')").get()) {
      final name = i.read<String>('name');
      final icols = [
        for (final c
            in await db.customSelect("PRAGMA index_info('$name')").get())
          c.read<String>('name'),
      ];
      // Auto indexes (UNIQUE/PRIMARY KEY) have generated names: compare by origin and columns.
      final label = i.read<String>('origin') == 'c'
          ? name
          : 'auto(${i.read<String>('origin')})';
      idx.add('$label unique=${i.read<int>('unique')} [${icols.join(',')}]');
    }
    idx.sort();
    out[n] = {'columns': cols, 'fks': fks, 'indexes': idx};
  }
  return out;
}

/// `type name (tbl)\nSQL;\n\n` per `sqlite_master` entry in creation order: the format of `schema_v28.sql`.
Future<String> dumpSqliteMaster(AppDatabase db) async {
  final rows = await db
      .customSelect(
        "SELECT type, name, tbl_name, sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%' ORDER BY rowid",
      )
      .get();
  return [
    for (final r in rows)
      '-- ${r.read<String>('type')} ${r.read<String>('name')} (${r.read<String>('tbl_name')})\n'
          '${r.read<String>('sql')};\n\n',
  ].join();
}

/// All rows of every table, keyed by table name (rowid order), to compare a database with itself later.
Future<Map<String, List<Map<String, Object?>>>> dumpRows(AppDatabase db) async {
  final out = <String, List<Map<String, Object?>>>{};
  final tables = await db
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name",
      )
      .get();
  for (final t in tables) {
    final n = t.read<String>('name');
    out[n] = [
      for (final r
          in await db.customSelect('SELECT * FROM $n ORDER BY rowid').get())
        {...r.data},
    ];
  }
  return out;
}

Future<int> userVersion(AppDatabase db) async =>
    (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
      'user_version',
    );

/// The `codecore.sqlite` of the v14 backup zip, extracted to a fresh temp file (caller deletes the directory).
File extractV14Database(Directory dir) {
  final zip = ZipDecoder().decodeBytes(
    File('test/fixtures/backup/v14_backup.zip').readAsBytesSync(),
  );
  final f = File('${dir.path}/codecore.sqlite')
    ..writeAsBytesSync(zip.findFile('codecore.sqlite')!.content);
  return f;
}
