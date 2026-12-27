// Fase 261: the orders by screen through a real backup, restored («Sostituisci») and merged («Unisci»).
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/settings/list_sorts.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/temp_dir.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  setUp(() => dir = tempDir('list_sorts_'));

  Future<SharedPreferences> prefsWith(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues({'deviceId': 'here', ...values});
    return SharedPreferences.getInstance();
  }

  Future<File> backup(Map<String, Object> values) async {
    // In memory: creating the schema in a file is one fsync'd transaction per table, over 30 s on a busy disk.
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final zip = p.join(dir.path, 'b.zip');
    await BackupService(
      db: db,
      prefs: await prefsWith(values),
      coversDir: Directory(p.join(dir.path, 'src-covers'))..createSync(),
      downloadsFile: File(p.join(dir.path, 'downloads.json')),
      deviceId: 'there',
      platform: 'linux',
      now: () => DateTime(2026, 11, 8),
    ).createBackup(zip);
    return File(zip);
  }

  String shown(SharedPreferences prefs, ListScreen s) => listSortOf(SettingsStore(prefs).readSettings(), s).encode();

  const theirs = <String, Object>{
    'librarySort': 'year',
    'librarySortAscending': false,
    'listSorts': '{"albums":"year:desc","artists":"added:desc","librarySort":"year|false","playlists":"added:desc"}',
  };
  const mine = <String, Object>{
    'librarySort': 'plays',
    'librarySortAscending': false,
    'listSorts':
        '{"albums":"plays:desc","artists":"plays:desc","favorites":"plays:desc","librarySort":"plays|false","playlists":"plays:desc"}',
  };

  Future<SharedPreferences> merge(File zip, Map<String, Object> local) async {
    final prefs = await prefsWith(local);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await mergeBackup(zip, db, Directory(p.join(dir.path, 'covers')), prefs: prefs);
    return prefs;
  }

  test('«Sostituisci» brings the orders of the backup', () async {
    final zip = await backup(theirs);
    final prefs = await prefsWith(mine);
    final staging = Directory(p.join(dir.path, 'restore'));
    await stageFullRestore(zip, staging);
    expect(
      await applyPendingRestore(
          dbFile: File(p.join(dir.path, 'codecore.sqlite')),
          staging: staging,
          prefs: prefs,
          coversDir: Directory(p.join(dir.path, 'covers')),
          schemaVersion: kSchemaVersion),
      isTrue,
    );
    expect((shown(prefs, ListScreen.albums), shown(prefs, ListScreen.playlists)), ('year:desc', 'added:desc'));
  });

  test('«Unisci»: the backup wins screen by screen, the screens it lacks stay', () async {
    final prefs = await merge(await backup(theirs), mine);
    expect((shown(prefs, ListScreen.albums), shown(prefs, ListScreen.artists)), ('year:desc', 'added:desc'));
    expect(shown(prefs, ListScreen.favorites), 'plays:desc');
  });

  test('«Unisci» a backup with other screens only: its pair is the order of the three', () async {
    // Marked with the same pair as the backup, so only dropping them shows the backup's one.
    final prefs = await merge(
      await backup({'librarySort': 'plays', 'librarySortAscending': false, 'listSorts': '{"tracks":"year:desc"}'}),
      {
        ...mine,
        'listSorts':
            '{"albums":"year:desc","artists":"albumCount:desc","favorites":"plays:desc","librarySort":"plays|false","playlists":"added:desc"}',
      },
    );
    for (final s in kLibrarySortScreens) {
      expect(shown(prefs, s), 'plays:desc', reason: s.name);
    }
    expect((shown(prefs, ListScreen.tracks), shown(prefs, ListScreen.favorites)), ('year:desc', 'plays:desc'));
  });
}
