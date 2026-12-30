// R-437 through a real backup file: «Sostituisci» and «Unisci» bring back measures and corrections.
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_traits_repository.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/temp_dir.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  late SharedPreferences prefs;
  setUp(() async {
    dir = tempDir('traits_file_backup_');
    SharedPreferences.setMockInitialValues({'deviceId': 'here'});
    prefs = await SharedPreferences.getInstance();
  });

  Future<(AppDatabase, int)> library() async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final folder = await db.into(db.folders).insert(FoldersCompanion.insert(path: '/music', addedAt: 1));
    final id = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/music/a.mp3', title: 'a', albumKey: 'k', format: 'mp3', sizeBytes: 10, mtimeMs: 20, addedAt: 1,
        artist: const Value('Art'), durationMs: const Value(60000), folderId: Value(folder)));
    return (db, id);
  }

  Future<File> backup() async {
    final (db, id) = await library();
    final traits = TrackTraitsRepository(db);
    await traits.saveMeasure((id: id, path: '', sizeBytes: 10, mtimeMs: 20), bpm: 71, intensity: 40);
    await traits.editManual([id], (bpm: (142,), level: null, sung: null, langs: ('it', null)), now: 500);
    final zip = p.join(dir.path, 'b.zip');
    await BackupService(
      db: db,
      prefs: prefs,
      coversDir: Directory(p.join(dir.path, 'src-covers'))..createSync(),
      downloadsFile: File(p.join(dir.path, 'downloads.json')),
      deviceId: 'there',
      platform: 'linux',
      now: () => DateTime(2026, 12, 30),
    ).createBackup(zip);
    return File(zip);
  }

  Future<List<Object?>> traitsOf(AppDatabase db) async {
    final r = (await db.select(db.trackTraitsTable).get()).single;
    return [r.bpm, r.intensity, r.myBpm, r.myLang, r.myUpdatedAt];
  }

  test('«Sostituisci»', () async {
    final staging = Directory(p.join(dir.path, 'restore')), file = File(p.join(dir.path, 'codecore.sqlite'));
    await stageFullRestore(await backup(), staging);
    expect(
      await applyPendingRestore(
          dbFile: file,
          staging: staging,
          prefs: prefs,
          coversDir: Directory(p.join(dir.path, 'covers')),
          schemaVersion: kSchemaVersion),
      isTrue,
    );
    final db = AppDatabase(NativeDatabase(file));
    try {
      expect(await traitsOf(db), [71.0, 40.0, 142.0, 'it', 500]);
    } finally {
      await db.close();
    }
  });

  test('«Unisci» fills an empty library; a newer correction here stays', () async {
    final zip = await backup();
    for (final (mine, expected) in [(null, 142.0), (90.0, 90.0)]) {
      final (db, id) = await library();
      if (mine != null) {
        await TrackTraitsRepository(db).editManual([id], (bpm: (mine,), level: null, sung: null, langs: null), now: 900);
      }
      await mergeBackup(zip, db, Directory(p.join(dir.path, 'covers')), prefs: prefs);
      expect((await traitsOf(db)).take(3), [71.0, 40.0, expected]);
    }
  });
}
