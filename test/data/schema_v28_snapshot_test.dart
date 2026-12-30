import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/db/db_fixture.dart';

// `schema_v28.sql` is the sqlite_master of a fresh database at v28 (1.9.0), `schema_v29.sql` the same at v29
// (phase 188). The v28 file stays: it pins the v28 fixture and the exact v28 -> v29 difference.

/// `-- type name (tbl)` header -> SQL, one entry per sqlite_master row.
Map<String, String> _entries(String dump) => {
  for (final block in dump.split('\n\n').where((b) => b.trim().isNotEmpty))
    block.substring(0, block.indexOf('\n')): block.substring(block.indexOf('\n') + 1),
};

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('a fresh database has exactly the v34 sqlite_master', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final dump = await dumpSqliteMaster(db);
    expect(await userVersion(db), 34);
    await db.close();
    // By entry: a migrated database (the file) lists the new tables after the old indexes, a fresh one before.
    expect(_entries(dump), _entries(File('test/fixtures/db/schema_v34.sql').readAsStringSync()));
  });

  test('v33 -> v34: only track_traits and its trigger are added', () {
    final v33 = _entries(File('test/fixtures/db/schema_v33.sql').readAsStringSync());
    final v34 = _entries(File('test/fixtures/db/schema_v34.sql').readAsStringSync());
    expect(v33.keys.toSet().difference(v34.keys.toSet()), isEmpty);
    expect({for (final k in v33.keys) if (v33[k] != v34[k]) k}, isEmpty);
    expect(v34.keys.toSet().difference(v33.keys.toSet()), {
      '-- table track_traits (track_traits)',
      '-- trigger traits_stale_text (tracks)',
    });
  });

  test('v32 -> v33: only three tables, their indexes and five triggers are added', () {
    final v32 = _entries(File('test/fixtures/db/schema_v32.sql').readAsStringSync());
    final v33 = _entries(File('test/fixtures/db/schema_v33.sql').readAsStringSync());
    expect(v32.keys.toSet().difference(v33.keys.toSet()), isEmpty);
    expect({for (final k in v32.keys) if (v32[k] != v33[k]) k}, isEmpty);
    expect(v33.keys.toSet().difference(v32.keys.toSet()), {
      '-- table genre_picks (genre_picks)',
      '-- table genre_labels (genre_labels)',
      '-- table genre_rules (genre_rules)',
      '-- index genre_picks_shown (genre_picks)',
      '-- index genre_picks_artist (genre_picks)',
      '-- index genre_picks_version (genre_picks)',
      '-- trigger genre_stale_track (tracks)',
      '-- trigger genre_follow_album (tracks)',
      '-- trigger genre_stale_added (track_genres)',
      '-- trigger genre_stale_removed (track_genres)',
      '-- trigger genre_labels_gone (tracks)',
    });
  });

  test('v31 -> v32: only the two label tables go (F-1871)', () {
    final v31 = _entries(File('test/fixtures/db/schema_v31.sql').readAsStringSync());
    final v32 = _entries(File('test/fixtures/db/schema_v32.sql').readAsStringSync());
    expect(v31.keys.toSet().difference(v32.keys.toSet()), {'-- table user_tags (user_tags)', '-- table track_tags (track_tags)'});
    expect(v32.keys.toSet().difference(v31.keys.toSet()), isEmpty);
    expect({for (final k in v32.keys) if (v31[k] != v32[k]) k}, isEmpty);
  });

  test('v30 -> v31: only tracks changes, by trim_start_ms, trim_end_ms and trim_updated_at (D-1062)', () {
    final v30 = _entries(File('test/fixtures/db/schema_v30.sql').readAsStringSync());
    final v31 = _entries(File('test/fixtures/db/schema_v31.sql').readAsStringSync());
    expect(v31.keys.toSet(), v30.keys.toSet());
    expect({for (final k in v30.keys) if (v30[k] != v31[k]) k}, {'-- table tracks (tracks)'});
    expect(
      v31['-- table tracks (tracks)'],
      v30['-- table tracks (tracks)']!.replaceFirst(
        ');',
        ', "trim_start_ms" INTEGER NULL, "trim_end_ms" INTEGER NULL, "trim_updated_at" INTEGER NULL);',
      ),
    );
  });

  test('v29 -> v30: only tracks changes, by exclude_from_stats and exclude_from_stats_at (D-1047, D-1077)', () {
    final v29 = _entries(File('test/fixtures/db/schema_v29.sql').readAsStringSync());
    final v30 = _entries(File('test/fixtures/db/schema_v30.sql').readAsStringSync());
    expect(v30.keys.toSet(), v29.keys.toSet());
    expect({for (final k in v29.keys) if (v29[k] != v30[k]) k}, {'-- table tracks (tracks)'});
    expect(
      v30['-- table tracks (tracks)'],
      v29['-- table tracks (tracks)']!.replaceFirst(
        ');',
        ', "exclude_from_stats" INTEGER NOT NULL DEFAULT 0 CHECK ("exclude_from_stats" IN (0, 1)), "exclude_from_stats_at" INTEGER NULL);',
      ),
    );
  });

  test('v28 -> v29: only tracks and plays change (one column each), three indexes and two tables (F-306) are added', () {
    final v28 = _entries(File('test/fixtures/db/schema_v28.sql').readAsStringSync());
    final v29 = _entries(File('test/fixtures/db/schema_v29.sql').readAsStringSync());
    expect(v29.keys.toSet().difference(v28.keys.toSet()), {
      '-- index playlist_import_items_track (playlist_import_items)',
      '-- index podcast_episodes_track (podcast_episodes)',
      '-- table track_user_marks (track_user_marks)',
      '-- table not_duplicate_pairs (not_duplicate_pairs)',
      '-- index not_duplicate_pairs_b (not_duplicate_pairs)',
    });
    expect(v28.keys.toSet().difference(v29.keys.toSet()), isEmpty);
    final changed = {for (final k in v28.keys) if (v28[k] != v29[k]) k};
    expect(changed, {'-- table tracks (tracks)', '-- table plays (plays)'});
    expect(
      v29['-- table tracks (tracks)'],
      v28['-- table tracks (tracks)']!.replaceFirst(
        ');',
        ', "hidden_by_folder" INTEGER NOT NULL DEFAULT 0 CHECK ("hidden_by_folder" IN (0, 1)));',
      ),
    );
    expect(
      v29['-- table plays (plays)'],
      v28['-- table plays (plays)']!.replaceFirst(');', ', "context_uuid" TEXT NULL);'),
    );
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
