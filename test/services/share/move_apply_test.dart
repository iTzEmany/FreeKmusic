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

  Future<void> addTrack(
    AppDatabase db,
    String path,
    String title, {
    int kind = 0,
    int? folderId,
    int plays = 0,
  }) => db
      .into(db.tracks)
      .insert(
        TracksCompanion.insert(
          path: path,
          title: title,
          albumKey: 'k$title',
          format: 'mp3',
          sizeBytes: 1,
          mtimeMs: 1,
          addedAt: 1,
          kind: Value(kind),
          folderId: Value(folderId),
          playCount: Value(plays),
          isFavorite: Value(title == 'a'),
        ),
      );

  /// The old device: two folders, three songs, an episode, a playlist; trusted/keys/offline that must not travel.
  Future<File> oldBackup({
    required String music1,
    required String music2,
    required String episode,
  }) async {
    final db = AppDatabase(NativeDatabase.memory());
    final f1 = await db
        .into(db.folders)
        .insert(FoldersCompanion.insert(path: music1, addedAt: 1));
    final f2 = await db
        .into(db.folders)
        .insert(FoldersCompanion.insert(path: music2, addedAt: 1));
    final sep = music1.contains(r'\') ? r'\' : '/';
    await addTrack(db, '$music1${sep}a.mp3', 'a', folderId: f1, plays: 3);
    await addTrack(db, '$music1${sep}sub${sep}b.mp3', 'b', folderId: f1);
    await addTrack(db, '$music2${sep}c.mp3', 'c', folderId: f2);
    await addTrack(
      db,
      '${music1}2${sep}d.mp3',
      'd',
    ); // sibling sharing the prefix text: must not move
    await addTrack(db, episode, 'ep', kind: 1);
    await db
        .into(db.podcasts)
        .insert(
          PodcastsCompanion.insert(
            feedUrl: 'https://x/f',
            title: 'Show',
            addedAt: 1,
          ),
        );
    await db
        .into(db.playlists)
        .insert(
          PlaylistsCompanion.insert(
            name: 'P',
            createdAt: 1,
            updatedAt: const Value(1),
            uuid: const Value('u1'),
          ),
        );
    for (final (i, t) in [1, 2].indexed) {
      await db
          .into(db.playlistTracks)
          .insert(
            PlaylistTracksCompanion.insert(
              playlistId: 1,
              trackId: t,
              position: i,
            ),
          );
    }
    await db
        .into(db.plays)
        .insert(PlaysCompanion.insert(trackId: 1, playedAt: 5));
    await db
        .into(db.offlineFiles)
        .insert(
          OfflineFilesCompanion.insert(
            streamKey: 's',
            fileName: 'x.m4a',
            bytes: 1,
            source: 0,
            addedAt: 1,
          ),
        );
    SharedPreferences.setMockInitialValues({
      'theme': 'oled',
      'deviceId': 'old',
      'trustedDevices': '[{"id":"zzz"}]',
      'jamAnnounceKey': 'secret',
    });
    final out = File(p.join(dir.path, 'old.zip'));
    final covers = Directory(p.join(dir.path, 'oc'))..createSync();
    await BackupService(
      db: db,
      prefs: await SharedPreferences.getInstance(),
      coversDir: covers,
      downloadsFile: File(p.join(dir.path, 'none.json')),
      deviceId: 'old',
    ).createBackup(out.path);
    await db.close();
    return out;
  }

  Future<List<(String, String)>> rows(File f, String sql) async {
    final db = AppDatabase(NativeDatabase(f));
    final r = [
      for (final x in await db.customSelect(sql).get())
        (x.read<String>('a'), x.read<String>('b')),
    ];
    await db.close();
    return r;
  }

  MoveApply make(
    AppDatabase db, {
    Future<void> Function(Folder)? scan,
    SharedPreferences? prefs,
  }) => MoveApply(
    db: db,
    staging: Directory(p.join(dir.path, 'restore')),
    coversDir: Directory(p.join(dir.path, 'covers')),
    scanFolder: scan ?? (_) async {},
    prefs: prefs,
  );

  test(
    'remapPath: segment boundary, Windows to Android, drive letters, case',
    () {
      expect(remapPath('/m/a.mp3', '/m', '/s/Music'), '/s/Music/a.mp3');
      expect(remapPath('/m2/a.mp3', '/m', '/s/Music'), isNull);
      expect(remapPath('/m', '/m', '/s/Music'), '/s/Music');
      expect(
        remapPath(
          r'C:\Music\Rock\a.mp3',
          r'C:\Music',
          '/storage/emulated/0/Music',
        ),
        '/storage/emulated/0/Music/Rock/a.mp3',
      );
      expect(
        remapPath(r'c:\music\a.mp3', r'C:\Music\', '/s/M'),
        '/s/M/a.mp3',
        reason: 'drive paths ignore case, trailing separator',
      );
      expect(
        remapPath('/s/M/Rock/a.mp3', '/s/M', r'D:\Lib'),
        r'D:\Lib\Rock\a.mp3',
      );
      expect(
        remapPath('/m/a.mp3', '/M', '/x'),
        isNull,
        reason: 'POSIX is case-sensitive',
      );
    },
  );

  test('empty library: staged without questions, paths remapped for many folders, marker last, old DB kept', () async {
    final zip = await oldBackup(
      music1: r'C:\Music\One',
      music2: r'C:\Music\Two',
      episode: r'C:\data\podcasts\7\ep.mp3',
    );
    final live = AppDatabase(NativeDatabase.memory());
    final apply = make(live);
    expect(await apply.isEmptyLibrary(), isTrue);
    await apply.apply(
      backupZip: zip,
      folderMap: {
        r'C:\Music\One': '/storage/Music/One',
        r'C:\Music\Two': '/storage/Music/Two',
      },
      podcastsDir: '/storage/podcasts',
      mode: MoveMode.replace,
    );
    final staged = File(p.join(dir.path, 'restore', 'codecore.sqlite'));
    expect(File(p.join(dir.path, 'restore', 'ready')).existsSync(), isTrue);
    expect(
      await rows(
        staged,
        'SELECT path AS a, path AS b FROM folders ORDER BY path',
      ),
      [
        ('/storage/Music/One', '/storage/Music/One'),
        ('/storage/Music/Two', '/storage/Music/Two'),
      ],
    );
    expect(
      [
        for (final r in await rows(
          staged,
          'SELECT path AS a, title AS b FROM tracks ORDER BY title',
        ))
          r.$1,
      ],
      [
        '/storage/Music/One/a.mp3',
        '/storage/Music/One/sub/b.mp3',
        '/storage/Music/Two/c.mp3',
        r'C:\Music\One2\d.mp3',
        '/storage/podcasts/7/ep.mp3',
      ],
    );
    expect(
      await rows(
        staged,
        "SELECT streamKey AS a, fileName AS b FROM (SELECT stream_key AS streamKey, file_name AS fileName FROM offline_files)",
      ),
      isEmpty,
    );
    await live.close();
  });

  test('after the restart: old DB kept as before-restore, playlists/plays/theme equal, no trusted, no keys', () async {
    final zip = await oldBackup(
      music1: '/m',
      music2: '/m2x',
      episode: '/d/podcasts/7/ep.mp3',
    );
    final dbFile = File(p.join(dir.path, 'codecore.sqlite'));
    final seed = AppDatabase(NativeDatabase.memory());
    await addTrack(seed, '/own/o.mp3', 'own');
    await seed.customStatement('VACUUM INTO ?', [dbFile.path]);
    await seed.close();
    final live = AppDatabase(NativeDatabase(dbFile));
    final apply = make(live);
    await apply.apply(
      backupZip: zip,
      folderMap: {'/m': '/new/m'},
      podcastsDir: '/new/pod',
      mode: MoveMode.replace,
    );
    await live.close();
    SharedPreferences.setMockInitialValues({
      'deviceId': 'new',
      'trustedDevices': '[{"id":"old-device"}]',
    });
    final prefs = await SharedPreferences.getInstance();
    expect(
      await applyPendingRestore(
        dbFile: dbFile,
        staging: Directory(p.join(dir.path, 'restore')),
        prefs: prefs,
        coversDir: Directory(p.join(dir.path, 'covers')),
        schemaVersion: kSchemaVersion,
      ),
      isTrue,
    );
    expect(
      await rows(
        File('${dbFile.path}.before-restore'),
        'SELECT path AS a, title AS b FROM tracks',
      ),
      [('/own/o.mp3', 'own')],
    );
    expect(await rows(dbFile, "SELECT name AS a, uuid AS b FROM playlists"), [
      ('P', 'u1'),
    ]);
    final t = await rows(
      dbFile,
      "SELECT path AS a, CAST(play_count AS TEXT) || is_favorite AS b FROM tracks WHERE title = 'a'",
    );
    expect(t, [('/new/m/a.mp3', '31')]);
    expect(prefs.getString('theme'), 'oled');
    expect(
      prefs.getString('trustedDevices'),
      '[{"id":"old-device"}]',
      reason: 'keeps its own, the just-paired old one',
    );
    expect(prefs.getString('deviceId'), 'new');
    expect(prefs.containsKey('jamAnnounceKey'), isFalse);
    final names = Directory(dir.path)
        .listSync(recursive: true)
        .map((e) => e.path)
        .where((e) => e.contains('offline') || e.contains('cache'));
    expect(names, isEmpty);
    final z = ZipDecoder().decodeBytes(zip.readAsBytesSync());
    expect(
      z.files.any(
        (e) =>
            e.name.startsWith('offline') ||
            e.name.contains('stream_cache') ||
            e.name.contains('trash'),
      ),
      isFalse,
    );
  });

  test(
    'non-empty + Unisci: folders scanned first, 5 + old ones, nothing deleted',
    () async {
      final zip = await oldBackup(
        music1: '/m',
        music2: '/m2x',
        episode: '/d/podcasts/7/ep.mp3',
      );
      final live = AppDatabase(NativeDatabase.memory());
      for (var i = 0; i < 5; i++) {
        await addTrack(live, '/own/$i.mp3', 'own$i');
      }
      final scanned = <String>[];
      final apply = make(
        live,
        scan: (f) async {
          scanned.add(f.path);
          // Stands in for the scanner: the copied files are found at their new paths.
          for (final t in ['a', 'b', 'c']) {
            await addTrack(live, '${f.path}/$t.mp3', t, folderId: f.id);
          }
        },
      );
      expect(await apply.isEmptyLibrary(), isFalse);
      await apply.apply(
        backupZip: zip,
        folderMap: {'/m': '/new/m'},
        podcastsDir: '/new/pod',
        mode: MoveMode.merge,
      );
      expect(scanned, ['/new/m']);
      final titles = [
        for (final t in await live.select(live.tracks).get()) t.title,
      ];
      expect(titles.where((t) => t.startsWith('own')), hasLength(5));
      expect(titles, containsAll(['a', 'b', 'c']));
      expect(
        (await live.select(live.playlists).get()).map((e) => e.name),
        contains('P'),
      );
      final ids = {
        for (final t in await live.select(live.tracks).get())
          if (t.folderId != null) t.title: t.id,
      };
      final items = await live.select(live.playlistTracks).get();
      expect(
        {for (final i in items) i.trackId},
        {ids['a'], ids['b']},
        reason: 'playlist items resolved to the scanned rows',
      );
      expect(
        [for (final x in await live.select(live.plays).get()) x.trackId],
        [ids['a']],
        reason: 'plays resolved too',
      );
      await live.close();
    },
  );

  test('remapPath lows: UNC target, root /, mixed separators, backslash in a Linux name', () {
    expect(
      remapPath(r'\\srv\sh\M\y.mp3', r'\\srv\sh\M', r'\\nas\sh'),
      r'\\nas\sh\y.mp3',
    );
    expect(remapPath('/m/a.mp3', '/m', '/'), '/a.mp3');
    expect(remapPath('/a.mp3', '/', '/new'), '/new/a.mp3');
    expect(remapPath(r'C:\Music\a.mp3', 'C:/Music', '/s'), '/s/a.mp3');
    expect(
      remapPath('/m/AC\\DC.mp3', '/m', '/new'),
      '/new/AC\\DC.mp3',
      reason: 'a Linux name keeps its backslash',
    );
    expect(
      remapPath(r'C:\Music\x.mp3', r'C:\Music', r'D:\Lib'),
      r'D:\Lib\x.mp3',
    );
  });

  test('replace: a copied file goes to where it was really written («a (2).mp3»), the rest by prefix, nested folders, kind 2 untouched', () async {
    final zip = await oldBackup(
      music1: '/m',
      music2: '/m/rock',
      episode: '/d/podcasts/7/ep.mp3',
    );
    final live = AppDatabase(NativeDatabase.memory());
    await make(live).apply(
      backupZip: zip,
      folderMap: {'/m': '/new/m', '/m/rock': '/new/Rock'},
      fileMap: {
        '/m/a.mp3': '/new/m/a (2).mp3',
        '/d/podcasts/7/ep.mp3': '/new/pod/7/ep_.mp3',
      },
      podcastsDir: '/new/pod',
      mode: MoveMode.replace,
    );
    final staged = File(p.join(dir.path, 'restore', 'codecore.sqlite'));
    final t = {
      for (final r in await rows(
        staged,
        'SELECT title AS a, path AS b FROM tracks',
      ))
        r.$1: r.$2,
    };
    expect(t['a'], '/new/m/a (2).mp3');
    expect(
      t['b'],
      '/new/m/sub/b.mp3',
      reason: 'no per-file entry: prefix fallback',
    );
    expect(t['c'], '/new/Rock/c.mp3', reason: 'the longest old folder wins');
    expect(t['ep'], '/new/pod/7/ep_.mp3');
    expect(
      await rows(
        staged,
        "SELECT CAST(play_count AS TEXT) AS a, CAST(is_favorite AS TEXT) AS b FROM tracks WHERE title = 'a'",
      ),
      [('3', '1')],
    );
    expect(
      await rows(
        staged,
        "SELECT CAST(track_id AS TEXT) AS a, CAST(position AS TEXT) AS b FROM playlist_tracks ORDER BY position",
      ),
      [('1', '0'), ('2', '1')],
    );
    await live.close();
  });

  test('replace: a streaming row (kind 2) keeps its value', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await addTrack(db, 'https://x/y', 'stream', kind: 2);
    await addTrack(db, '/m/a.mp3', 'a');
    SharedPreferences.setMockInitialValues({});
    final zip = File(p.join(dir.path, 's.zip'));
    await BackupService(
      db: db,
      prefs: await SharedPreferences.getInstance(),
      coversDir: Directory(p.join(dir.path, 'oc'))..createSync(),
      downloadsFile: File(p.join(dir.path, 'none.json')),
      deviceId: 'old',
    ).createBackup(zip.path);
    await db.close();
    final live = AppDatabase(NativeDatabase.memory());
    await make(live).apply(
      backupZip: zip,
      folderMap: {'/m': '/n'},
      podcastsDir: '/p',
      mode: MoveMode.replace,
    );
    final staged = File(p.join(dir.path, 'restore', 'codecore.sqlite'));
    expect(
      await rows(
        staged,
        'SELECT title AS a, path AS b FROM tracks ORDER BY title',
      ),
      [('a', '/n/a.mp3'), ('stream', 'https://x/y')],
    );
    await live.close();
  });

  test('empty-library override: MoveMode.merge on an empty DB is staged as a replace', () async {
    final zip = await oldBackup(
      music1: '/m',
      music2: '/m2x',
      episode: '/d/podcasts/7/ep.mp3',
    );
    final live = AppDatabase(NativeDatabase.memory());
    await make(live).apply(
      backupZip: zip,
      folderMap: {'/m': '/new/m'},
      podcastsDir: '/new/pod',
      mode: MoveMode.merge,
    );
    expect(File(p.join(dir.path, 'restore', 'ready')).existsSync(), isTrue);
    await live.close();
  });

  test('not empty without any music: a streaming row, a playlist, a play or a podcast still asks', () async {
    final a = AppDatabase(NativeDatabase.memory());
    await addTrack(a, 'https://x/y', 's', kind: 2);
    expect(await make(a).isEmptyLibrary(), isFalse);
    final b = AppDatabase(NativeDatabase.memory());
    await b
        .into(b.playlists)
        .insert(
          PlaylistsCompanion.insert(
            name: 'P',
            createdAt: 1,
            updatedAt: const Value(1),
            uuid: const Value('u'),
          ),
        );
    expect(await make(b).isEmptyLibrary(), isFalse);
    final c = AppDatabase(NativeDatabase.memory());
    await c
        .into(c.podcasts)
        .insert(
          PodcastsCompanion.insert(
            feedUrl: 'https://x/f',
            title: 'Show',
            addedAt: 1,
          ),
        );
    expect(await make(c).isEmptyLibrary(), isFalse);
    for (final d in [a, b, c]) {
      await d.close();
    }
  });

  test('Unisci: the podcasts folder is not scanned as music', () async {
    final zip = await oldBackup(
      music1: '/m',
      music2: '/m2x',
      episode: '/d/podcasts/7/ep.mp3',
    );
    final live = AppDatabase(NativeDatabase.memory());
    await addTrack(live, '/own/o.mp3', 'own');
    final scanned = <String>[];
    await make(live, scan: (f) async => scanned.add(f.path)).apply(
      backupZip: zip,
      folderMap: {'/m': '/new/m', '/d/podcasts': '/new/pod/'},
      podcastsDir: '/new/pod',
      mode: MoveMode.merge,
    );
    expect(scanned, ['/new/m']);
    expect(
      (await live.select(live.folders).get()).map((f) => f.path),
      isNot(contains('/new/pod/')),
    );
    await live.close();
  });

  test('downloadLocation of the old device never travels: not in the backup, not in the staged settings, kept on Unisci', () async {
    SharedPreferences.setMockInitialValues({
      'downloadLocation': r'C:\Users\x\Music',
      'theme': 'oled',
    });
    final db = AppDatabase(NativeDatabase.memory());
    await addTrack(db, '/m/a.mp3', 'a');
    final zip = File(p.join(dir.path, 'd.zip'));
    await BackupService(
      db: db,
      prefs: await SharedPreferences.getInstance(),
      coversDir: Directory(p.join(dir.path, 'oc'))..createSync(),
      downloadsFile: File(p.join(dir.path, 'none.json')),
      deviceId: 'old',
    ).createBackup(zip.path);
    await db.close();
    final settings = ZipDecoder()
        .decodeBytes(zip.readAsBytesSync())
        .files
        .firstWhere((f) => f.name == 'settings.json');
    expect(
      String.fromCharCodes(settings.content as List<int>),
      isNot(contains('downloadLocation')),
      reason: 'device-bound since 190.1 (F-602): it never leaves the phone',
    );

    final live = AppDatabase(NativeDatabase.memory());
    await make(live).apply(
      backupZip: zip,
      folderMap: {'/m': '/n'},
      podcastsDir: '/p',
      mode: MoveMode.replace,
    );
    final staged = File(p.join(dir.path, 'restore', 'settings.json'))
        .readAsStringSync();
    expect(staged, isNot(contains('downloadLocation')));
    expect(staged, contains('theme'));

    SharedPreferences.setMockInitialValues({'downloadLocation': '/own/dl'});
    final prefs = await SharedPreferences.getInstance();
    await addTrack(live, '/own/o.mp3', 'own');
    await make(live, prefs: prefs).apply(
      backupZip: zip,
      folderMap: {'/m': '/n'},
      podcastsDir: '/p',
      mode: MoveMode.merge,
    );
    expect(prefs.getString('downloadLocation'), '/own/dl');
    expect(
      prefs.getString('theme'),
      'oled',
      reason: 'the other settings still merge',
    );
    await live.close();
  });
}
