import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:codecore/services/backup/user_data.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

// Characterization (phase 181.5): export then import with kBackupFormat = 1; fields a backup may lack read as empty.
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('brt'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('kBackupFormat is 1 and the manifest says so', () async {
    expect(kBackupFormat, 1);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({});
    final zip = File(p.join(dir.path, 'e.zip'));
    await BackupService(
      db: db, prefs: await SharedPreferences.getInstance(), coversDir: Directory(p.join(dir.path, 'none')),
      downloadsFile: File(p.join(dir.path, 'none.json')), deviceId: 'd',
    ).createBackup(zip.path);
    final m = jsonDecode(utf8.decode(ZipDecoder().decodeBytes(zip.readAsBytesSync()).findFile('manifest.json')!.content as List<int>)) as Map;
    expect((m['backupFormat'], m['schemaVersion']), (1, kSchemaVersion));
  });

  test('export then Sostituisci gives back the same tracks, playlist order and settings', () async {
    final src = AppDatabase(NativeDatabase.memory());
    for (final t in ['a', 'b', 'c']) {
      await src.into(src.tracks).insert(TracksCompanion.insert(
        path: '/m/$t.mp3', title: t, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, isFavorite: Value(t == 'b'),
      ));
    }
    final pl = await src.into(src.playlists).insert(PlaylistsCompanion.insert(name: 'P', createdAt: 1));
    for (final (pos, id) in [(0, 3), (1, 1)]) {
      await src.into(src.playlistTracks).insert(PlaylistTracksCompanion.insert(playlistId: pl, trackId: id, position: pos));
    }
    SharedPreferences.setMockInitialValues({'theme': 'oled', 'volume': 0.5, 'jamNames': ['x', 'y'], 'deviceId': 'A'});
    final zip = File(p.join(dir.path, 'r.zip'));
    await BackupService(
      db: src, prefs: await SharedPreferences.getInstance(), coversDir: Directory(p.join(dir.path, 'none')),
      downloadsFile: File(p.join(dir.path, 'none.json')), deviceId: 'A',
    ).createBackup(zip.path);
    await src.close();

    SharedPreferences.setMockInitialValues({'deviceId': 'B'});
    final prefs = await SharedPreferences.getInstance();
    final staging = Directory(p.join(dir.path, 'restore'));
    await stageFullRestore(zip, staging);
    final dbFile = File(p.join(dir.path, 'codecore.sqlite'));
    expect(await applyPendingRestore(dbFile: dbFile, staging: staging, prefs: prefs, coversDir: Directory(p.join(dir.path, 'c')), schemaVersion: kSchemaVersion), isTrue);
    final db = AppDatabase(NativeDatabase(dbFile));
    addTearDown(db.close);
    expect((await db.select(db.tracks).get()).map((t) => (t.title, t.isFavorite)), [('a', false), ('b', true), ('c', false)]);
    final order = await (db.select(db.playlistTracks)..orderBy([(r) => OrderingTerm.asc(r.position)])).get();
    expect(order.map((r) => r.trackId), [3, 1]);
    expect((prefs.getString('theme'), prefs.getDouble('volume'), prefs.getString('deviceId')), ('oled', 0.5, 'B'));
    expect(prefs.getStringList('jamNames'), ['x', 'y']);
  });

  test('a user_data.json with only the format reads as empty lists; unknown fields are ignored; a newer format is refused', () {
    final d = UserData.fromJson({'format': 1, 'somethingNew': 5});
    expect(d.createdAt, 0);
    for (final l in [d.tracks, d.playlists, d.imports, d.radios, d.followedArtists, d.artistCountries, d.artistAliases, d.artistNotSame, d.artistImages, d.favoriteCollections]) {
      expect(l, isEmpty);
    }
    expect(() => UserData.fromJson({'format': 99}), throwsFormatException);
    expect(() => UserData.fromJson({}), throwsFormatException, reason: 'no format at all is not accepted');
  });

  Future<File> forged(Map<String, List<int>> files) async {
    final a = Archive();
    files.forEach((n, b) => a.addFile(ArchiveFile.bytes(n, b)));
    return File(p.join(dir.path, 'forged.zip'))..writeAsBytesSync(ZipEncoder().encode(a));
  }

  test('a manifest with only backupFormat and schemaVersion inspects as empty', () async {
    final zip = await forged({'manifest.json': utf8.encode(jsonEncode({'backupFormat': 1, 'schemaVersion': 28}))});
    final plan = await inspectBackup(zip, deviceId: 'x', schemaVersion: kSchemaVersion);
    expect((plan.createdAt, plan.appVersion, plan.platform, plan.trackCount, plan.playlistCount, plan.sameDevice), (0, '', '', 0, 0, false));
  });

  test('Unisci of a minimal zip (user_data.json with the format only, no database, no settings, no covers) changes nothing', () async {
    final zip = await forged({'user_data.json': utf8.encode('{"format":1}')});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final report = await mergeBackup(zip, db, Directory(p.join(dir.path, 'c')));
    expect((report.recognized, report.favoritesAdded, report.playlistsCreated, report.radiosAdded, report.followedArtistsAdded), (0, 0, 0, 0, 0));
    expect(report.notFound, isEmpty);
    expect(await db.select(db.playlists).get(), isEmpty);
  });

  test('Unisci of a zip without user_data.json is refused', () async {
    final zip = await forged({'manifest.json': utf8.encode('{"backupFormat":1}')});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await expectLater(mergeBackup(zip, db, Directory(p.join(dir.path, 'c'))), throwsA(isA<RestoreException>()));
  });

  test('Sostituisci of a zip with a database but no settings.json, covers or dislikes applies and leaves the settings alone', () async {
    final src = AppDatabase(NativeDatabase.memory());
    await src.into(src.tracks).insert(TracksCompanion.insert(path: '/m/a.mp3', title: 'a', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1));
    final full = File(p.join(dir.path, 'full.zip'));
    SharedPreferences.setMockInitialValues({});
    await BackupService(
      db: src, prefs: await SharedPreferences.getInstance(), coversDir: Directory(p.join(dir.path, 'none')),
      downloadsFile: File(p.join(dir.path, 'none.json')), deviceId: 'A',
    ).createBackup(full.path);
    await src.close();
    final onlyDb = await forged({
      for (final f in ZipDecoder().decodeBytes(full.readAsBytesSync()).files)
        if (f.isFile && f.name == 'codecore.sqlite') f.name: f.content as List<int>,
    });
    SharedPreferences.setMockInitialValues({'theme': 'light'});
    final prefs = await SharedPreferences.getInstance();
    final staging = Directory(p.join(dir.path, 'restore'));
    await stageFullRestore(onlyDb, staging);
    expect(await applyPendingRestore(dbFile: File(p.join(dir.path, 'codecore.sqlite')), staging: staging, prefs: prefs, coversDir: Directory(p.join(dir.path, 'c')), schemaVersion: kSchemaVersion), isTrue);
    expect(prefs.getString('theme'), 'light');
  });
}
