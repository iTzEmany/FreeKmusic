import 'dart:io';

import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/offline_repository.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/data/repositories/radio_repository.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/audio/media_browse_tree.dart';

import 'package:codecore/core/online/yt_types.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

void main() {
  late AppDatabase db;
  late MediaBrowseTree tree;
  late PlaylistRepository playlists;
  late TrackRepository tracks;
  late StreamRowRepository streamRows;
  late TrackWriteRepository trackWrites;
  late RadioRepository radios;

  Future<void> seed(int n, {String album = 'k1', String prefix = 'T', bool fav = false}) =>
      trackWrites.upsertBatch([
        for (var i = 0; i < n; i++)
          TracksCompanion.insert(
            path: '/m/$prefix$i.mp3', title: '$prefix$i', albumKey: album, format: 'mp3',
            sizeBytes: 1, mtimeMs: 1, addedAt: 1000 + i,
            artist: const Value('Art'), album: Value('Album $album'),
            durationMs: const Value(60000), trackNumber: Value(i + 1),
            isFavorite: Value(fav),
          ),
      ]);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    tracks = TrackRepository(db);
    streamRows = StreamRowRepository(db);
    trackWrites = TrackWriteRepository(db);
    playlists = PlaylistRepository(db);
    radios = RadioRepository(db);
    tree = MediaBrowseTree(
      DbBrowseSource(tracks, LibraryQueries(db), playlists, radios),
      coverUri: (k) => Uri.file('/covers/$k'),
    );
  });
  tearDown(() => db.close());

  test('the root has eight folders (nine with radios), none playable', () async {
    final root = await tree.children('root');
    expect(root.map((i) => i.id),
        ['fav', 'playlists', 'albums', 'top', 'recent', 'podcast', 'daylist', 'offline']);
    expect(root.every((i) => i.playable == false), isTrue);
  });

  test('a playlist lists its tracks in playlist order, as playable items of that folder', () async {
    await seed(3);
    final ids = [for (final p in ['T2', 'T0', 'T1']) (await tracks.idForPath('/m/$p.mp3'))!];
    final list = await playlists.create('Road');
    await playlists.addTracks(list, ids);

    final folders = await tree.children('playlists');
    expect(folders.single.id, 'playlist:$list');
    expect(folders.single.title, 'Road');
    final items = await tree.children('playlist:$list');
    expect(items.map((i) => i.title), ['T2', 'T0', 'T1']);
    expect(items.every((i) => i.playable == true), isTrue);
    expect(items.first.id, 'track:${ids.first}@playlist:$list');
  });

  test('a playlist with a streamed row counts and lists it too (D-674)', () async {
    await seed(2);
    final ids = [for (final p in ['T0', 'T1']) (await tracks.idForPath('/m/$p.mp3'))!];
    final shadow = await streamRows.ensureStreamRow(YtResult(id: 'v1', title: 'S', channel: 'Ch', duration: Duration.zero));
    final list = await playlists.create('Road');
    await playlists.addStreamTracks(list, [ids[0], shadow, ids[1]]);

    expect((await tree.children('playlists')).single.artist, '3');
    final items = await tree.children('playlist:$list');
    expect(items.map((i) => i.title), ['T0', 'S', 'T1']);
    expect(items.every((i) => i.playable == true), isTrue);
  });

  test('choosing a track of an album queues the album from that track', () async {
    await seed(4, album: 'alb');
    final albums = await tree.children('albums');
    expect(albums.single.id, 'album:alb');
    final items = await tree.children('album:alb');
    expect(items.map((i) => i.title), ['T0', 'T1', 'T2', 'T3']);

    final r = (await tree.resolve(items[2].id))!;
    expect(r.ids, [for (final i in items) MediaBrowseTree.parseTrackId(i.id)!.id]);
    expect(r.index, 2);
  });

  test('favourites, recent and most played are folders of tracks', () async {
    await seed(2, prefix: 'F', fav: true);
    await seed(2, prefix: 'N', album: 'k2');
    expect((await tree.children('fav')).map((i) => i.title), ['F0', 'F1']);
    expect((await tree.children('recent')).first.title, anyOf('N1', 'F1'), reason: 'newest first');
    expect(await tree.children('top'), isEmpty, reason: 'nothing played yet');
  });

  test('lists stop at 200 entries and the queue is the same 200', () async {
    await seed(230);
    final items = await tree.children('recent');
    expect(items, hasLength(kBrowseLimit));
    final r = (await tree.resolve(items.last.id))!;
    expect(r.ids, hasLength(kBrowseLimit));
    expect(r.index, kBrowseLimit - 1);
  });

  test('unknown ids give nothing; a track gone from its folder plays alone', () async {
    await seed(2);
    expect(await tree.children('nope'), isEmpty);
    expect(await tree.children('playlist:abc'), isEmpty);
    expect(await tree.resolve('root'), isNull);
    expect(await tree.resolve('track:x@fav'), isNull);
    final id = (await tracks.idForPath('/m/T0.mp3'))!;
    final r = (await tree.resolve('track:$id@fav'))!; // T0 is not a favourite
    expect(r.ids, [id]);
    expect(r.index, 0);
  });

  test('item() finds folders and tracks; search is capped and needs text', () async {
    await seed(3);
    expect((await tree.item('fav'))!.title, 'Preferiti');
    expect(await tree.item('wat'), isNull);
    final id = (await tracks.idForPath('/m/T1.mp3'))!;
    final it = (await tree.item('track:$id@recent'))!;
    expect(it.title, 'T1');
    expect(it.duration, const Duration(minutes: 1));

    expect(await tree.search('  '), isEmpty);
    final found = await tree.search('T1');
    expect(found.map((i) => i.title), ['T1']);
    final r = (await tree.resolve(found.single.id))!;
    expect(r.ids, [id]);
  });

  test('the root list uses the labels set after the tree was built', () async {
    tree.labels = BrowseLabels.forLanguage('de');
    final titles = (await tree.children(MediaBrowseTree.root)).map((i) => i.title);
    expect(titles, containsAll(['Favoriten', 'Meistgespielt']));
    expect(titles, isNot(contains('Preferiti')));
  });

  test('labels follow the language', () {
    expect(BrowseLabels.forLanguage('en').favorites, 'Favorites');
    expect(BrowseLabels.forLanguage('de').top, 'Meistgespielt');
    expect(BrowseLabels.forLanguage('xx').favorites, 'Preferiti');
  });

  RadioStation station(String id) =>
      RadioStation(id: id, name: 'Radio $id', streamUrl: 'http://s/$id', tags: const ['pop']);

  test('the Radio folder shows only with saved stations, which list in the saved order', () async {
    expect((await tree.children('root')).map((i) => i.id), isNot(contains('radio')));
    for (final id in ['a', 'b', 'c']) {
      await radios.save(station(id));
    }
    await radios.reorder(['c', 'a', 'b']);
    final root = await tree.children('root');
    expect(root.last.id, 'radio');
    expect(root.last.playable, isFalse);
    final items = await tree.children('radio');
    expect(items.map((i) => i.id), ['radio:c', 'radio:a', 'radio:b']);
    expect(items.every((i) => i.playable == true), isTrue);
    expect((await tree.item('radio:a'))!.title, 'Radio a');
    expect(await tree.item('radio:zzz'), isNull);
    // Guard of fase 267: what plays is the same list, in the same order.
    expect((await tree.resolveRadio('radio:a'))!.stations.map((s) => s.id), ['c', 'a', 'b']);
  });

  test('choosing a station resolves to the saved list from it; track ids are not radios', () async {
    await radios.save(station('a'));
    await radios.save(station('manual:m'));
    await radios.save(station('c'));
    final r = (await tree.resolveRadio('radio:manual:m'))!;
    expect(r.stations.map((s) => s.id), ['a', 'manual:m', 'c']);
    expect(r.index, 1);
    expect(await tree.resolveRadio('radio:gone'), isNull);
    expect(await tree.resolveRadio('track:1@fav'), isNull);
    expect(await tree.resolve('radio:a'), isNull);
  });

  test('the Radio label is localized', () {
    expect(BrowseLabels.forLanguage('pt').radio, 'Rádio');
    expect(BrowseLabels.forLanguage('it').radio, 'Radio');
  });

  test('Podcast, Daylist and Offline list their tracks as playable items of their own folder', () async {
    await seed(3);
    final ids = [for (final n in ['T0', 'T1', 'T2']) (await tracks.idForPath('/m/$n.mp3'))!];
    // Podcast: two downloaded episodes (kind 1 rows with a file path), newest first.
    final pod = await db.into(db.podcasts).insert(
        PodcastsCompanion.insert(feedUrl: 'http://f', title: 'Show', addedAt: 1));
    final ep = <int>[];
    for (var i = 0; i < 2; i++) {
      final t = await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/p/e$i.mp3', title: 'Ep$i', albumKey: 'pk', format: 'mp3', sizeBytes: 1,
          mtimeMs: 1, addedAt: 1, kind: const Value(1)));
      ep.add(t);
      await db.into(db.podcastEpisodes).insert(PodcastEpisodesCompanion.insert(
          podcastId: pod, guid: 'g$i', title: 'Ep$i', audioUrl: 'http://a/$i.mp3',
          publishedAt: Value(100 + i), trackId: Value(t)));
    }
    // Offline: a streamed row whose file is kept.
    await streamRows.upsertStreamRow('youtube:v1',
        YtResult(id: 'v1', title: 'Streamed', channel: 'C', duration: const Duration(minutes: 3)), File('${Directory.systemTemp.path}/x'));
    await OfflineRepository(db).upsert('youtube:v1', fileName: 'x', bytes: 1, source: 0);
    final full = MediaBrowseTree(DbBrowseSource(tracks, LibraryQueries(db), playlists, radios,
        PodcastRepository(db), OfflineRepository(db), () async => [ids[2], 999, ids[0]], StreamRowRepository(db)));

    // streamRows left out: it defaults to the same database, so the Offline folder is not silently empty.
    final defaulted = MediaBrowseTree(DbBrowseSource(tracks, LibraryQueries(db), playlists, radios,
        PodcastRepository(db), OfflineRepository(db), () async => const []));
    expect((await defaulted.children('offline')).map((i) => i.title), ['Streamed']);

    expect((await full.children('podcast')).map((i) => i.title), ['Ep1', 'Ep0']);
    expect((await full.children('daylist')).map((i) => i.title), ['T2', 'T0'], reason: 'a gone id is skipped, order kept');
    final off = await full.children('offline');
    expect(off.map((i) => i.title), ['Streamed']);
    expect(off.single.id, endsWith('@offline'));
    expect((await full.resolve(off.single.id))!.ids, hasLength(1));
    expect((await full.item('daylist'))!.title, 'Daylist');
    // Without the sources (the older constructor) the folders are simply empty.
    expect(await tree.children('podcast'), isEmpty);
    expect(await tree.children('daylist'), isEmpty);
    expect(await tree.children('offline'), isEmpty);
  });

  test('the new folders respect kBrowseLimit and skip missing tracks and keys without a row', () async {
    await seed(kBrowseLimit + 5);
    final all = await tracks.watchTracks(sort: SortSpec.title).first;
    final ids = [for (final t in all) t.id];
    await trackWrites.markMissing({all.first.path}, true);
    // Podcast: more episodes than the limit, the first one missing.
    final pod = await db.into(db.podcasts).insert(
        PodcastsCompanion.insert(feedUrl: 'http://f', title: 'Show', addedAt: 1));
    for (var i = 0; i < kBrowseLimit + 3; i++) {
      final t = await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/p/e$i.mp3', title: 'Ep$i', albumKey: 'pk', format: 'mp3', sizeBytes: 1,
          mtimeMs: 1, addedAt: 1, kind: const Value(1), missing: Value(i == 0)));
      await db.into(db.podcastEpisodes).insert(PodcastEpisodesCompanion.insert(
          podcastId: pod, guid: 'g$i', title: 'Ep$i', audioUrl: 'http://a/$i.mp3',
          publishedAt: Value(1000 - i), trackId: Value(t)));
    }
    // Offline: more rows than the limit, plus a key with no stream row.
    final offline = OfflineRepository(db);
    for (var i = 0; i < kBrowseLimit + 3; i++) {
      await streamRows.upsertStreamRow('youtube:v$i',
          YtResult(id: 'v$i', title: 'S$i', channel: 'C', duration: const Duration(minutes: 1)),
          File('${Directory.systemTemp.path}/x'));
      await offline.upsert('youtube:v$i', fileName: 'x', bytes: 1, source: 0);
    }
    await offline.upsert('youtube:ghost', fileName: 'x', bytes: 1, source: 0);
    final full = MediaBrowseTree(DbBrowseSource(tracks, LibraryQueries(db), playlists, radios,
        PodcastRepository(db), offline, () async => ids, StreamRowRepository(db)));

    expect(await full.children('daylist'), hasLength(kBrowseLimit));
    expect((await full.children('daylist')).map((i) => i.title), isNot(contains(all.first.title)),
        reason: 'the missing track is skipped');
    final pods = await full.children('podcast');
    expect(pods, hasLength(kBrowseLimit));
    expect(pods.map((i) => i.title), isNot(contains('Ep0')));
    final off = await full.children('offline');
    expect(off, hasLength(kBrowseLimit));
    expect(off.map((i) => i.title), isNot(contains('ghost')));
  });
}
