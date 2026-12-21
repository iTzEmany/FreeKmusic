import 'dart:convert';
import 'dart:io';
import '../../support/temp_dir.dart';

import 'package:archive/archive_io.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/backup_merge.dart';
import 'package:codecore/data/repositories/backup_queries.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/playlist_sync_repository.dart';
import 'package:codecore/data/repositories/track_kinds.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:codecore/data/backup/user_data.dart';
import 'package:codecore/services/covers/cover_store.dart';
import 'package:codecore/services/online/catalog/cover_fetcher.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';

// D-524: a playlist saved from a page holds shadow rows (kind 2); they travel in the
// portable data as their stream key and come back as new shadow rows.
void main() {
  late Directory dir;
  setUp(() => dir = tempDir());

  Future<void> addLibrary(AppDatabase db, String title) => db.into(db.tracks).insert(
        TracksCompanion.insert(
            path: '/m/$title.mp3', title: title, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, artist: const Value('Band')),
      );

  Future<int> idOf(AppDatabase db, String title) async =>
      (await (db.select(db.tracks)..where((t) => t.title.equals(title))).getSingle()).id;

  /// Library a, c; the playlist is [a, shadow vvvvvvvvvv1, c, shadow vvvvvvvvvv2].
  Future<AppDatabase> source() async {
    final db = AppDatabase(NativeDatabase.memory());
    await addLibrary(db, 'a');
    await addLibrary(db, 'c');
    final streamRows = StreamRowRepository(db);
    final s1 = await streamRows.ensureStreamRow(const YtResult(
        id: 'vvvvvvvvvv1', title: 'Stream one', channel: 'Ch', duration: Duration(seconds: 90), artists: ['Art']));
    final s2 = await streamRows.ensureStreamRow(const YtResult(id: 'vvvvvvvvvv2', title: 'Stream two', channel: 'Ch', duration: null));
    final pl = PlaylistRepository(db);
    final id = await pl.create('Saved');
    await pl.addStreamTracks(id, [await idOf(db, 'a'), s1, await idOf(db, 'c'), s2]);
    return db;
  }

  Future<List<(int, String, String)>> playlist(AppDatabase db, String name) async {
    final id = (await (db.select(db.playlists)..where((x) => x.name.equals(name))).getSingle()).id;
    final rows = await PlaylistRepository(db).watchTracks(id).first;
    return [for (final t in rows) (t.kind, t.path, t.title)];
  }

  test('backup zip -> merge: same playlist, same order, shadow rows recreated', () async {
    final src = await source();
    addTearDown(src.close);
    SharedPreferences.setMockInitialValues({});
    final zip = File(p.join(dir.path, 'b.zip'));
    await BackupService(
      db: src,
      prefs: await SharedPreferences.getInstance(),
      coversDir: Directory(p.join(dir.path, 'covers')),
      downloadsFile: File(p.join(dir.path, 'none.json')),
      deviceId: 'dev',
    ).createBackup(zip.path);

    final here = AppDatabase(NativeDatabase.memory());
    addTearDown(here.close);
    await addLibrary(here, 'a');
    await addLibrary(here, 'c');
    final report = await mergeBackup(zip, here, Directory(p.join(dir.path, 'm-covers')));
    expect(report.playlistsCreated, 1);
    expect(report.playlistItemsSkipped, 0);
    expect(await playlist(here, 'Saved'), await playlist(src, 'Saved'));
    final row = (await StreamRowRepository(here).streamRow('youtube:vvvvvvvvvv1'))!;
    expect((row.kind, row.title, row.artist, row.durationMs), (kStreamKind, 'Stream one', 'Art', 90000));
  });

  test('merging the same backup twice does not copy the playlist or the shadow rows again', () async {
    final src = await source();
    addTearDown(src.close);
    final data = UserData.fromJson(jsonDecode(jsonEncode((await collectUserData(src)).toJson())) as Map<String, dynamic>);
    final here = AppDatabase(NativeDatabase.memory());
    addTearDown(here.close);
    await addLibrary(here, 'a');
    await addLibrary(here, 'c');
    final resolver = await PlaylistSyncRepository(here).resolver();
    await mergeUserData(here, data, resolver);
    await mergeUserData(here, data, resolver);
    expect(await here.select(here.playlists).get(), hasLength(1));
    expect(await (here.select(here.tracks)..where((t) => t.kind.equals(kStreamKind))).get(), hasLength(2));
    expect(await playlist(here, 'Saved'), hasLength(4));
  });

  test('a backup written before shadow rows in playlists still merges (their items were left out)', () async {
    final old = UserData.fromJson({
      'format': 1,
      'createdAt': 1,
      'tracks': [],
      'playlists': [
        {
          'name': 'Old',
          'createdAt': 1,
          'items': [
            {'folder': '/m', 'relPath': 'a.mp3', 'title': 'a', 'artist': 'Band'},
            {'folder': '/m', 'relPath': 'c.mp3', 'title': 'c', 'artist': 'Band'},
          ],
        },
      ],
    });
    final here = AppDatabase(NativeDatabase.memory());
    addTearDown(here.close);
    await addLibrary(here, 'a');
    await addLibrary(here, 'c');
    await mergeUserData(here, old, await PlaylistSyncRepository(here).resolver());
    expect((await playlist(here, 'Old')).map((r) => r.$3), ['a', 'c']);
  });

  test('a stream key that is not <source>:<id> is skipped and counted', () async {
    final data = UserData(createdAt: 1, playlists: [
      const PlaylistData(name: 'Bad', createdAt: 1, items: [TrackRef(title: 'x', streamKey: 'nocolon')]),
    ]);
    final here = AppDatabase(NativeDatabase.memory());
    addTearDown(here.close);
    final report = await mergeUserData(here, data, await PlaylistSyncRepository(here).resolver());
    expect(report.playlistItemsSkipped, 1);
    expect(await here.select(here.tracks).get(), isEmpty);
  });

  test('a key with an unknown source leaves no stray shadow row; an episode path is skipped', () async {
    final here = AppDatabase(NativeDatabase.memory());
    addTearDown(here.close);
    await StreamRowRepository(here).ensureStreamRow(YtResult(id: 'eeeeeeeeee1', title: 'Ep', channel: 'C', duration: Duration.zero));
    await here.customStatement("UPDATE tracks SET kind = 1 WHERE path = 'stream:youtube:eeeeeeeeee1'");
    final data = UserData(createdAt: 1, playlists: [
      const PlaylistData(name: 'X', createdAt: 1, uuid: 'u1', items: [
        TrackRef(title: 'x', streamKey: 'spotify:abc'),
        TrackRef(title: 'ep', streamKey: 'youtube:eeeeeeeeee1'),
      ]),
    ]);
    final report = await mergeUserData(here, data, await PlaylistSyncRepository(here).resolver());
    expect(report.playlistItemsSkipped, 2);
    expect([for (final t in await here.select(here.tracks).get()) t.path], ['stream:youtube:eeeeeeeeee1']);
  });

  test('an episode (kind 1) in a playlist travels as a path reference; on a device without it the entry is skipped and counted (D-546)', () async {
    final src = AppDatabase(NativeDatabase.memory());
    addTearDown(src.close);
    await addLibrary(src, 'a');
    final ep = await src.into(src.tracks).insert(TracksCompanion.insert(
        path: 'https://cdn.x/e1.mp3', title: 'Ep', albumKey: 'podcast|1', format: 'mp3', sizeBytes: 0, mtimeMs: 0, addedAt: 1, kind: const Value(kEpisodeKind)));
    final pl = PlaylistRepository(src);
    final id = await pl.create('Mixed');
    await pl.addTracks(id, [await idOf(src, 'a'), ep]);
    final data = UserData.fromJson(jsonDecode(jsonEncode((await collectUserData(src)).toJson())) as Map<String, dynamic>);
    expect(data.playlists.single.items, hasLength(2));

    final here = AppDatabase(NativeDatabase.memory());
    addTearDown(here.close);
    await addLibrary(here, 'a');
    final report = await mergeUserData(here, data, await PlaylistSyncRepository(here).resolver());
    expect(report.playlistItemsSkipped, 1);
    expect((await playlist(here, 'Mixed')).map((r) => r.$3), ['a']);
  });

  // D-607: a streamed track the user saved is library content and travels with its user data.
  group('saved stream rows (D-607)', () {
    Future<AppDatabase> savedSource() async {
      final db = AppDatabase(NativeDatabase.memory());
      final streamRows = StreamRowRepository(db);
      await streamRows.saveStream(const YtResult(
          id: 'vvvvvvvvvv1', title: 'Stream one', channel: 'Ch', duration: Duration(seconds: 90), artists: ['Art'], album: 'Alb', albumId: 'MPREb_x'));
      await streamRows.ensureStreamRow(const YtResult(id: 'vvvvvvvvvv2', title: 'Unsaved', channel: 'Ch', duration: null));
      await db.customStatement("UPDATE tracks SET is_favorite = 1, play_count = 4, last_played_at = 99, added_at = 1234 WHERE path = 'stream:youtube:vvvvvvvvvv1'");
      final pl = PlaylistRepository(db);
      final id = await pl.create('Mix');
      await pl.addStreamTracks(id, [(await streamRows.streamRow('youtube:vvvvvvvvvv1'))!.id]);
      return db;
    }

    UserData roundTrip(UserData d) =>
        UserData.fromJson(jsonDecode(jsonEncode(d.toJson())) as Map<String, dynamic>);

    test('an album browse id that is not a plain id is dropped when a backup is read', () {
      Map<String, dynamic> j(Object id) => {
            'ref': {'streamKey': 'youtube:vvvvvvvvvv1'},
            'albumBrowseId': id,
          };
      expect(TrackUserData.fromJson(j('MPREb_x-1')).albumBrowseId, 'MPREb_x-1');
      for (final bad in ['a/b', 'x y', '', 'a' * 65]) {
        expect(TrackUserData.fromJson(j(bad)).albumBrowseId, isNull, reason: bad);
      }
    });

    test('a stream thumbnail key in a backup stays a thumbnail (hasCover false); the real cover key is real', () async {
      final covers = Directory(p.join(dir.path, 'covers'))..createSync();
      final thumb = CoverFetcher.thumbKeyOf('stream|art|alb');
      final real = CoverStore.coverKeyFor('stream|art|alb');
      for (final k in [thumb, real]) {
        File(p.join(covers.path, '$k.jpg')).writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xE0, 0, 1, 2, 3]);
      }
      UserData one(String id, String key, {bool real = false}) => UserData.fromJson({
            'format': 1,
            'createdAt': 1,
            'tracks': [
              {'ref': {'streamKey': 'youtube:$id', 'title': 'T', 'artist': 'Art', 'album': 'Alb'}, 'saved': true, 'coverKey': key, 'coverSource': 0, if (real) 'hasCover': true},
            ],
          });
      final here = AppDatabase(NativeDatabase.memory());
      addTearDown(here.close);
      final resolver = await PlaylistSyncRepository(here).resolver();
      await mergeUserData(here, one('eeeeeeeeee1', thumb), resolver, coversDir: covers);
      await mergeUserData(here, one('eeeeeeeeee2', real, real: true), resolver, coversDir: covers);
      final a = (await StreamRowRepository(here).streamRow('youtube:eeeeeeeeee1'))!;
      final b = (await StreamRowRepository(here).streamRow('youtube:eeeeeeeeee2'))!;
      expect((a.coverKey, a.hasCover), (thumb, false));
      expect((b.coverKey, b.hasCover), (real, true));
    });

    test('restore on an empty DB keeps saved rows with favourite, plays and playlist; unsaved ones stay out', () async {
      final src = await savedSource();
      addTearDown(src.close);
      final data = roundTrip(await collectUserData(src));
      expect(data.tracks.map((t) => t.ref.streamKey), ['youtube:vvvvvvvvvv1']);
      final here = AppDatabase(NativeDatabase.memory());
      addTearDown(here.close);
      await mergeUserData(here, data, await PlaylistSyncRepository(here).resolver());
      final row = (await StreamRowRepository(here).streamRow('youtube:vvvvvvvvvv1'))!;
      expect((row.saved, row.isFavorite, row.playCount, row.lastPlayedAt), (true, true, 4, 99));
      expect((row.album, row.albumKey, row.addedAt), ('Alb', 'stream|art|alb', 1234));
      expect(row.albumBrowseId, 'MPREb_x');
      expect((await StreamRowRepository(here).streamRow('youtube:vvvvvvvvvv2')), isNull);
      expect(await playlist(here, 'Mix'), await playlist(src, 'Mix'));
      final saved = await (here.select(here.tracks)..where((t) => isLibraryRow(t))).get();
      expect(saved, hasLength(1));
    });

    test('a saved row edited by hand keeps the stream| album key; a malformed saved flag reads as false', () async {
      final data = UserData.fromJson({
        'format': 1,
        'createdAt': 1,
        'tracks': [
          {
            'ref': {'streamKey': 'youtube:eeeeeeeeee1', 'title': 'T'},
            'saved': true,
            'edit': {'title': 'T', 'artist': 'Art', 'album': 'Alb'},
          },
          {'ref': {'streamKey': 'youtube:eeeeeeeeee2', 'title': 'U'}, 'saved': 'yes'},
        ],
      });
      final here = AppDatabase(NativeDatabase.memory());
      addTearDown(here.close);
      await mergeUserData(here, data, await PlaylistSyncRepository(here).resolver());
      final eeeeeeeeee1 = (await StreamRowRepository(here).streamRow('youtube:eeeeeeeeee1'))!;
      expect((eeeeeeeeee1.saved, eeeeeeeeee1.albumKey), (true, 'stream|art|alb'));
      expect((await StreamRowRepository(here).streamRow('youtube:eeeeeeeeee2'))!.saved, false);
    });

    test('saved:true on a file ref does not abort the restore', () async {
      final data = UserData.fromJson({
        'format': 1,
        'createdAt': 1,
        'tracks': [
          {'ref': {'folder': '/m', 'relPath': 'a.mp3', 'title': 'a'}, 'saved': true, 'favorite': true},
        ],
      });
      final here = AppDatabase(NativeDatabase.memory());
      addTearDown(here.close);
      final folder = await here.into(here.folders).insert(FoldersCompanion.insert(path: '/m', addedAt: 1));
      await here.into(here.tracks).insert(TracksCompanion.insert(
          path: '/m/a.mp3', title: 'a', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, folderId: Value(folder)));
      final report = await mergeUserData(here, data, await PlaylistSyncRepository(here).resolver());
      expect(report.favoritesAdded, 1);
    });

    test('the manifest track count includes saved rows, not the unsaved ones', () async {
      final src = await savedSource();
      addTearDown(src.close);
      SharedPreferences.setMockInitialValues({});
      final zip = File(p.join(dir.path, 'c.zip'));
      await BackupService(
        db: src,
        prefs: await SharedPreferences.getInstance(),
        coversDir: Directory(p.join(dir.path, 'covers')),
        downloadsFile: File(p.join(dir.path, 'none.json')),
        deviceId: 'dev',
      ).createBackup(zip.path);
      final manifest = ZipDecoder().decodeBytes(zip.readAsBytesSync()).findFile('manifest.json')!;
      expect((jsonDecode(utf8.decode(manifest.content as List<int>)) as Map)['trackCount'], 1);
    });

    test('an old backup without the field restores its stream rows as not saved', () async {
      final old = UserData.fromJson({
        'format': 1,
        'createdAt': 1,
        'tracks': [
          {'ref': {'streamKey': 'youtube:vvvvvvvvvv1', 'title': 'Stream one'}, 'favorite': true},
        ],
      });
      final here = AppDatabase(NativeDatabase.memory());
      addTearDown(here.close);
      await mergeUserData(here, old, await PlaylistSyncRepository(here).resolver());
      final row = (await StreamRowRepository(here).streamRow('youtube:vvvvvvvvvv1'))!;
      expect((row.saved, row.isFavorite), (false, true));
    });
  });
}
