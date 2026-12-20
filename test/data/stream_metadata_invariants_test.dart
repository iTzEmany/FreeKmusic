import 'dart:async';
import 'dart:io';

import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/credits_repository.dart';
import 'package:codecore/data/repositories/light_tracks.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/sync/track_meta.dart';
import 'package:codecore/data/repositories/cover_rows_repository.dart';
import 'package:codecore/services/covers/cover_store.dart';
import 'package:codecore/services/net/web_client.dart';
import 'package:codecore/services/online/catalog/cover_fetcher.dart';
import 'package:codecore/services/online/catalog/itunes_client.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/temp_dir.dart';

YtResult _r(String id, {String? thumb = 'https://i.ytimg.com/vi/x/hq.jpg', String album = 'Dark Side'}) => YtResult(
      id: id, title: 'Time $id', channel: 'Pink Floyd', artists: const ['Pink Floyd'], album: album,
      albumId: 'MPREb_1', duration: const Duration(seconds: 413), thumbnailUrl: thumb,
    );

class _Web implements WebClient {
  final urls = <String>[];
  @override
  Future<List<int>?> getBytes(String url, {int maxBytes = 0, CancelToken? cancel}) async {
    urls.add(url);
    return [0xFF, 0xD8, 0xFF, 0xE0, 0, 0x10, 1, 2, 3, ...List.filled(100, 0)];
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

void main() {
  late AppDatabase db;
  late StreamRowRepository repo;
  late List<String> asked;
  late StreamCoverFetch fetch;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    asked = [];
    fetch = (u, now) async {
      asked.add(u);
      final k = await now();
      return k == null ? null : (key: 'ck-$k', real: false);
    };
    repo = StreamRowRepository(db)..coverFetch = (u, now) => fetch(u, now);
  });

  Future<Track> row(String id) async => (await db.select(db.tracks).get()).firstWhere((t) => t.path.endsWith(id));

  test('offline invariants: what a saved stream keeps on the device, and what is left to the enrichment', () async {
    final file = File(p.join(tempDir().path, 'codecore.sqlite'));
    var disk = AppDatabase(NativeDatabase(file));
    final saver = StreamRowRepository(disk)..coverFetch = (u, now) async => (key: 'ck-${await now()}', real: false);
    final id = (await saver.saveStream(_r('aaaaaaaaaaa')))!;
    await saver.coverDownloadsDone;
    await disk.close();

    disk = AppDatabase(NativeDatabase(file)); // reopened, no network
    addTearDown(disk.close);
    final t = (await lightSelect(disk, disk.select(disk.tracks)).get()).single;
    final portable = await CreditsRepository(disk).portableOf(id);
    final meta = TrackMeta.fromTrack(t, credits: portable.credits, details: portable.details);

    // Guaranteed offline.
    expect((meta.title, meta.artist, meta.album), ('Time aaaaaaaaaaa', 'Pink Floyd', 'Dark Side'));
    expect((t.durationMs, t.albumBrowseId, t.kind, t.saved), (413000, 'MPREb_1', 2, true));
    // A thumbnail: something to show, no real cover yet (the enrichment still asks for it).
    expect((t.hasCover, t.coverKey), (false, 'ck-stream|pink floyd|dark side'));
    // Left to the enrichment (columns exist, empty until it runs).
    expect([meta.year, meta.genre, meta.trackNumber, meta.discNumber, meta.isrc, meta.albumArtist, meta.enrichStatus].every((v) => v == null || v == 0), isTrue);
    expect([meta.credits, meta.lyricsPlain, meta.curiosities], [isEmpty, isNull, isNull]);
  });

  test('no thumbnailUrl or an empty one: nothing is asked, the save works', () async {
    for (final (n, u) in [('bbbbbbbbbbb', null), ('ccccccccccc', '')]) {
      expect(await repo.saveStream(_r(n, thumb: u)), isNotNull);
    }
    await repo.coverDownloadsDone;
    expect(asked, isEmpty);
  });

  test('an error or a missing network: the save stands, the row stays bare, nothing escapes', () async {
    fetch = (u, now) => throw const SocketException('offline');
    final id = await repo.saveStream(_r('eeeeeeeeeee'));
    await repo.coverDownloadsDone;
    final t = await row('eeeeeeeeeee');
    expect((t.id, t.saved, t.hasCover, t.coverKey), (id, true, false, null));
    fetch = (u, now) async => null; // the source has no file
    await repo.saveStream(_r('eeeeeeeeeee'));
    await repo.coverDownloadsDone;
    expect((await row('eeeeeeeeeee')).coverKey, isNull);
  });

  test('the save does not wait for the download', () async {
    final gate = Completer<void>();
    fetch = (u, now) async {
      await now();
      await gate.future;
      await now();
      return (key: 'ck', real: false);
    };
    expect(await repo.saveStream(_r('fffffffffff')), isNotNull); // returns while the download is pending
    expect((await row('fffffffffff')).coverKey, isNull);
    gate.complete();
    await repo.coverDownloadsDone;
    expect((await row('fffffffffff')).coverKey, 'ck');
  });

  test('an existing cover is never replaced and not even asked for', () async {
    final id = (await repo.saveStream(_r('ggggggggggg', thumb: null)))!;
    await (db.update(db.tracks)..where((t) => t.id.equals(id))).write(const TracksCompanion(hasCover: Value(true), coverKey: Value('mine')));
    await repo.saveStream(_r('ggggggggggg'));
    await repo.coverDownloadsDone;
    expect(asked, isEmpty);
    expect((await row('ggggggggggg')).coverKey, 'mine');
  });

  test('one download per key at a time; the whole playlist is bounded', () async {
    final gates = <Completer<void>>[];
    var running = 0, peak = 0;
    fetch = (u, now) async {
      running++;
      if (running > peak) peak = running;
      final g = Completer<void>();
      gates.add(g);
      await g.future;
      running--;
      return (key: 'ck', real: false);
    };
    await repo.saveStream(_r('hhhhhhhhhhh'));
    await repo.saveStream(_r('hhhhhhhhhhh')); // same key, still downloading: no second job
    for (var i = 0; i < 6; i++) {
      await repo.saveStream(_r('iiiiiiiiii$i', album: 'Album $i'));
    }
    await pumpEventQueue();
    expect(gates.length, StreamRowRepository.maxCoverDownloads);
    while (gates.any((g) => !g.isCompleted) || running > 0) {
      for (final g in gates.where((g) => !g.isCompleted).toList()) {
        g.complete();
      }
      await pumpEventQueue();
    }
    await repo.coverDownloadsDone;
    expect(peak, StreamRowRepository.maxCoverDownloads);
    expect(gates.length, 7);
  });

  test('the row deleted while downloading: no error, nothing is written', () async {
    final gate = Completer<({String key, bool real})?>();
    fetch = (u, now) => gate.future;
    await repo.saveStream(_r('jjjjjjjjjjj'));
    await pumpEventQueue();
    await db.delete(db.tracks).go();
    gate.complete((key: 'ck', real: false));
    await repo.coverDownloadsDone;
    expect(await db.select(db.tracks).get(), isEmpty);
  });

  test('«Libera spazio» (demoteToStream) keeps the cover; a stream from outside has no thumbnail: nothing asked, enrichment fills it', () async {
    final id = await repo.ingestStream(_r('kkkkkkkkkkk', thumb: null), at: 1); // what sync, offers and backup build
    await repo.coverDownloadsDone;
    expect((await row('kkkkkkkkkkk')).hasCover, isFalse);
    expect(asked, isEmpty);
    // a downloaded file with a cover, freed
    final f = (await db.into(db.tracks).insertReturning(TracksCompanion.insert(
      path: '/m/a.mp3', title: 'A', albumKey: 'x|y', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
      hasCover: const Value(true), coverKey: const Value('file-cover'),
    )));
    await repo.demoteToStream(f.id, 'youtube:lllllllllll');
    final after = (await db.select(db.tracks).get()).firstWhere((t) => t.id == f.id);
    expect((after.kind, after.coverKey, after.hasCover), (2, 'file-cover', true));
    expect(id, isNotNull);
  });

  test('six tracks of one album saved together, through the real fetcher: one download, every row shows the thumbnail', () async {
    final web = _Web();
    final covers = CoverStore(Directory(p.join(tempDir().path, 'covers')));
    final fetcher = CoverFetcher(covers: covers, web: web, coverRows: CoverRowsRepository(db), itunes: ItunesClient(web));
    repo.coverFetch = fetcher.fetchStreamCover;
    for (var i = 0; i < 6; i++) {
      await repo.saveStream(_r('mmmmmmmmmm$i'));
    }
    await repo.coverDownloadsDone;
    expect(web.urls, hasLength(1));
    final rows = await db.select(db.tracks).get();
    expect(rows.map((t) => (t.coverKey, t.hasCover)).toSet(), {(CoverFetcher.thumbKeyOf('stream|pink floyd|dark side'), false)});
    expect(covers.fileFor(CoverStore.coverKeyFor('stream|pink floyd|dark side')), isNull, reason: 'the real key stays free for the real cover');
  });

  test('the album changed during the download (tags applied): the file goes to the new album', () async {
    fetch = (u, now) async {
      expect(await now(), 'stream|pink floyd|dark side');
      await (db.update(db.tracks)).write(const TracksCompanion(albumKey: Value('pink floyd|the wall'))); // the edit lands now
      return (key: 'ck-${await now()}', real: false);
    };
    await repo.saveStream(_r('nnnnnnnnnnn'));
    await repo.coverDownloadsDone;
    expect((await row('nnnnnnnnnnn')).coverKey, 'ck-pink floyd|the wall');
  });

  test('a cover hand-picked during the download is kept, nothing is saved', () async {
    var saved = false;
    fetch = (u, now) async {
      await now();
      await db.update(db.tracks).write(const TracksCompanion(hasCover: Value(true), coverKey: Value('mine'), coverSource: Value(2)));
      final k = await now();
      saved = k != null;
      return k == null ? null : (key: 'ck', real: false);
    };
    await repo.saveStream(_r('ooooooooooo'));
    await repo.coverDownloadsDone;
    expect(saved, isFalse);
    expect(((await row('ooooooooooo')).coverKey, (await row('ooooooooooo')).coverSource), ('mine', 2));
  });

  test('ingestStream with save: false asks for nothing', () async {
    expect(await repo.ingestStream(_r('ppppppppppp'), at: 1, save: false), isNotNull);
    await repo.coverDownloadsDone;
    expect(asked, isEmpty);
    expect((await row('ppppppppppp')).saved, isFalse);
  });

  test('a fetch that says «real» (the album file exists) gives the row hasCover true', () async {
    fetch = (u, now) async => (key: 'real-${await now()}', real: true);
    await repo.saveStream(_r('qqqqqqqqqqq'));
    await repo.coverDownloadsDone;
    expect(((await row('qqqqqqqqqqq')).coverKey, (await row('qqqqqqqqqqq')).hasCover), ('real-stream|pink floyd|dark side', true));
  });
}
