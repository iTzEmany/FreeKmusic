import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/not_duplicate_repository.dart';
import 'package:codecore/data/repositories/track_marks_repository.dart';
import 'package:codecore/data/settings/legacy_id_prefs_import.dart';
import 'package:codecore/services/backup/backup_service.dart' show settingsToJson;
import 'package:codecore/services/backup/restore_service.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

// Characterization (phase 181.5): a backup written by v1.9.0 (schema 28, id-bound preferences, user_data.json)
// (produced unmodified by tool/fixture_generators/gen_181_backup_test.dart run on the tag; the manifest uses the
// generator's fixed clock, while user_data.json's top-level createdAt is the wall clock of the run, as v1.9.0 writes it)
// and the old v14 one restore with «Sostituisci» and merge with «Unisci» without losing anything the app keeps today.
final _v28 = File('test/fixtures/backup/v28_backup.zip');
final _v14 = File('test/fixtures/backup/v14_backup.zip');

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('bf28'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<(AppDatabase, SharedPreferences)> replace(File zip, Map<String, Object> before) async {
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device', ...before});
    final prefs = await SharedPreferences.getInstance();
    final staging = Directory(p.join(dir.path, 'restore'));
    await stageFullRestore(zip, staging);
    final dbFile = File(p.join(dir.path, 'codecore.sqlite'));
    expect(
      await applyPendingRestore(dbFile: dbFile, staging: staging, prefs: prefs, coversDir: Directory(p.join(dir.path, 'covers')), schemaVersion: kSchemaVersion),
      isTrue,
    );
    final db = AppDatabase(NativeDatabase(dbFile));
    addTearDown(db.close);
    return (db, prefs);
  }

  test('the manifest of the v1.9.0 backup says schema 28, 6 tracks, 2 playlists', () async {
    final plan = await inspectBackup(_v28, deviceId: 'dev-v28-source', schemaVersion: kSchemaVersion);
    expect((plan.schemaVersion, plan.trackCount, plan.playlistCount, plan.sameDevice, plan.appVersion), (28, 6, 2, true, '1.9.0'));
  });

  test('Sostituisci with the v28 backup brings back every row and every setting, in order', () async {
    final (db, prefs) = await replace(_v28, {});
    expect((await db.select(db.tracks).get()).length, 7);
    expect((await db.select(db.folders).get()).map((f) => f.path), ['/music/a', '/music/b']);
    final playlists = await db.select(db.playlists).get();
    expect(playlists.map((x) => x.name), ['Mine', 'Empty']);
    final items = await (db.select(db.playlistTracks)..orderBy([(r) => OrderingTerm.asc(r.position)])).get();
    expect(items.map((r) => r.trackId), [1, 2, 5]);
    expect((await db.select(db.plays).get()).length, 2);
    expect((await db.select(db.radioStations).get()).length, 1);
    expect((await db.select(db.followedArtists).get()).length, 1);
    expect((await db.select(db.smartPlaylists).getSingle()).name, 'Rocky');
    expect((await db.select(db.trackGenres).get()).length, 2, reason: 'a v28 backup carries track_genres');

    expect(prefs.getString('theme'), 'oled');
    expect(prefs.getInt('crossfadeSeconds'), 4);
    expect(prefs.getBool('shuffle'), isTrue);
    expect(prefs.getString('deviceId'), 'this-device', reason: 'device-bound keys never travel');
    expect(prefs.getStringList('notDuplicates'), ['1,2']);
    expect(prefs.getStringList('reviewDismissed'), ['3']);
    expect(prefs.getStringList('lastQueueIds'), ['1', '2', '3']);
    expect(prefs.getStringList('offlinePlaylists'), ['s:1', 'p:00000000-0000-4000-8000-000000000001']);
    expect(File(p.join(dir.path, 'covers', 'ck1.jpg')).existsSync(), isTrue);
  });

  test('189.4: the v28 backup restored and started: its six keys land in the database and are pruned from the preferences', () async {
    final (db, prefs) = await replace(_v28, {});
    expect(prefs.getStringList('notDuplicates'), ['1,2'], reason: 'the restore applies the settings as written');
    expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue); // main does this at the same start
    final marks = TrackMarksRepository(db);
    expect(await marks.romanizations(), {2: 'la la'});
    expect(await marks.marked(TrackMark.lyricsHandWritten), {2});
    expect(await marks.marked(TrackMark.lyricsUnsynced), {1});
    expect(await marks.marked(TrackMark.reviewDismissed), {3});
    expect(await marks.marked(TrackMark.reviewChecked), {4});
    expect(await NotDuplicateRepository(db).pairs(), {(1, 2)});
    for (final k in idKeyedPrefKeys) {
      expect(prefs.containsKey(k), isFalse, reason: k);
    }
    expect(prefs.getString('theme'), 'oled');
    expect(settingsToJson(prefs).keys.toSet().intersection(idKeyedPrefKeys.toSet()), isEmpty);
  });

  test('Sostituisci with the v14 backup migrates it to the current schema and keeps playlists and settings', () async {
    final (db, prefs) = await replace(_v14, {});
    expect((await db.customSelect('PRAGMA user_version').getSingle()).data.values.first, kSchemaVersion);
    expect((await db.select(db.tracks).get()).length, 4);
    expect((await db.select(db.playlists).getSingle()).name, 'Mix');
    expect((await db.select(db.smartPlaylists).getSingle()).name, 'Regina');
    expect(prefs.getString('theme'), 'oled');
  });

  Future<AppDatabase> here() async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  test('Unisci with the v28 backup into an empty library keeps playlists, radios, followed artists, saved streams and plain settings', () async {
    final db = await here();
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device'});
    final prefs = await SharedPreferences.getInstance();
    final report = await mergeBackup(_v28, db, Directory(p.join(dir.path, 'c')), prefs: prefs);
    expect(report.playlistsCreated, 2);
    expect(report.radiosAdded, 1);
    expect(report.followedArtistsAdded, 1);
    expect(report.notFound, isNotEmpty, reason: 'the files of the backup are not in this empty library');
    expect((await db.select(db.playlists).get()).map((x) => x.name), unorderedEquals(['Mine', 'Empty']));
    expect(prefs.getString('theme'), 'oled');
    expect(prefs.getInt('crossfadeSeconds'), 4);
    // The id-bound keys are the ones «Unisci» leaves out (kMergeSkippedKeys).
    for (final k in ['notDuplicates', 'reviewDismissed', 'reviewChecked', 'unsyncedLyrics', 'handWrittenLyrics', 'manualRomanization', 'lastQueueIds', 'playlistSorts']) {
      expect(prefs.containsKey(k), isFalse, reason: k);
    }
    expect(File(p.join(dir.path, 'c', 'ck1.jpg')).existsSync(), isTrue);
  });

  test('Unisci with the v28 backup into a library that has the tracks recognizes them and marks the favourite', () async {
    final db = await here();
    for (final (path, title) in [('/other/a/one.mp3', 'One'), ('/other/a/two.mp3', 'Due èà')]) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
        path: path, title: title, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, artist: const Value('Band A'),
      ));
    }
    final report = await mergeBackup(_v28, db, Directory(p.join(dir.path, 'c')));
    expect(report.recognized, 2);
    expect((await (db.select(db.tracks)..where((t) => t.title.equals('Due èà'))).getSingle()).isFavorite, isTrue);
    expect((await db.select(db.playlistTracks).get()).length, 2, reason: 'the two recognized items; the stream item has its own row');
  });

  test('Unisci with the v14 backup (no user_data.json) merges what its database holds and changes nothing else', () async {
    final db = await here();
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device'});
    final prefs = await SharedPreferences.getInstance();
    final report = await mergeBackup(_v14, db, Directory(p.join(dir.path, 'c')), prefs: prefs);
    expect(report.tables, isNotNull, reason: 'the database of the backup was read');
    expect(report.tables.backupDbUnreadable, isFalse);
    expect(await db.select(db.playlists).get(), isEmpty, reason: 'a v14 backup has no portable playlists: only the tables are merged');
    expect(prefs.getString('theme'), 'oled');
    expect(prefs.getString('deviceId'), 'this-device');
  });
}
