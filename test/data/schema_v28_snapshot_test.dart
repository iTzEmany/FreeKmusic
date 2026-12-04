import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/db/db_fixture.dart';

// `schema_v28.sql` is the sqlite_master of a fresh database at v28 (1.9.0). After phase 188 (schema v29: new
// tables, indexes, columns) this test fails on the expected entries only: that is the planned flip, the
// file is then replaced by schema_v29.sql.

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('a fresh database has exactly the v28 sqlite_master', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final dump = await dumpSqliteMaster(db);
    expect(await userVersion(db), 28);
    await db.close();
    expect(dump, File('test/fixtures/db/schema_v28.sql').readAsStringSync());
  });

  test('the v28 fixture JSON has the same schema as schema_v28.sql', () {
    final f = loadFixture(28);
    final fromJson = [
      for (final s in (f['schema'] as List).cast<Map<String, dynamic>>())
        '-- ${s['type']} ${s['name']} (${s['tbl_name']})\n${s['sql']};\n\n',
    ].join();
    expect(
      fromJson,
      File('test/fixtures/db/schema_v28.sql').readAsStringSync(),
    );
  });
}
