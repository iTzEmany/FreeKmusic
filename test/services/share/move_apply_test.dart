import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:codecore/services/share/move_apply.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('mv'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> addTrack(AppDatabase db, String path, String title, {int kind = 0, int? folderId, int plays = 0}) =>
      db.into(db.tracks).insert(TracksCompanion.insert(
        path: path, title: title, albumKey: 'k$title', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
        kind: Value(kind), folderId: Value(folderId), playCount: Value(plays), isFavorite: Value(title == 'a'),
      ));

  /// The old device: two folders, three songs, an episode, a playlist; trusted/keys/offline that must not travel.
  Future<File> oldBackup({required String music1, required String music2, required String episode}) async {
    final db = AppDatabase(NativeDatabase.memory());
    final f1 = await db.into(db.folders).insert(FoldersCompanion.insert(path: music1, addedAt: 1));
    final f2 = await db.into(db.folders).insert(FoldersCompanion.insert(path: music2, addedAt: 1));
    final sep = music1.contains(r'\') ? r'\' : '/';
    await addTrack(db, '$music1${sep}a.mp3', 'a', folderId: f1, plays: 3);
    await addTrack(db, '$music1${sep}sub${sep}b.mp3', 'b', folderId: f1);
    await addTrack(db, '$music2${sep}c.mp3', 'c', folderId: f2);
    await addTrack(db, '${music1}2${sep}d.mp3', 'd'); // sibling sharing the prefix text: must not move
    await addTrack(db, episode, 'ep', kind: 1);
    await db.into(db.podcasts).insert(PodcastsCompanion.insert(feedUrl: 'https://x/f', title: 'Show', addedAt: 1));
    await db.into(db.playlists).insert(PlaylistsCompanion.insert(name: 'P', createdAt: 1, updatedAt: const Value(1), uuid: const Value('u1')));
    await db.into(db.offlineFiles).insert(OfflineFilesCompanion.insert(streamKey: 's', fileName: 'x.m4a', bytes: 1, source: 0, addedAt: 1));
    SharedPreferences.setMockInitialValues({
      'theme': 'oled', 'deviceId': 'old', 'trustedDevices': '[{"id":"zzz"}]', 'jamAnnounceKey': 'secret',
    });
    final out = File(p.join(dir.path, 'old.zip'));
    final covers = Directory(p.join(dir.path, 'oc'))..createSync();
    await BackupService(
      db: db, prefs: await SharedPreferences.getInstance(), coversDir: covers,
      downloadsFile: File(p.join(dir.path, 'none.json')), deviceId: 'old',
    ).createBackup(out.path);
    await db.close();
    return out;
  }

  Future<List<(String, String)>> rows(File f, String sql) async {
    final db = AppDatabase(NativeDatabase(f));
    final r = [for (final x in await db.customSelect(sql).get()) (x.read<String>('a'), x.read<String>('b'))];
    await db.close();
    return r;
  }

  MoveApply make(AppDatabase db, {Future<void> Function(Folder)? scan, SharedPreferences? prefs}) => MoveApply(
    db: db, staging: Directory(p.join(dir.path, 'restore')), coversDir: Directory(p.join(dir.path, 'covers')),
    scanFolder: scan ?? (_) async {}, prefs: prefs,
  );

  test('remapPath: segment boundary, Windows to Android, drive letters, case', () {
    expect(remapPath('/m/a.mp3', '/m', '/s/Music'), '/s/Music/a.mp3');
    expect(remapPath('/m2/a.mp3', '/m', '/s/Music'), isNull);
    expect(remapPath('/m', '/m', '/s/Music'), '/s/Music');
    expect(remapPath(r'C:\Music\Rock\a.mp3', r'C:\Music', '/storage/emulated/0/Music'), '/storage/emulated/0/Music/Rock/a.mp3');
    expect(remapPath(r'c:\music\a.mp3', r'C:\Music\', '/s/M'), '/s/M/a.mp3', reason: 'drive paths ignore case, trailing separator');
    expect(remapPath('/s/M/Rock/a.mp3', '/s/M', r'D:\Lib'), r'D:\Lib\Rock\a.mp3');
    expect(remapPath('/m/a.mp3', '/M', '/x'), isNull, reason: 'POSIX is case-sensitive');
  });

  test('empty library: staged without questions, paths remapped for many folders, marker last, old DB kept', () async {
    final zip = await oldBackup(music1: r'C:\Music\One', music2: r'C:\Music\Two', episode: r'C:\data\podcasts\7\ep.mp3');
    final live = AppDatabase(NativeDatabase.memory());
    final apply = make(live);
    expect(await apply.isEmptyLibrary(), isTrue);
    await apply.apply(
      backupZip: zip,
      folderMap: {r'C:\Music\One': '/storage/Music/One', r'C:\Music\Two': '/storage/Music/Two'},
      podcastsDir: '/storage/podcasts',
      mode: MoveMode.replace,
    );
    final staged = File(p.join(dir.path, 'restore', 'codecore.sqlite'));
    expect(File(p.join(dir.path, 'restore', 'ready')).existsSync(), isTrue);
    expect(await rows(staged, 'SELECT path AS a, path AS b FROM folders ORDER BY path'),
        [('/storage/Music/One', '/storage/Music/One'), ('/storage/Music/Two', '/storage/Music/Two')]);
    expect([for (final r in await rows(staged, 'SELECT path AS a, title AS b FROM tracks ORDER BY title')) r.$1], [
      '/storage/Music/One/a.mp3', '/storage/Music/One/sub/b.mp3', '/storage/Music/Two/c.mp3',
      r'C:\Music\One2\d.mp3', '/storage/podcasts/7/ep.mp3',
    ]);
    expect(await rows(staged, "SELECT streamKey AS a, fileName AS b FROM (SELECT stream_key AS streamKey, file_name AS fileName FROM offline_files)"), isEmpty);
    await live.close();
  });

  test('after the restart: old DB kept as before-restore, playlists/plays/theme equal, no trusted, no keys', () async {
    final zip = await oldBackup(music1: '/m', music2: '/m2x', episode: '/d/podcasts/7/ep.mp3');
    final dbFile = File(p.join(dir.path, 'codecore.sqlite'));
    final seed = AppDatabase(NativeDatabase.memory());
    await addTrack(seed, '/own/o.mp3', 'own');
    await seed.customStatement('VACUUM INTO ?', [dbFile.path]);
    await seed.close();
    final live = AppDatabase(NativeDatabase(dbFile));
    final apply = make(live);
    await apply.apply(backupZip: zip, folderMap: {'/m': '/new/m'}, podcastsDir: '/new/pod', mode: MoveMode.replace);
    await live.close();
    SharedPreferences.setMockInitialValues({'deviceId': 'new', 'trustedDevices': '[{"id":"old-device"}]'});
    final prefs = await SharedPreferences.getInstance();
    expect(
      await applyPendingRestore(
        dbFile: dbFile, staging: Directory(p.join(dir.path, 'restore')), prefs: prefs,
        coversDir: Directory(p.join(dir.path, 'covers')), schemaVersion: kSchemaVersion,
      ),
      isTrue,
    );
    expect(await rows(File('${dbFile.path}.before-restore'), 'SELECT path AS a, title AS b FROM tracks'), [('/own/o.mp3', 'own')]);
    expect(await rows(dbFile, "SELECT name AS a, uuid AS b FROM playlists"), [('P', 'u1')]);
    final t = await rows(dbFile, "SELECT path AS a, CAST(play_count AS TEXT) || is_favorite AS b FROM tracks WHERE title = 'a'");
    expect(t, [('/new/m/a.mp3', '31')]);
    expect(prefs.getString('theme'), 'oled');
    expect(prefs.getString('trustedDevices'), '[{"id":"old-device"}]', reason: 'keeps its own, the just-paired old one');
    expect(prefs.getString('deviceId'), 'new');
    expect(prefs.containsKey('jamAnnounceKey'), isFalse);
    final names = Directory(dir.path).listSync(recursive: true).map((e) => e.path).where((e) => e.contains('offline') || e.contains('cache'));
    expect(names, isEmpty);
    final z = ZipDecoder().decodeBytes(zip.readAsBytesSync());
    expect(z.files.any((e) => e.name.startsWith('offline') || e.name.contains('stream_cache') || e.name.contains('trash')), isFalse);
  });

  test('non-empty + Unisci: folders scanned first, 5 + old ones, nothing deleted', () async {
    final zip = await oldBackup(music1: '/m', music2: '/m2x', episode: '/d/podcasts/7/ep.mp3');
    final live = AppDatabase(NativeDatabase.memory());
    for (var i = 0; i < 5; i++) {
      await addTrack(live, '/own/$i.mp3', 'own$i');
    }
    final scanned = <String>[];
    final apply = make(live, scan: (f) async {
      scanned.add(f.path);
      // Stands in for the scanner: the copied files are found at their new paths.
      for (final t in ['a', 'b', 'c']) {
        await addTrack(live, '${f.path}/$t.mp3', t, folderId: f.id);
      }
    });
    expect(await apply.isEmptyLibrary(), isFalse);
    await apply.apply(backupZip: zip, folderMap: {'/m': '/new/m'}, podcastsDir: '/new/pod', mode: MoveMode.merge);
    expect(scanned, ['/new/m']);
    final titles = [for (final t in await live.select(live.tracks).get()) t.title];
    expect(titles.where((t) => t.startsWith('own')), hasLength(5));
    expect(titles, containsAll(['a', 'b', 'c']));
    expect((await live.select(live.playlists).get()).map((e) => e.name), contains('P'));
    await live.close();
  });
}
