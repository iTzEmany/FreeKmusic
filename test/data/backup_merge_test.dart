import 'package:codecore/data/repositories/credits_repository.dart';
import 'package:codecore/core/online/credits.dart';
import 'package:codecore/data/db/app_database.dart';
import 'dart:convert';
import 'dart:io';

import 'package:codecore/data/repositories/backup_merge.dart';
import 'package:codecore/data/repositories/backup_queries.dart';
import 'package:codecore/data/repositories/artist_alias_repository.dart';
import 'package:codecore/data/repositories/artist_info_repository.dart';
import 'package:codecore/data/repositories/artist_country_repository.dart';
import 'package:codecore/data/repositories/favorite_collections_repository.dart';
import 'package:codecore/data/repositories/follow_repository.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/track_genre_repository.dart';
import 'package:codecore/data/repositories/playlist_sync_repository.dart';
import 'package:codecore/data/repositories/sync_tombstone_repository.dart';
import 'package:codecore/data/repositories/release_repository.dart';
import 'package:codecore/services/online/catalog/ytm_artist_parser.dart';
import 'package:codecore/services/releases/release_checker.dart';
import 'package:codecore/data/backup/user_data.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/temp_dir.dart';

TrackRef ref(String name) => TrackRef(title: name, relPath: '$name.mp3', artist: 'Art', durationMs: 60000);

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final folder = await db.into(db.folders).insert(FoldersCompanion.insert(path: '/music', addedAt: 1));
    for (final n in ['a', 'b', 'c']) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/music/$n.mp3', title: n, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
          artist: const Value('Art'), durationMs: const Value(60000), folderId: Value(folder)));
    }
  });
  tearDown(() => db.close());

  Future<MergeReport> merge(UserData d) async =>
      mergeUserData(db, d, await PlaylistSyncRepository(db).resolver());

  Future<Track> track(String t) => (db.select(db.tracks)..where((r) => r.title.equals(t))).getSingle();

  test('a favourite is added, plays keep the max and the latest date, lyrics fill only empty fields', () async {
    await (db.update(db.tracks)..where((r) => r.title.equals('b'))).write(const TracksCompanion(
        playCount: Value(9), lastPlayedAt: Value(500), lyricsPlain: Value('mine')));
    final r = await merge(UserData(createdAt: 1, tracks: [
      TrackUserData(ref: ref('a'), favorite: true, playCount: 4, lastPlayedAt: 100, lyricsPlain: 'theirs', curiosities: 'fun'),
      TrackUserData(ref: ref('b'), playCount: 3, lastPlayedAt: 900, lyricsPlain: 'theirs'),
    ]));
    expect(r.recognized, 2);
    expect(r.favoritesAdded, 1);
    final a = await track('a');
    expect(a.isFavorite, isTrue);
    expect((a.playCount, a.lastPlayedAt, a.lyricsPlain, a.curiosities), (4, 100, 'theirs', 'fun'));
    final b = await track('b');
    expect((b.playCount, b.lastPlayedAt, b.lyricsPlain), (9, 900, 'mine'));
  });

  test('a transliteration comes only with the same text: another synced text brings none', () async {
    await (db.update(db.tracks)..where((r) => r.title.equals('a'))).write(
        const TracksCompanion(lyricsSynced: Value('[00:01.00]local')));
    await (db.update(db.tracks)..where((r) => r.title.equals('b'))).write(
        const TracksCompanion(lyricsSynced: Value('[00:01.00]same')));
    final r = await merge(UserData(createdAt: 1, tracks: [
      TrackUserData(ref: ref('a'), lyricsSynced: '[00:01.00]theirs', romanization: 'ra'),
      TrackUserData(ref: ref('b'), lyricsSynced: '[00:01.00]same', romanization: 'rb'),
      TrackUserData(ref: ref('c'), lyricsSynced: '[00:01.00]filled', romanization: 'rc'),
    ]));
    expect(r.romanizations, {(await track('b')).id: 'rb', (await track('c')).id: 'rc'});
    expect(r.handWritten, isEmpty, reason: 'only what the backup marks');
  });

  test('the hand-written mark comes only with the same text', () async {
    await (db.update(db.tracks)..where((r) => r.title.equals('a'))).write(
        const TracksCompanion(lyricsPlain: Value('local')));
    final r = await merge(UserData(createdAt: 1, tracks: [
      TrackUserData(ref: ref('a'), lyricsPlain: 'theirs', handWritten: true),
      TrackUserData(ref: ref('b'), lyricsPlain: 'filled', handWritten: true),
      TrackUserData(ref: ref('c'), lyricsPlain: 'plain'),
    ]));
    expect(r.handWritten, {(await track('b')).id});
    final back = TrackUserData.fromJson(
        TrackUserData(ref: ref('b'), handWritten: true).toJson());
    expect(back.handWritten, isTrue);
    expect(TrackUserData(ref: ref('b')).toJson().containsKey('handWritten'), isFalse);
  });

  test('a hand cover is taken only when its file is there; old backups leave covers alone', () async {
    final covers = tempDir('bm');
    File('${covers.path}/manual_a.jpg').writeAsBytesSync([1]);
    final r = await mergeUserData(
        db,
        UserData(createdAt: 1, tracks: [
          TrackUserData(ref: ref('a'), coverSource: 2, coverKey: 'manual_a'),
          TrackUserData(ref: ref('b'), coverSource: 1, coverKey: 'manual_gone'),
          TrackUserData(ref: ref('c'), favorite: true),
        ]),
        await PlaylistSyncRepository(db).resolver(),
        coversDir: covers);
    expect(r.recognized, 3);
    expect(((await track('a')).coverSource, (await track('a')).coverKey), (2, 'manual_a'));
    expect((await track('a')).hasCover, isTrue);
    expect((await track('b')).hasCover, isFalse);
    expect(((await track('b')).coverSource, (await track('b')).coverKey), (0, null));
    expect(((await track('c')).coverSource, (await track('c')).coverKey), (0, null));
  });

  test('an automatic cover is linked to a local track without one (webp too); a local cover never changes', () async {
    final covers = tempDir('bm');
    for (final f in ['auto_a.webp', 'auto_b.jpg', 'auto_c.jpg']) {
      File('${covers.path}/$f').writeAsBytesSync([1]);
    }
    await (db.update(db.tracks)..where((r) => r.title.equals('c')))
        .write(const TracksCompanion(coverKey: Value('mine'), hasCover: Value(true)));
    await mergeUserData(
        db,
        UserData(createdAt: 1, tracks: [
          TrackUserData(ref: ref('a'), coverKey: 'auto_a'),
          TrackUserData(ref: ref('b'), coverKey: 'auto_gone'),
          TrackUserData(ref: ref('c'), coverKey: 'auto_c'),
        ]),
        await PlaylistSyncRepository(db).resolver(),
        coversDir: covers);
    expect(((await track('a')).coverKey, (await track('a')).hasCover), ('auto_a', true));
    expect(((await track('b')).coverKey, (await track('b')).hasCover), (null, false));
    expect((await track('c')).coverKey, 'mine');
  });

  test('merging twice leaves playlists (renamed ones too), radios, followed artists unchanged', () async {
    final id = await db.into(db.playlists).insert(PlaylistsCompanion.insert(name: 'Mix', createdAt: 1));
    await db.into(db.playlistTracks).insert(PlaylistTracksCompanion.insert(playlistId: id, trackId: 1, position: 0));
    final d = UserData(createdAt: 1, playlists: [
      PlaylistData(name: 'Mix', uuid: 'u-9', createdAt: 5, items: [ref('b')]),
      PlaylistData(name: 'Mix', createdAt: 5, items: [ref('c')]),
    ], radios: const [
      RadioData(stationId: 'r1', name: 'R', streamUrl: 'http://x'),
    ], followedArtists: const [
      FollowedArtistData(ytmId: 'y1', name: 'Y'),
    ]);
    Future<List<int>> counts() async => [
          (await db.select(db.playlists).get()).length,
          (await db.select(db.playlistTracks).get()).length,
          (await db.select(db.radioStations).get()).length,
          (await db.select(db.followedArtists).get()).length,
        ];
    await merge(d);
    final first = await counts();
    expect(first, [3, 3, 1, 1]);
    await merge(d);
    expect(await counts(), first);
  });

  test('a playlist with a blank name arrives as «Senza nome» (F-714)', () async {
    await merge(UserData(createdAt: 1, playlists: [PlaylistData(name: '  ', createdAt: 5, items: [ref('a')])]));
    expect((await db.select(db.playlists).get()).single.name, 'Senza nome');
  });

  group('hand cover safety', () {
    final badKeys = ['../escape', '..', 'a/b'];

    Future<MergeReport> mergeCovers(Directory covers, List<TrackUserData> tracks) async =>
        mergeUserData(db, UserData(createdAt: 1, tracks: tracks),
            await PlaylistSyncRepository(db).resolver(), coversDir: covers);

    test('hostile coverKeys are ignored even when a file exists', () async {
      final covers = tempDir('bm');
      final escape = File('${covers.parent.path}/escape.jpg')..writeAsBytesSync([1]);
      addTearDown(() {
        if (escape.existsSync()) escape.deleteSync();
      });
      File('${covers.path}/a').createSync();
      File('${covers.path}/a.jpg').writeAsBytesSync([1]);
      await mergeCovers(covers, [
        for (final (i, k) in badKeys.indexed) TrackUserData(ref: ref(['a', 'b', 'c'][i]), coverSource: 1, coverKey: k),
      ]);
      for (final n in ['a', 'b', 'c']) {
        expect(((await track(n)).coverSource, (await track(n)).coverKey), (0, null), reason: n);
      }
    });

    test('coverSource 0 with a coverKey fills a track without cover', () async {
      final covers = tempDir('bm');
      File('${covers.path}/k.jpg').writeAsBytesSync([1]);
      await mergeCovers(covers, [TrackUserData(ref: ref('a'), coverKey: 'k')]);
      final a = await track('a');
      expect((a.coverSource, a.coverKey, a.hasCover), (0, 'k', true));
    });

    test('backup album pick does not split a locally picked album', () async {
      final covers = tempDir('bm');
      File('${covers.path}/theirs.jpg').writeAsBytesSync([1]);
      await (db.update(db.tracks)).write(const TracksCompanion(
          coverSource: Value(1), coverKey: Value('mine'), hasCover: Value(true)));
      await mergeCovers(covers, [TrackUserData(ref: ref('a'), coverSource: 1, coverKey: 'theirs')]);
      expect({for (final n in ['a', 'b', 'c']) (await track(n)).coverKey}, {'mine'});
    });

    test('a backup edit that moves an album-pick row to another album leaves the old pick behind', () async {
      await (db.update(db.tracks)).write(const TracksCompanion(
          coverSource: Value(1), coverKey: Value('mine'), hasCover: Value(true)));
      await merge(UserData(createdAt: 1, tracks: [
        TrackUserData(ref: ref('a'), edit: const TrackEditData(title: 'a', artist: 'Art', album: 'Other')),
      ]));
      final a = await track('a');
      expect((a.coverSource, a.coverKey), (0, null));
      expect((await track('b')).coverKey, 'mine');
    });
  });

  test('a hand edit applies to an untouched track but never over a local edit', () async {
    await (db.update(db.tracks)..where((r) => r.title.equals('c'))).write(
        const TracksCompanion(userEdited: Value(true), genre: Value('Local')));
    await merge(UserData(createdAt: 1, tracks: [
      TrackUserData(ref: ref('a'), edit: const TrackEditData(title: 'A!', artist: 'New', album: 'Alb', genre: 'Pop')),
      TrackUserData(ref: ref('c'), edit: const TrackEditData(title: 'C!', genre: 'Theirs')),
    ]));
    final a = await (db.select(db.tracks)..where((r) => r.path.equals('/music/a.mp3'))).getSingle();
    expect((a.title, a.artist, a.album, a.genre, a.userEdited), ('A!', 'New', 'Alb', 'Pop', true));
    final c = await track('c');
    expect((c.title, c.genre), ('c', 'Local'));
  });

  test('a playlist with a free name is created, an existing name becomes «(ripristinata)»; missing items are counted', () async {
    final id = await db.into(db.playlists).insert(PlaylistsCompanion.insert(name: 'Mix', createdAt: 1));
    await db.into(db.playlistTracks).insert(PlaylistTracksCompanion.insert(playlistId: id, trackId: 1, position: 0));
    final r = await merge(UserData(createdAt: 1, playlists: [
      PlaylistData(name: 'Mix', createdAt: 5, items: [ref('c'), ref('zzz'), ref('a'), ref('c')]),
      const PlaylistData(name: 'Nuova', createdAt: 6),
    ]));
    expect(r.playlistsCreated, 2);
    expect(r.playlistItemsSkipped, 1);
    final names = [for (final p in await db.select(db.playlists).get()) p.name];
    expect(names, unorderedEquals(['Mix', 'Mix (ripristinata)', 'Nuova']));
    final restored = await (db.select(db.playlists)..where((p) => p.name.equals('Mix (ripristinata)'))).getSingle();
    final items = await (db.select(db.playlistTracks)..where((t) => t.playlistId.equals(restored.id))).get();
    expect((items..sort((a, b) => a.position.compareTo(b.position))).map((i) => i.trackId), [3, 1]);
    // The original playlist is untouched.
    expect((await (db.select(db.playlistTracks)..where((t) => t.playlistId.equals(id))).get()), hasLength(1));
    expect(restored.uuid, isNot((await (db.select(db.playlists)..where((p) => p.id.equals(id))).getSingle()).uuid));
  });

  test('merging a playlist already here (same uuid) appends only the missing tracks, no copy', () async {
    final id = await db.into(db.playlists).insert(PlaylistsCompanion.insert(name: 'Mix', createdAt: 1));
    final uuid = (await (db.select(db.playlists)..where((p) => p.id.equals(id))).getSingle()).uuid;
    await db.into(db.playlistTracks).insert(PlaylistTracksCompanion.insert(playlistId: id, trackId: 1, position: 0));
    final r = await merge(UserData(createdAt: 1, playlists: [
      PlaylistData(name: 'Renamed', uuid: uuid, createdAt: 1, items: [ref('a'), ref('b')]),
    ]));
    expect(r.playlistsCreated, 0);
    expect(await db.select(db.playlists).get(), hasLength(1));
    final items = await (db.select(db.playlistTracks)..orderBy([(t) => OrderingTerm.asc(t.position)])).get();
    expect(items.map((i) => i.trackId), [1, 2]);
  });

  test('without a uuid, same name and same tracks is the same playlist; merging twice never doubles', () async {
    final id = await db.into(db.playlists).insert(PlaylistsCompanion.insert(name: 'Mix', createdAt: 1));
    await db.into(db.playlistTracks).insert(PlaylistTracksCompanion.insert(playlistId: id, trackId: 1, position: 0));
    final d = UserData(createdAt: 1, playlists: [PlaylistData(name: 'Mix', createdAt: 1, items: [ref('a')])]);
    await merge(d);
    await merge(d);
    expect(await db.select(db.playlists).get(), hasLength(1));
    expect(await db.select(db.playlistTracks).get(), hasLength(1));
  });

  test('a new playlist keeps the backup uuid, so a second merge does not copy it', () async {
    final d = UserData(createdAt: 1, playlists: [
      PlaylistData(name: 'Nuova', uuid: 'u-1', createdAt: 1, items: [ref('a')]),
    ]);
    await merge(d);
    await merge(d);
    final all = await db.select(db.playlists).get();
    expect(all.map((p) => (p.name, p.uuid)), [('Nuova', 'u-1')]);
    expect(await db.select(db.playlistTracks).get(), hasLength(1));
  });

  test('the exclusion from the statistics follows the newer date, a re-admit included; no date is older than any (D-1077)', () async {
    Future<void> local(String n, bool v, int? at) => (db.update(db.tracks)..where((r) => r.title.equals(n)))
        .write(TracksCompanion(excludeFromStats: Value(v), excludeFromStatsAt: Value(at)));
    await local('a', true, 100); // backup re-admits later: wins
    await local('b', false, 300); // backup excludes earlier: loses
    await local('c', false, null); // never dated here: a bare exclusion fills it
    await merge(UserData(createdAt: 1, tracks: [
      TrackUserData(ref: ref('a'), excludeFromStatsAt: 200),
      TrackUserData(ref: ref('b'), excludeFromStats: true, excludeFromStatsAt: 200),
      TrackUserData(ref: ref('c'), excludeFromStats: true),
    ]));
    expect(((await track('a')).excludeFromStats, (await track('a')).excludeFromStatsAt), (false, 200));
    expect(((await track('b')).excludeFromStats, (await track('b')).excludeFromStatsAt), (false, 300));
    expect(((await track('c')).excludeFromStats, (await track('c')).excludeFromStatsAt), (true, null));
    // A v29 backup (no flag, no date) changes nothing; merging twice is quiet.
    await merge(UserData(createdAt: 1, tracks: [TrackUserData(ref: ref('c'))]));
    expect((await track('c')).excludeFromStats, isTrue);
  });

  test('the exclusion from the statistics: the same date with different flags ends excluded (D-1077)', () async {
    await (db.update(db.tracks)..where((r) => r.title.equals('a')))
        .write(const TracksCompanion(excludeFromStats: Value(false), excludeFromStatsAt: Value(100)));
    await merge(UserData(createdAt: 1, tracks: [TrackUserData(ref: ref('a'), excludeFromStats: true, excludeFromStatsAt: 100)]));
    expect((await track('a')).excludeFromStats, isTrue);
  });

  test('the trim follows the newer date, a removal included; ties, invalid points and a missing key change nothing', () async {
    Future<void> local(String n, int? s, int? e, int? at) => (db.update(db.tracks)..where((r) => r.title.equals(n)))
        .write(TracksCompanion(trimStartMs: Value(s), trimEndMs: Value(e), trimUpdatedAt: Value(at)));
    final folder = (await db.select(db.folders).getSingle()).id;
    for (final n in ['d', 'e']) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/music/$n.mp3', title: n, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
          artist: const Value('Art'), durationMs: const Value(60000), folderId: Value(folder)));
    }
    await local('a', 1000, 50000, 100); // backup newer: replaces
    await local('b', 1000, 50000, 300); // backup older: loses
    await local('c', 1000, 50000, 100); // backup removes later: wins
    await local('d', 1000, 50000, 100); // tie: keeps
    await local('e', null, null, null); // never trimmed: invalid points skipped
    await merge(UserData(createdAt: 1, tracks: [
      TrackUserData(ref: ref('a'), trim: const TrackTrimData(startMs: 5000, updatedAt: 200)),
      TrackUserData(ref: ref('b'), trim: const TrackTrimData(startMs: 5000, updatedAt: 200)),
      TrackUserData(ref: ref('c'), trim: const TrackTrimData(updatedAt: 200)),
      TrackUserData(ref: ref('d'), trim: const TrackTrimData(startMs: 5000, updatedAt: 100)),
      TrackUserData(ref: ref('e'), trim: const TrackTrimData(startMs: 58000, updatedAt: 200)),
    ]));
    Future<(int?, int?, int?)> tr(String n) async {
      final t = await track(n);
      return (t.trimStartMs, t.trimEndMs, t.trimUpdatedAt);
    }

    expect(await tr('a'), (5000, null, 200));
    expect(await tr('b'), (1000, 50000, 300));
    expect(await tr('c'), (null, null, 200));
    expect(await tr('d'), (1000, 50000, 100));
    expect(await tr('e'), (null, null, null));
    await merge(UserData(createdAt: 1, tracks: [TrackUserData(ref: ref('a'), favorite: true)]));
    expect(await tr('a'), (5000, null, 200));
  });

  test('a backup trim that is garbage is dropped whole, never a removal; a non-map trim keeps the track entry', () async {
    await (db.update(db.tracks)..where((r) => r.title.equals('a')))
        .write(const TracksCompanion(trimStartMs: Value(1000), trimEndMs: Value(50000), trimUpdatedAt: Value(100)));
    final d = UserData.fromJson({
      'format': 1,
      'tracks': [
        {'ref': ref('a').toJson(), 'trim': {'startMs': '35000', 'endMs': 'x', 'updatedAt': 5000}},
        {'ref': ref('b').toJson(), 'trim': {'startMs': 5000, 'endMs': 'x', 'updatedAt': 5000}}, // one valid, one garbage
        {'ref': ref('c').toJson(), 'trim': 'junk', 'favorite': true},
      ],
    });
    expect([for (final t in d.tracks) t.trim], [null, null, null]);
    expect(d.tracks.last.favorite, isTrue, reason: 'the entry survives a non-map trim');
    await merge(d);
    final a = await track('a');
    expect((a.trimStartMs, a.trimEndMs, a.trimUpdatedAt), (1000, 50000, 100));
    expect((await track('b')).trimStartMs, isNull);
  });

  test('backup trim: an episode is refused, a file of another length is skipped, an undated one only fills, an undated removal is nothing', () async {
    await (db.update(db.tracks)..where((r) => r.title.equals('a'))).write(const TracksCompanion(kind: Value(1)));
    await (db.update(db.tracks)..where((r) => r.title.equals('c')))
        .write(const TracksCompanion(trimStartMs: Value(1000), trimUpdatedAt: Value(9)));
    TrackRef longer(String n) => TrackRef(title: n, relPath: '$n.mp3', artist: 'Art', durationMs: 90000);
    await merge(UserData(createdAt: 1, tracks: [
      TrackUserData(ref: ref('a'), trim: const TrackTrimData(startMs: 5000, updatedAt: 200)),
      TrackUserData(ref: longer('b'), trim: const TrackTrimData(startMs: 5000, updatedAt: 200)),
      TrackUserData(ref: ref('c'), trim: const TrackTrimData(startMs: 5000, updatedAt: 0)), // undated: older than a dated one
    ]));
    expect((await track('a')).trimStartMs, isNull);
    expect((await track('b')).trimStartMs, isNull);
    expect((await track('c')).trimStartMs, 1000);
    await merge(UserData(createdAt: 1, tracks: [TrackUserData(ref: ref('b'), trim: const TrackTrimData(startMs: 5000, updatedAt: 0))]));
    expect(((await track('b')).trimStartMs, (await track('b')).trimUpdatedAt), (5000, 0), reason: 'fills a never-trimmed track');
    await merge(UserData(createdAt: 1, tracks: [TrackUserData(ref: ref('a'), trim: const TrackTrimData(updatedAt: 0))]));
    expect((await track('a')).trimUpdatedAt, isNull, reason: '{} on a never-trimmed track is nothing');
  });

  test('trim round-trips through collectUserData and JSON; a backup without the key reads as no trim', () async {
    await (db.update(db.tracks)..where((r) => r.title.equals('a')))
        .write(const TracksCompanion(trimStartMs: Value(2000), trimEndMs: Value(40000), trimUpdatedAt: Value(77)));
    await (db.update(db.tracks)..where((r) => r.title.equals('b'))).write(const TracksCompanion(trimUpdatedAt: Value(88)));
    final d = await collectUserData(db);
    final back = UserData.fromJson(jsonDecode(jsonEncode(d.toJson())) as Map<String, dynamic>);
    final byTitle = {for (final t in back.tracks) t.ref.title: t.trim};
    expect((byTitle['a']!.startMs, byTitle['a']!.endMs, byTitle['a']!.updatedAt), (2000, 40000, 77));
    expect((byTitle['b']!.startMs, byTitle['b']!.endMs, byTitle['b']!.updatedAt), (null, null, 88));
    expect(TrackUserData.fromJson({'ref': ref('a').toJson(), 'favorite': true}).trim, isNull);
    expect(const TrackUserData(ref: TrackRef(title: 't', relPath: 't', durationMs: 1)).toJson().containsKey('trim'), isFalse);
  });

  test('a track the library lacks is listed as not found, and nothing is deleted', () async {
    final before = (await db.select(db.tracks).get()).length;
    final r = await merge(UserData(createdAt: 1, tracks: [
      TrackUserData(ref: ref('ghost'), favorite: true),
      TrackUserData(ref: ref('a')),
    ]));
    expect(r.notFound.map((t) => t.title), ['ghost']);
    expect((await db.select(db.tracks).get()).length, before);
  });

  test('a local track the library lacks is not created and its title is reported', () async {
    final r = await merge(UserData(createdAt: 1, tracks: [TrackUserData(ref: ref('ghost'), favorite: true)]));
    expect(r.notFound.map((t) => (t.title, t.artist)), [('ghost', ref('ghost').artist)]);
    expect(await (db.select(db.tracks)..where((t) => t.title.equals('ghost'))).get(), isEmpty);
  });

  test('local tracks missing only from a playlist are reported, once each', () async {
    final r = await merge(UserData(createdAt: 1, playlists: [
      PlaylistData(name: 'P', createdAt: 1, items: [ref('g1'), ref('g2')]),
    ]));
    expect(r.notFound.map((t) => t.title), ['g1', 'g2']);
    expect(r.playlistItemsSkipped, 2);
  });

  test('a missing track with neither title nor artist is not listed', () async {
    final r = await merge(UserData(createdAt: 1, tracks: [
      TrackUserData(ref: const TrackRef(title: ' ', relPath: '', artist: ''), favorite: true),
    ]));
    expect(r.notFound, isEmpty);
  });

  test('a missing track with no title or artist but a path is listed by its file name', () async {
    final r = await merge(UserData(createdAt: 1, tracks: [
      TrackUserData(ref: const TrackRef(title: '', relPath: 'Sub/song one.mp3'), favorite: true),
    ]));
    expect(r.notFound.map((t) => t.title), ['song one']);
  });

  test('a track missing from both tracks and a playlist is one entry', () async {
    final r = await merge(UserData(createdAt: 1, tracks: [
      TrackUserData(ref: ref('ghost'), favorite: true),
    ], playlists: [
      PlaylistData(name: 'P', createdAt: 1, items: [ref('ghost')]),
    ]));
    expect(r.notFound, hasLength(1));
  });

  test('a playlist already here keeps its tracks and their order', () async {
    final id = await db.into(db.playlists).insert(PlaylistsCompanion.insert(name: 'Mix', createdAt: 1));
    final uuid = (await (db.select(db.playlists)..where((p) => p.id.equals(id))).getSingle()).uuid;
    for (final (pos, t) in [(0, 3), (1, 1)]) {
      await db.into(db.playlistTracks).insert(PlaylistTracksCompanion.insert(playlistId: id, trackId: t, position: pos));
    }
    await merge(UserData(createdAt: 1, playlists: [
      PlaylistData(name: 'Mix', uuid: uuid, createdAt: 1, items: [ref('a'), ref('c')]),
    ]));
    final items = await (db.select(db.playlistTracks)..orderBy([(t) => OrderingTerm.asc(t.position)])).get();
    expect(items.map((i) => i.trackId), [3, 1]);
  });

  group('saved radio stations', () {
    RadioData radio(String id, String name, {String url = 'http://s'}) =>
        RadioData(stationId: id, name: name, streamUrl: '$url/$id', tags: 'pop,rock', bitrate: 128, hls: id == 'b');

    Future<List<SavedRadio>> saved() => (db.select(db.radioStations)
          ..orderBy([(r) => OrderingTerm.asc(r.position)]))
        .get();

    test('export, JSON, merge into an empty database: same stations in the same order', () async {
      for (final (i, id) in ['c', 'a', 'b'].indexed) {
        await db.into(db.radioStations).insert(RadioStationsCompanion.insert(
            stationId: id, name: 'N$id', streamUrl: 'http://s/$id', position: i,
            tags: const Value('pop,rock'), hls: Value(id == 'b'), lastPlayedAt: const Value(7)));
      }
      final exported = await collectUserData(db);
      final json = jsonDecode(jsonEncode(exported.toJson())) as Map<String, dynamic>;
      final restored = UserData.fromJson(json);
      expect([for (final r in restored.radios) r.stationId], ['c', 'a', 'b']);

      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      final other = AppDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      final r = await mergeUserData(other, restored, await PlaylistSyncRepository(other).resolver());
      expect(r.radiosAdded, 3);
      final rows = await (other.select(other.radioStations)..orderBy([(x) => OrderingTerm.asc(x.position)])).get();
      expect([for (final x in rows) (x.stationId, x.name, x.streamUrl, x.tags, x.hls, x.lastPlayedAt)], [
        ('c', 'Nc', 'http://s/c', 'pop,rock', false, 7),
        ('a', 'Na', 'http://s/a', 'pop,rock', false, 7),
        ('b', 'Nb', 'http://s/b', 'pop,rock', true, 7),
      ]);
    });

    test('merging twice adds nothing; a station already here is untouched; new ones go last', () async {
      await db.into(db.radioStations).insert(RadioStationsCompanion.insert(
          stationId: 'a', name: 'Mine', streamUrl: 'http://mine/a', position: 0));
      final data = UserData(createdAt: 1, radios: [radio('b', 'B'), radio('a', 'Theirs'), radio('c', 'C')]);
      expect((await merge(data)).radiosAdded, 2);
      expect((await merge(data)).radiosAdded, 0);
      final rows = await saved();
      expect([for (final r in rows) (r.stationId, r.name)], [('a', 'Mine'), ('b', 'B'), ('c', 'C')]);
    });

    test('a hand-typed address is recognised by its URL even under another id', () async {
      await db.into(db.radioStations).insert(RadioStationsCompanion.insert(
          stationId: 'manual:1', name: 'Mine', streamUrl: 'http://s/manual:2', position: 0));
      final r = await merge(UserData(createdAt: 1, radios: [radio('manual:2', 'Same address')]));
      expect(r.radiosAdded, 0);
      expect(await saved(), hasLength(1));
    });

    test('a user_data.json without radios still reads, and writes none', () {
      final old = UserData.fromJson({'format': 1, 'createdAt': 5, 'tracks': [], 'playlists': []});
      expect(old.radios, isEmpty);
      expect(old.toJson().containsKey('radios'), isFalse);
    });
  });

  group('followed artists', () {
    Future<List<FollowedArtist>> saved() =>
        (db.select(db.followedArtists)..orderBy([(a) => OrderingTerm.asc(a.ytmId)])).get();

    test('export, JSON, merge into an empty database: same artists, flags and origin', () async {
      await db.into(db.followedArtists).insert(FollowedArtistsCompanion.insert(
          ytmId: 'UC1', name: 'One', thumbUrl: const Value('http://t/1'), muted: const Value(true)));
      await db.into(db.followedArtists).insert(FollowedArtistsCompanion.insert(
          ytmId: 'UC2', name: 'Two', origin: const Value(1), excluded: const Value(true),
          lastCheckedAt: const Value(5)));
      final json = jsonDecode(jsonEncode((await collectUserData(db)).toJson())) as Map<String, dynamic>;

      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      final other = AppDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      final r = await mergeUserData(
          other, UserData.fromJson(json), await PlaylistSyncRepository(other).resolver());
      expect(r.followedArtistsAdded, 2);
      final rows = await (other.select(other.followedArtists)..orderBy([(a) => OrderingTerm.asc(a.ytmId)])).get();
      expect([for (final a in rows) (a.ytmId, a.name, a.thumbUrl, a.origin, a.excluded, a.muted, a.lastCheckedAt)], [
        ('UC1', 'One', 'http://t/1', 0, false, true, null),
        ('UC2', 'Two', null, 1, true, false, null),
      ]);
    });

    test('merging by id: no duplicates, local rows stay, a hand follow wins over automatic/excluded', () async {
      await db.into(db.followedArtists).insert(FollowedArtistsCompanion.insert(
          ytmId: 'UC1', name: 'Mine', muted: const Value(true)));
      await db.into(db.followedArtists).insert(FollowedArtistsCompanion.insert(
          ytmId: 'UC2', name: 'Auto', origin: const Value(1), excluded: const Value(true)));
      final data = UserData(createdAt: 1, followedArtists: const [
        FollowedArtistData(ytmId: 'UC1', name: 'Theirs'),
        FollowedArtistData(ytmId: 'UC2', name: 'Theirs2'),
        FollowedArtistData(ytmId: 'UC3', name: 'New'),
        FollowedArtistData(ytmId: 'UC3', name: 'New again'),
      ]);
      expect((await merge(data)).followedArtistsAdded, 1);
      expect((await merge(data)).followedArtistsAdded, 0);
      final rows = await saved();
      expect([for (final a in rows) (a.ytmId, a.name, a.origin, a.excluded, a.muted)], [
        ('UC1', 'Mine', 0, false, true),
        ('UC2', 'Auto', 0, false, false),
        ('UC3', 'New', 0, false, false),
      ]);
    });

    test('an old backup without followedArtists reads as empty and writes none', () {
      final old = UserData.fromJson({'format': 1, 'createdAt': 5, 'tracks': [], 'playlists': []});
      expect(old.followedArtists, isEmpty);
      expect(old.toJson().containsKey('followedArtists'), isFalse);
    });

    test('after a merge the first round stores the releases as seen: nothing new', () async {
      await merge(UserData(createdAt: 1, followedArtists: const [
        FollowedArtistData(ytmId: 'UC1', name: 'One'),
      ]));
      final page = parseArtistPage(
          jsonDecode(File('test/fixtures/innertube/ytm_artist_releases.json').readAsStringSync()) as Map, 'UC1');
      final out = await ReleaseChecker((_) async => page, FollowRepository(db), ReleaseRepository(db),
          now: () => DateTime(2026, 10, 22), wait: (_) async {}).run();
      expect(out.checked, 1);
      expect(out.fresh, isEmpty);
    });
  });

  test('credits and details come back from a backup, and never replace the ones a track has', () async {
    final repo = CreditsRepository(db);
    final a = (await track('a')).id, b = (await track('b')).id;
    TrackCreditsCompanion c(int id, String n) =>
        TrackCreditsCompanion.insert(trackId: id, name: n, nameKey: n, role: 'composer', source: 'deezer');
    await repo.save(a, [c(a, 'Ann')], TrackEnrichCompanion(trackId: Value(a), details: const Value('{"label":"L"}')));
    final data = await collectUserData(db);
    expect(data.tracks.single.credits.single.name, 'Ann');
    await repo.saveCredits(b, [c(b, 'Mine')]);
    await db.customStatement('DELETE FROM track_credits WHERE track_id = $a');
    await db.customStatement('DELETE FROM track_enrich WHERE track_id = $a');
    await merge(data);
    expect((await repo.creditsOf(a)).map((x) => x.name), ['Ann']);
    expect((await repo.portableOf(a)).details!.label, 'L');
    await merge(UserData(createdAt: 1, tracks: [
      TrackUserData(ref: ref('b'), credits: [TrackCredit('Other', 'guitar', 'deezer')]),
    ]));
    expect((await repo.creditsOf(b)).map((x) => x.name), ['Mine']);
  });

  group('genres and artist countries (D-390)', () {
    Future<List<String>> genresOf(String title) async =>
        TrackGenreRepository(db).of((await track(title)).id);

    test('the backup genres go to the matching tracks by ref; a track that has some keeps them', () async {
      await TrackGenreRepository(db).replace((await track('b')).id, ['Jazz']);
      await merge(UserData(createdAt: 1, tracks: [
        TrackUserData(ref: ref('c'), genres: const ['Rock', 'Pop']),
        TrackUserData(ref: ref('b'), genres: const ['Metal']),
        TrackUserData(ref: ref('gone'), genres: const ['Folk']),
      ]));
      expect(await genresOf('c'), ['Rock', 'Pop']);
      expect(await genresOf('b'), ['Jazz']);
      expect(await db.select(db.trackGenres).get(), hasLength(3));
    });

    test('a hand edit applied here sets the genres from its text', () async {
      await merge(UserData(createdAt: 1, tracks: [
        TrackUserData(ref: ref('a'), edit: const TrackEditData(title: 'a', genre: 'Blues; Soul'), genres: const ['Blues', 'Soul']),
      ]));
      expect(await genresOf('a'), ['Blues', 'Soul']);
    });

    test('a hand edit with the backup list starting at the same genre keeps the whole list', () async {
      await merge(UserData(createdAt: 1, tracks: [
        TrackUserData(ref: ref('a'), edit: const TrackEditData(title: 'x', genre: 'Rock'), genres: const ['rock', 'Pop']),
      ]));
      expect(await genresOf('x'), ['rock', 'Pop']);
    });

    test('the genres survive collect -> json -> merge into another library', () async {
      final a = await track('a');
      await TrackGenreRepository(db).replace(a.id, ['Rock', 'Pop']);
      await (db.update(db.tracks)..where((r) => r.id.equals(a.id))).write(const TracksCompanion(isFavorite: Value(true)));
      final data = UserData.fromJson(jsonDecode(jsonEncode((await collectUserData(db)).toJson())) as Map<String, dynamic>);
      await (db.delete(db.trackGenres)).go();
      await merge(data);
      expect(await genresOf('a'), ['Rock', 'Pop']);
    });

    test('a backup without the new fields merges as before', () async {
      final data = UserData.fromJson({'format': 1, 'createdAt': 1, 'tracks': [{'ref': ref('a').toJson(), 'favorite': true}]});
      expect((await merge(data)).favoritesAdded, 1);
      expect(await db.select(db.trackGenres).get(), isEmpty);
      expect(await db.select(db.artistCountries).get(), isEmpty);
    });

    test('artist countries: new keys are added, the more recent check wins, an older one never replaces', () async {
      final repo = ArtistCountryRepository(db);
      await repo.upsert('queen', country: 'GB', source: 'musicbrainz', checkedAtMs: 100);
      await repo.upsert('abba', country: 'SE', source: 'wikidata', checkedAtMs: 100);
      await merge(UserData(createdAt: 1, artistCountries: const [
        ArtistCountryData(artistKey: 'queen', country: 'US', source: 'wikidata', checkedAt: 50),
        ArtistCountryData(artistKey: 'abba', country: null, source: null, checkedAt: 200),
        ArtistCountryData(artistKey: 'zz', country: null, source: null, checkedAt: 5),
        ArtistCountryData(artistKey: 'bjork', country: 'is', source: 'musicbrainz', checkedAt: 10),
      ]));
      final all = {for (final c in await db.select(db.artistCountries).get()) c.artistKey: c};
      expect(all['queen']!.country, 'GB');
      expect((all['abba']!.country, all['abba']!.checkedAt), ('SE', 100), reason: 'a newer «not found» never erases a country');
      expect(all['zz']!.country, isNull);
      expect(all['bjork']!.country, 'IS');
    });

    test('artist countries: a country that is not two letters counts as «not found»', () async {
      await merge(UserData(createdAt: 1, artistCountries: const [
        ArtistCountryData(artistKey: 'a', country: '', source: 'x', checkedAt: 1),
        ArtistCountryData(artistKey: 'b', country: 'ita', source: 'x', checkedAt: 1),
        ArtistCountryData(artistKey: 'c', country: '3', source: 'x', checkedAt: 1),
      ]));
      final all = await db.select(db.artistCountries).get();
      expect(all, hasLength(3));
      expect(all.map((c) => c.country), everyElement(isNull));
    });

    test('artist countries: a found one beats a newer «not found», in both directions', () async {
      final repo = ArtistCountryRepository(db);
      await repo.upsert('x', checkedAtMs: 100);
      await repo.upsert('y', country: 'FR', checkedAtMs: 50);
      await merge(UserData(createdAt: 1, artistCountries: const [
        ArtistCountryData(artistKey: 'x', country: 'GB', source: 'musicbrainz', checkedAt: 50),
        ArtistCountryData(artistKey: 'y', country: null, source: null, checkedAt: 200),
      ]));
      final all = {for (final c in await db.select(db.artistCountries).get()) c.artistKey: c.country};
      expect(all, {'x': 'GB', 'y': 'FR'});
    });
  });

  group('artist aliases and not-same pairs (D-402, D-414)', () {
    test('they survive collect -> json -> merge into another library', () async {
      final repo = ArtistAliasRepository(db);
      await repo.merge('A', 'B');
      await repo.markNotSame('X', 'Y');
      final data = UserData.fromJson(jsonDecode(jsonEncode((await collectUserData(db)).toJson())) as Map<String, dynamic>);
      await db.delete(db.artistAliases).go();
      await db.delete(db.artistNotSame).go();
      await merge(data);
      expect(await repo.groupOf('A'), ['A', 'B']);
      expect(await repo.isNotSame('Y', 'X'), isTrue);
    });

    test('an alias of the backup resolves to the local main; one already an alias here keeps the local choice', () async {
      final repo = ArtistAliasRepository(db);
      await repo.merge('M', 'A');
      await repo.merge('Q', 'B');
      await merge(const UserData(createdAt: 1, artistAliases: [
        ArtistAliasData(aliasId: 'C', mainId: 'A'),
        ArtistAliasData(aliasId: 'B', mainId: 'M'),
        ArtistAliasData(aliasId: 'D', mainId: 'D'),
        ArtistAliasData(aliasId: 'E', mainId: ''),
      ], artistNotSame: [
        ['M', 'C'],
        ['M', 'Z'],
        ['', 'Y'],
        ['\uFF21', '\u{1F600}'],
      ]));
      expect(await repo.groupOf('M'), ['M', 'A', 'C']);
      expect(await repo.groupOf('B'), ['Q', 'B']);
      expect(await repo.isNotSame('M', 'C'), isFalse, reason: 'same group here');
      expect(await repo.isNotSame('Z', 'M'), isTrue);
      expect(await repo.groupOf('D'), ['D']);
      expect(await repo.groupOf('E'), ['E']);
      expect(await repo.isNotSame('', 'Y'), isFalse);
      expect(await repo.isNotSame('\u{1F600}', '\uFF21'), isTrue);
    });

    test('the local choice wins: a different pair, or a profile already in a group, blocks the backup alias', () async {
      final repo = ArtistAliasRepository(db);
      await repo.markNotSame('A', 'B');
      await repo.merge('M', 'N');
      await merge(const UserData(createdAt: 1, artistAliases: [
        ArtistAliasData(aliasId: 'B', mainId: 'A'),
        ArtistAliasData(aliasId: 'M', mainId: 'Z'),
        ArtistAliasData(aliasId: 'Z', mainId: 'N'),
      ]));
      expect(await repo.isNotSame('A', 'B'), isTrue);
      expect(await repo.groupOf('B'), ['B']);
      expect(await repo.groupOf('Z'), ['M', 'N', 'Z']);
    });

    test('createdAt travels with the alias, so the group order and the next main survive; bad ids are dropped', () async {
      final repo = ArtistAliasRepository(db);
      await merge(UserData.fromJson({'format': 1, 'createdAt': 1, 'artistAliases': [
        {'aliasId': 'C', 'mainId': 'A', 'createdAt': 20},
        {'aliasId': 'B', 'mainId': 'A', 'createdAt': 10},
        {'aliasId': 5, 'mainId': 'A'},
        'junk',
      ]}));
      expect(await repo.groupOf('A'), ['A', 'B', 'C']);
      final back = (await collectUserData(db)).artistAliases.map((a) => a.createdAt).toSet();
      expect(back, {10, 20});
    });

    test('a backup without them merges as before', () async {
      await merge(UserData.fromJson({'format': 1, 'createdAt': 1}));
      expect(await db.select(db.artistAliases).get(), isEmpty);
      expect(await db.select(db.artistNotSame).get(), isEmpty);
    });
  });

  test('an artist image whose file is missing from the backup is skipped', () async {
    final covers = tempDir('artimg2');
    final d = UserData.fromJson({'format': 1, 'createdAt': 1, 'artistImages': [
      {'artistKey': 'queen', 'coverKey': 'absent'},
    ]});
    await mergeUserData(db, d, await PlaylistSyncRepository(db).resolver(), coversDir: covers);
    expect(await ArtistInfoRepository(db).images(), isEmpty);
  });

  test('an artist image travels in user data and is merged only for an artist with none, twice with the same result', () async {
    final covers = tempDir('artimg');
    for (final k in ['theirs', 'mine']) {
      File('${covers.path}/$k.jpg').writeAsBytesSync([1]);
    }
    final repo = ArtistInfoRepository(db);
    await repo.setImage('queen', 'theirs');
    await repo.setImage('abba', 'mine');
    final d = UserData.fromJson(jsonDecode(jsonEncode((await collectUserData(db)).toJson())) as Map<String, dynamic>);
    expect({for (final a in d.artistImages) a.artistKey: a.coverKey}, {'queen': 'theirs', 'abba': 'mine'});

    await repo.clearImage('queen');
    await repo.setImage('abba', 'other');
    for (var i = 0; i < 2; i++) {
      await mergeUserData(db, d, await PlaylistSyncRepository(db).resolver(), coversDir: covers);
    }
    expect(await repo.images(), {'queen': 'theirs', 'abba': 'other'});
  });

  group('favourite albums and playlists (v23)', () {
    test('they survive collect -> json -> merge, without duplicates; a playlist missing here is skipped', () async {
      final pl = await PlaylistRepository(db).create('Mix');
      final uuid = (await PlaylistRepository(db).uuidOf(pl))!;
      final repo = FavoriteCollectionsRepository(db);
      await repo.add('album', 'k1');
      await repo.add('album', 'k2');
      await repo.add('playlist', uuid);
      await repo.add('podcast', 'https://a/feed'); // travels with the backup (270.13)
      final data = UserData.fromJson(jsonDecode(jsonEncode((await collectUserData(db)).toJson())) as Map<String, dynamic>);
      expect(data.favoriteCollections, hasLength(4));
      await merge(data);
      await merge(data);
      expect((await db.select(db.favoriteCollections).get()).map((r) => '${r.kind}:${r.key}').toSet(),
          {'album:k1', 'album:k2', 'playlist:$uuid', 'podcast:https://a/feed'});
      await db.delete(db.playlists).go();
      await db.delete(db.favoriteCollections).go();
      // The playlist travels with the backup: it comes back under its uuid, so its favourite does too.
      await merge(data);
      expect(await db.select(db.favoriteCollections).get(), hasLength(4));
      await db.delete(db.favoriteCollections).go();
      await merge(UserData(createdAt: 1, favoriteCollections: [
        const FavoriteCollectionData(kind: 'album', key: 'k1'),
        const FavoriteCollectionData(kind: 'playlist', key: 'not-here'),
      ]));
      expect((await db.select(db.favoriteCollections).get()).map((r) => r.key), ['k1']);
      await merge(UserData(createdAt: 1, favoriteCollections: [const FavoriteCollectionData(kind: 'album', key: 'stream|k1')]));
      expect((await db.select(db.favoriteCollections).get()).map((r) => r.key), ['k1']);
    });

    test('a backup without the field reads and merges; a bad entry is dropped', () async {
      expect(UserData.fromJson({'format': 1, 'createdAt': 1}).favoriteCollections, isEmpty);
      final d = UserData.fromJson({
        'format': 1,
        'favoriteCollections': [
          {'kind': 'album', 'key': 'k'},
          {'kind': 'x', 'key': 'k'},
          {'kind': 'album'},
          5,
        ],
      });
      expect(d.favoriteCollections.map((f) => f.key), ['k']);
      await merge(d);
      expect(await db.select(db.favoriteCollections).get(), hasLength(1));
    });

    test('addedAt of the wrong type: the entry stays, without a date; the right one round-trips in order', () async {
      final d = UserData.fromJson({
        'format': 1,
        'favoriteCollections': [
          {'kind': 'album', 'key': 'k', 'addedAt': 'soon'},
          {'kind': 'album', 'key': 'nan', 'addedAt': double.nan},
        ],
      });
      expect(d.favoriteCollections.map((f) => (f.key, f.addedAt)), [('k', null), ('nan', null)]);
      final repo = FavoriteCollectionsRepository(db);
      await repo.add('album', 'old', addedAt: 10);
      await repo.add('album', 'new', addedAt: 20);
      final back = UserData.fromJson(jsonDecode(jsonEncode((await collectUserData(db)).toJson())) as Map<String, dynamic>);
      await db.delete(db.favoriteCollections).go();
      await merge(back);
      expect(await repo.watch('album').first, ['new', 'old']);
    });

    test('an empty key is dropped and a tie on addedAt is ordered by key', () async {
      await merge(UserData(createdAt: 1, favoriteCollections: [
        const FavoriteCollectionData(kind: 'album', key: 'stream|'),
        const FavoriteCollectionData(kind: 'album', key: 'b', addedAt: 5),
        const FavoriteCollectionData(kind: 'album', key: 'a', addedAt: 5),
      ]));
      expect(await FavoriteCollectionsRepository(db).watch('album').first, ['a', 'b']);
    });
  });

  test('a local favourite the backup does not have is kept, and a local track outside the backup is untouched', () async {
    // characterization: merge only adds; an unfavourite in the backup never removes a favourite here.
    await (db.update(db.tracks)..where((r) => r.title.equals('a'))).write(const TracksCompanion(isFavorite: Value(true)));
    await (db.update(db.tracks)..where((r) => r.title.equals('c'))).write(const TracksCompanion(isFavorite: Value(true)));
    final before = await track('b');
    final r = await merge(UserData(createdAt: 1, tracks: [TrackUserData(ref: ref('a'), favorite: false)]));
    expect(r.favoritesAdded, 0);
    expect((await track('a')).isFavorite, isTrue);
    expect((await track('c')).isFavorite, isTrue);
    expect(await track('b'), before);
    expect(await db.select(db.tracks).get(), hasLength(3));
  });

  test('a saved stream track here stays saved when the backup says not saved', () async {
    // characterization: saved only goes up in a merge.
    const key = 'youtube:abcdefghijk';
    final tr = TrackRef(title: 'S', artist: 'Art', streamKey: key);
    await merge(UserData(createdAt: 1, tracks: [TrackUserData(ref: tr, saved: true)]));
    expect(await (db.select(db.tracks)..where((r) => r.title.equals('S'))).map((r) => r.saved).getSingle(), isTrue);
    await merge(UserData(createdAt: 1, tracks: [TrackUserData(ref: tr, saved: false)]));
    expect(await (db.select(db.tracks)..where((r) => r.title.equals('S'))).map((r) => r.saved).getSingle(), isTrue);
  });

  test('a playlist or a favourite album only here survives a merge of a backup without them', () async {
    final pl = await PlaylistRepository(db).create('Mine');
    await PlaylistRepository(db).addTracks(pl, [(await track('a')).id]);
    await FavoriteCollectionsRepository(db).add('album', 'k1');
    await merge(UserData(createdAt: 1, favoriteCollections: [const FavoriteCollectionData(kind: 'album', key: 'k2')]));
    expect((await db.select(db.playlists).get()).map((p) => p.name), ['Mine']);
    expect(await db.select(db.playlistTracks).get(), hasLength(1));
    expect((await db.select(db.favoriteCollections).get()).map((r) => r.key).toSet(), {'k1', 'k2'});
  });

  test('a merge is a decision of the user: a stream removed here before comes back with the backup\'s date, out of «recent»', () async {
    const key = 'youtube:abcdefghijk';
    final tr = TrackRef(title: 'S', artist: 'Art', streamKey: key);
    await SyncTombstoneRepository(db).record('savedStream', key, at: 1000);
    final r = await merge(
      UserData(
        createdAt: 1,
        tracks: [TrackUserData(ref: tr, saved: true, addedAt: 900)],
      ),
    );
    final t = await track('S');
    expect((t.saved, t.addedAt), (true, 900));
    expect(r.recognized, 1);
    expect(
      await SyncTombstoneRepository(db).deletedAt('savedStream', key),
      isNull,
    );
  });

  test('a stream removed here from a clock ahead of this one is discarded: no shadow row is made, none is counted', () async {
    const key = 'youtube:abcdefghijk';
    await SyncTombstoneRepository(db).record(
      'savedStream',
      key,
      at: DateTime.now().millisecondsSinceEpoch + 3600000,
    );
    final r = await merge(
      UserData(
        createdAt: 1,
        tracks: [
          TrackUserData(
            ref: TrackRef(title: 'S', artist: 'Art', streamKey: key),
            saved: true,
            addedAt: 900,
            favorite: true,
          ),
        ],
      ),
    );
    expect(
      await (db.select(db.tracks)..where((t) => t.title.equals('S'))).get(),
      isEmpty,
    );
    expect((r.recognized, r.favoritesAdded), (0, 0));
  });

  test('the heart of a backup comes back after the user removed it (a merge is a gesture of the user), dated and without tombstone', () async {
    const key = 'youtube:abcdefghijk';
    await SyncTombstoneRepository(db).record('favoriteStream', key, at: 1000);
    await merge(
      UserData(
        createdAt: 1,
        tracks: [
          TrackUserData(
            ref: TrackRef(title: 'H', artist: 'Art', streamKey: key),
            favorite: true,
          ),
        ],
      ),
    );
    final t = await track('H');
    expect(t.isFavorite, isTrue);
    expect(t.favoritedAt, isNotNull);
    expect(
      await SyncTombstoneRepository(db).deletedAt('favoriteStream', key),
      isNull,
    );
  });
}
