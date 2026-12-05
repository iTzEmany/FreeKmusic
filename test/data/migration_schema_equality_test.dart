import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/db/db_fixture.dart';

// F-309: a migrated database must equal a fresh one table by table (columns with type, nullability,
// default, primary key; foreign keys; indexes by name and columns). The column order is ignored.
// No explicit derogation for tracks / podcast_episodes is needed: an upgrade appends columns (ALTER TABLE ADD COLUMN) so a migrated
// table lists them in another order than a fresh one, and this comparison ignores the order (no test asserts the order difference itself).

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Map<String, Map<String, Object>> fresh;

  setUpAll(() async {
    final db = AppDatabase(NativeDatabase.memory());
    fresh = await describeSchema(db);
    await db.close();
  });

  Future<void> expectEqualToFresh(AppDatabase db) async {
    final migrated = await describeSchema(db);
    expect(migrated.keys.toSet(), fresh.keys.toSet(), reason: 'same tables');
    for (final t in fresh.keys) {
      expect(migrated[t], fresh[t], reason: 'table $t');
    }
    await db.close();
  }

  for (final v in kFixtureVersions) {
    test(
      'v$v migrated equals a fresh database',
      () => expectEqualToFresh(openFixture(v)),
    );
  }

  test('v14 (backup zip) migrated equals a fresh database', () async {
    final dir = Directory.systemTemp.createTempSync('eq14_');
    addTearDown(() => dir.deleteSync(recursive: true));
    await expectEqualToFresh(
      AppDatabase(NativeDatabase(extractV14Database(dir))),
    );
  });
}
