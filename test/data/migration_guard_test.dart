import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/ui/screens/database_error_app.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

import '../fixtures/db/db_fixture.dart';

// F-309, D-892: a database written by a newer app (user_version > kSchemaVersion) is refused, and the file is
// not touched: no step, no PRAGMA user_version, not a byte changed. Flips the 181 test that opened it anyway.

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// The v28 fixture with one more nullable column, as a file at user_version kSchemaVersion + 1.
  File newerFile() {
    final dir = Directory.systemTemp.createTempSync('guard_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/codecore.sqlite');
    final f = loadFixture(28);
    final raw = sqlite3.open(file.path);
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
    raw
      ..execute('ALTER TABLE tracks ADD COLUMN future_col INTEGER NULL')
      ..userVersion = kSchemaVersion + 1
      ..close();
    return file;
  }

  for (final (label, open) in [
    ('in this isolate', (File f) => NativeDatabase(f)),
    // AppDatabase.production uses a background isolate: the exception reaches the caller wrapped.
    ('in a background isolate, like the app', (File f) => NativeDatabase.createInBackground(f)),
  ]) {
    test('user_version ${kSchemaVersion + 1} is refused $label and the file hash does not change', () async {
      final file = newerFile();
      final before = sha256.convert(file.readAsBytesSync());
      final db = AppDatabase(open(file));
      await expectLater(db.customSelect('SELECT 1').get(), throwsA(anything));
      expect(db.newerSchema?.found, kSchemaVersion + 1);
      expect(db.newerSchema?.supported, kSchemaVersion);
      // drift keeps the error: a later query does not try again.
      await expectLater(db.select(db.tracks).get(), throwsA(anything));
      await db.close();
      expect(sha256.convert(file.readAsBytesSync()), before);
      final raw = sqlite3.open(file.path);
      expect(raw.userVersion, kSchemaVersion + 1);
      expect(raw.select('SELECT COUNT(*) c FROM tracks').single['c'], 7);
      raw.close();
      expect(File('${file.path}-journal').existsSync(), isFalse);
    }, timeout: const Timeout(Duration(seconds: 120))); // real isolates: the background variant spawns a worker plus the read pool, slow on a loaded machine
  }

  test('the same version and an older one still open', () async {
    final db = openFixture(28);
    expect(await userVersion(db), kSchemaVersion);
    expect(db.newerSchema, isNull);
    await db.close();
  });

  test('the start-up seam: a newer file gives the refusal screen, a broken one the generic screen, a good one none', () async {
    final newer = AppDatabase(NativeDatabase(newerFile()));
    expect(await databaseErrorScreen(newer), isA<DatabaseErrorApp>().having((a) => (a.newer, a.error), 'newer, error', (true, null)));
    await newer.close();

    final broken = File('${newerFile().parent.path}/broken.sqlite')..writeAsStringSync('not a database at all, ' * 200);
    final bad = AppDatabase(NativeDatabase(broken));
    expect(await databaseErrorScreen(bad), isA<DatabaseErrorApp>().having((a) => (a.newer, a.error != null), 'newer, error', (false, true)));
    await bad.close();

    final good = AppDatabase(NativeDatabase.memory());
    expect(await databaseErrorScreen(good), isNull);
    await good.close();
  });
}
