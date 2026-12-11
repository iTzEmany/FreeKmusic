import 'dart:async';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/podcast/episode_downloader.dart';
import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/services/stream/stream_cache.dart' show StreamCache;
import 'package:codecore/core/tags/tag_reader.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:codecore/data/repositories/track_write_repository.dart';

class _Tags implements TagReader {
  _Tags({this.fail = false});
  final bool fail;
  final reads = <String>[];

  @override
  Future<TagInfo> read(String path, {bool withCover = true}) async {
    reads.add(path);
    if (fail) throw StateError('unreadable');
    return TagInfo(durationMs: 1800000, bitrateKbps: 128, sampleRateHz: 44100);
  }
}

/// Waits for [gate] before it answers: the download is stopped inside the tag read.
class _GatedTags implements TagReader {
  final gate = Completer<void>();
  final entered = Completer<void>();

  @override
  Future<TagInfo> read(String path, {bool withCover = true}) async {
    entered.complete();
    await gate.future;
    return const TagInfo();
  }
}

/// Holds nothing that cannot cross an isolate.
class _PlainTags implements TagReader {
  const _PlainTags();

  @override
  Future<TagInfo> read(String path, {bool withCover = true}) async =>
      const TagInfo(durationMs: 4242);
}

void main() {
  late Directory dir;
  late String base;
  late AppDatabase db;
  late PodcastRepository repo;
  late TrackRepository tracks;
  late TrackWriteRepository trackWrites;
  late HttpServer server;
  late int podcastId;
  late int episodeId;
  final requests = <String>[];
  final audio = List<int>.generate(3000, (i) => i % 251);
  var slowOpen = Completer<void>();

  String url(String path) =>
      'http://${server.address.host}:${server.port}$path';

  EpisodeDownloader build({
    TagReader? tags,
    int maxEpisodeBytes = 1 << 30,
    int? free,
  }) => EpisodeDownloader(
    maxEpisodeBytes: maxEpisodeBytes,
    freeSpace: (_) async => free,
    repo: repo,
    tracks: tracks, trackWrites: TrackWriteRepository(db),
    tags: tags ?? _Tags(),
    baseDir: base,
    readTagsInIsolate: false,
  );

  Future<int> addEpisode(
    String guid,
    String audioUrl, {
    String? mime,
    String title = 'Episode One',
  }) async {
    await repo.upsertEpisodes(podcastId, [
      PodcastEpisodeInfo(
        guid: guid,
        title: title,
        audioUrl: audioUrl,
        mimeType: mime,
        duration: const Duration(minutes: 20),
      ),
    ]);
    return (await repo.watchEpisodes(podcastId).first)
        .firstWhere((e) => e.episode.guid == guid)
        .episode
        .id;
  }

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('podcasts');
    base = p.join(dir.path, 'podcasts');
    db = AppDatabase(NativeDatabase.memory());
    repo = PodcastRepository(db);
    tracks = TrackRepository(db);
    trackWrites = TrackWriteRepository(db);
    requests.clear();
    slowOpen = Completer<void>();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      requests.add(req.uri.path);
      final res = req.response;
      switch (req.uri.path) {
        case '/a.mp3':
          res.headers.contentType = ContentType('audio', 'mpeg');
          res.contentLength = audio.length;
          res.add(audio);
        case '/noext':
          res.headers.contentType = ContentType('audio', 'mp4');
          res.add(audio);
        case '/video':
          res.headers.contentType = ContentType('video', 'mp4');
          res.add(audio);
        case '/octet':
          res.headers.contentType = ContentType('application', 'octet-stream');
          res.add(audio);
        case '/slow.mp3':
          res.headers.contentType = ContentType('audio', 'mpeg');
          res.contentLength = 100000;
          res.add(audio);
          await res.flush();
          slowOpen.complete();
          await Future<void>.delayed(
            const Duration(seconds: 10),
          ); // the client gives up first
        case '/empty.mp3':
          res.headers.contentType = ContentType('audio', 'mpeg');
        default:
          res.statusCode = 404;
      }
      try {
        await res.close();
      } on Object {
        // the client went away
      }
    });
    podcastId = await repo.subscribe(
      'https://x/feed',
      const PodcastFeed(title: 'My Show', episodes: []),
      now: 1,
    );
    await repo.setCoverKey(podcastId, 'showcover');
    episodeId = await addEpisode('guid-1', url('/a.mp3'));
  });

  tearDown(() async {
    await server.close(force: true);
    await db.close();
    dir.deleteSync(recursive: true);
  });

  test(
    'downloads into the podcast folder and makes the episode a track of kind 1',
    () async {
      final progress = <(int, int)>[];
      final trackId = await build().download(
        episodeId,
        onProgress: (r, t) => progress.add((r, t)),
      );

      final t = (await tracks.getById(trackId!))!;
      expect(t.kind, 1);
      expect(t.folderId, isNull);
      expect(t.title, 'Episode One');
      expect(t.artist, 'My Show');
      expect(t.album, 'My Show');
      expect(t.genre, 'Podcast');
      expect(t.format, 'mp3');
      expect(t.durationMs, 1800000, reason: 'from the tags');
      expect(t.coverKey, 'showcover');
      expect(t.hasCover, isTrue);
      expect(t.albumKey, 'podcast|$podcastId');
      expect(p.isWithin(base, t.path), isTrue);
      expect(p.dirname(t.path), p.join(base, '$podcastId'));
      expect(File(t.path).readAsBytesSync(), audio);
      expect(File('${t.path}.part').existsSync(), isFalse);
      expect((await repo.episodeById(episodeId))!.trackId, trackId);
      expect(progress.last, (3000, 3000));
    },
  );

  Future<void> expectRefused(EpisodeDownloader d) async {
    await expectLater(
      d.download(episodeId),
      throwsA(
        isA<PodcastException>().having((e) => e.kind, 'kind', PodcastErrorKind.episodeTooLarge),
      ),
    );
    final files = Directory(base).existsSync()
        ? Directory(base).listSync(recursive: true).whereType<File>()
        : const <File>[];
    expect(files, isEmpty);
    expect((await repo.episodeById(episodeId))!.trackId, isNull);
  }

  test('a declared size over the cap is refused, nothing is written', () async {
    await expectRefused(build(maxEpisodeBytes: 1000));
  });

  test('not enough free space (minus the margin) refuses the episode', () async {
    await expectRefused(build(free: 3000));
  });

  test('a body with no length that outgrows the cap is cut and removed', () async {
    final id = await addEpisode('guid-2', url('/noext'), mime: 'audio/mp4');
    await expectLater(
      build(maxEpisodeBytes: 1000).download(id),
      throwsA(
        isA<PodcastException>().having((e) => e.kind, 'kind', PodcastErrorKind.episodeTooLarge),
      ),
    );
    expect(
      Directory(base).listSync(recursive: true).whereType<File>(),
      isEmpty,
    );
  });

  test(
    'unsubscribing during the download leaves no file, no row and returns null',
    () async {
      final tags = _GatedTags();
      final pending = build(tags: tags).download(episodeId);
      await tags.entered.future;
      final paths = await repo.unsubscribe(podcastId);
      expect(paths, isEmpty);
      tags.gate.complete();
      expect(await pending, isNull);
      final files = Directory(base)
          .listSync(recursive: true)
          .whereType<File>()
          .toList();
      expect(files, isEmpty);
      expect(await db.select(db.tracks).get(), isEmpty);
    },
  );

  test(
    'the tags are read in an isolate without taking the downloader along',
    () async {
      final dl = EpisodeDownloader(
        repo: repo,
        tracks: tracks, trackWrites: TrackWriteRepository(db),
        tags: const _PlainTags(),
        baseDir: base,
      );
      final id = await dl.download(episodeId);
      expect((await tracks.getById(id!))!.durationMs, 4242);
    },
  );

  group('orphans', () {
    Future<int> orphanRow(String path, {String albumKey = 'podcast|9'}) => db
        .into(db.tracks)
        .insert(
          TracksCompanion.insert(
            path: path,
            title: 't',
            albumKey: albumKey,
            format: 'mp3',
            sizeBytes: 1,
            mtimeMs: 1,
            addedAt: 1,
            kind: const Value(1),
          ),
        );

    test('removes a kind 1 row with no episode and the folder of a podcast that is gone', () async {
      final keep = (await build().download(episodeId))!;
      final lost = File(p.join(base, '9', 'x.mp3'))
        ..createSync(recursive: true);
      final lostId = await orphanRow(lost.path);
      final other = File(p.join(base, 'notes', 'keep.txt'))
        ..createSync(recursive: true);

      expect(await build().removeOrphans(), 2);

      expect(lost.existsSync(), isFalse);
      expect(Directory(p.join(base, '9')).existsSync(), isFalse);
      expect(await tracks.getById(lostId), isNull);
      expect(await tracks.getById(keep), isNotNull);
      expect(File((await tracks.getById(keep))!.path).existsSync(), isTrue);
      expect(
        other.existsSync(),
        isTrue,
        reason: 'only numbered folders are ours',
      );
    });

    test('an «Apri con» row stays while its file exists and goes once it is gone (D-922)', () async {
      final outside = File(p.join(Directory.systemTemp.path, 'fk_open_with_${DateTime.now().microsecondsSinceEpoch}.mp3'))
        ..createSync();
      addTearDown(() => outside.existsSync() ? outside.deleteSync() : null);
      final id = await orphanRow(outside.path, albumKey: 'external|${p.dirname(outside.path)}');

      expect(await build().removeOrphans(), 0);
      expect(await tracks.getById(id), isNotNull);
      expect(outside.existsSync(), isTrue);

      outside.deleteSync();
      expect(await build().removeOrphans(), 1);
      expect(await tracks.getById(id), isNull);
    });
  });

  test(
    'unreadable tags do not stop it: the feed\'s length stands in',
    () async {
      final id = await build(tags: _Tags(fail: true)).download(episodeId);
      expect((await tracks.getById(id!))!.durationMs, 20 * 60 * 1000);
    },
  );

  test('downloaded after a streamed play: the same row takes the file and keeps the bookmark', () async {
    final streamed = (await repo.playableTrack(episodeId))!;
    expect(streamed.path, url('/a.mp3'));
    await trackWrites.setResumePosition(streamed.id, 90000);
    expect(
      (await repo.downloadedEpisodes()),
      isEmpty,
      reason: 'a streaming row is not a download',
    );

    final id = await build().download(episodeId);
    expect(id, streamed.id);
    final t = (await tracks.getById(id!))!;
    expect(p.isWithin(base, t.path), isTrue);
    expect(t.resumePositionMs, 90000);
    expect(t.durationMs, 1800000);
    expect([t.format, t.sizeBytes, t.kind], ['mp3', 3000, 1]);
    expect(await db.select(db.tracks).get(), hasLength(1));
    expect((await repo.downloadedEpisodes()).single.track!.id, id);
  });

  test(
    'a music row linked by mistake is not overwritten by the download',
    () async {
      final music = await db
          .into(db.tracks)
          .insert(
            TracksCompanion.insert(
              path: '/m/song.mp3',
              title: 'Song',
              albumKey: 'k',
              format: 'flac',
              sizeBytes: 7,
              mtimeMs: 1,
              addedAt: 1,
            ),
          );
      await repo.setTrackId(episodeId, music);
      final id = await build().download(episodeId);
      expect(id, isNot(music));
      final m = (await tracks.getById(music))!;
      expect(
        [m.path, m.format, m.sizeBytes, m.kind],
        ['/m/song.mp3', 'flac', 7, 0],
      );
      expect((await repo.episodeById(episodeId))!.trackId, id);
    },
  );

  test('a first play while it downloads: the file goes into that row, no second row', () async {
    final tags = _GatedTags();
    final done = build(tags: tags).download(episodeId);
    await tags.entered.future;
    final streamed = (await repo.playableTrack(episodeId))!;
    tags.gate.complete();
    expect(await done, streamed.id);
    expect(await db.select(db.tracks).get(), hasLength(1));
    expect(p.isWithin(base, (await tracks.getById(streamed.id))!.path), isTrue);
  });

  test(
    'downloaded already: the same track comes back without another request',
    () async {
      final dl = build();
      final first = await dl.download(episodeId);
      requests.clear();
      expect(await dl.download(episodeId), first);
      expect(requests, isEmpty);
    },
  );

  group('the format', () {
    test(
      'the server\'s content type decides, then the address, then the feed',
      () {
        expect(
          episodeExtension(contentType: 'audio/mpeg', url: 'https://x/a.m4a'),
          'mp3',
        );
        expect(episodeExtension(contentType: 'audio/mp4; charset=x'), 'm4a');
        expect(episodeExtension(contentType: 'audio/x-m4a'), 'm4a');
        expect(episodeExtension(contentType: 'audio/ogg'), 'ogg');
        expect(episodeExtension(contentType: 'audio/opus'), 'opus');
        expect(
          episodeExtension(
            contentType: 'application/octet-stream',
            url: 'https://x/e.mp3?token=1',
          ),
          'mp3',
        );
        expect(
          episodeExtension(
            contentType: 'binary/octet-stream',
            url: 'https://x/download/42',
            mime: 'audio/mpeg',
          ),
          'mp3',
        );
        expect(episodeExtension(url: 'https://x/e.MP4'), 'm4a');
        expect(
          episodeExtension(contentType: 'video/mp4', url: 'https://x/e.mkv'),
          isNull,
        );
        expect(episodeExtension(), isNull);
      },
    );

    test(
      'an episode without a known audio format is refused and leaves nothing',
      () async {
        final id = await addEpisode('guid-v', url('/video'));
        await expectLater(
          build().download(id),
          throwsA(
            isA<PodcastException>().having(
              (e) => e.kind,
              'kind',
              PodcastErrorKind.unsupportedFormat,
            ),
          ),
        );
        expect(
          Directory(base).existsSync()
              ? Directory(base).listSync(recursive: true).whereType<File>()
              : <File>[],
          isEmpty,
        );
        expect((await repo.episodeById(id))!.trackId, isNull);
      },
    );

    test('octet-stream with the feed saying audio/mpeg is an mp3', () async {
      final id = await addEpisode('guid-o', url('/octet'), mime: 'audio/mpeg');
      final t = (await tracks.getById((await build().download(id))!))!;
      expect(t.format, 'mp3');
    });
  });

  test('a connection that never opens (refused port) is offline, not a server error', () async {
    final id = await addEpisode('guid-refused', 'http://127.0.0.1:1/x.mp3');
    await expectLater(
      build().download(id),
      throwsA(isA<PodcastException>().having((e) => e.kind, 'kind', PodcastErrorKind.offline)),
    );
  });

  test(
    'a server error and an empty answer are network errors with no file left',
    () async {
      final bad = await addEpisode('guid-404', url('/missing.mp3'));
      await expectLater(
        build().download(bad),
        throwsA(
          isA<PodcastException>().having(
            (e) => e.kind,
            'kind',
            PodcastErrorKind.network,
          ),
        ),
      );
      final empty = await addEpisode('guid-empty', url('/empty.mp3'));
      await expectLater(
        build().download(empty),
        throwsA(
          isA<PodcastException>().having(
            (e) => e.kind,
            'kind',
            PodcastErrorKind.network,
          ),
        ),
      );
      final files = Directory(base).existsSync()
          ? Directory(base).listSync(recursive: true).whereType<File>().toList()
          : <File>[];
      expect(files, isEmpty);
      expect(await db.select(db.tracks).get(), isEmpty);
    },
  );

  test(
    'cancelling half way ends without a path and leaves no file behind',
    () async {
      final id = await addEpisode('guid-slow', url('/slow.mp3'));
      final cancel = CancelToken();
      final done = build().download(id, cancel: cancel, onProgress: (r, t) {});
      await slowOpen.future;
      await Future<void>.delayed(const Duration(milliseconds: 100));
      cancel.cancel();

      expect(await done, isNull);
      final files = Directory(base).existsSync()
          ? Directory(base).listSync(recursive: true).whereType<File>().toList()
          : <File>[];
      expect(files, isEmpty, reason: 'no .part, no half episode');
      expect((await repo.episodeById(id))!.trackId, isNull);
      expect(await db.select(db.tracks).get(), isEmpty);
    },
  );

  group('deleting the file', () {
    test('removes the file; an episode with an address goes back to a streaming row, bookmark and plays kept', () async {
      final dl = build();
      final trackId = (await dl.download(episodeId))!;
      final path = (await tracks.getById(trackId))!.path;
      await trackWrites.setResumePosition(trackId, 77000);
      await trackWrites.registerPlay(trackId);

      await dl.deleteFile(episodeId);

      expect(File(path).existsSync(), isFalse);
      final t = (await tracks.getById(trackId))!;
      expect(
        [t.path, t.sizeBytes, t.mtimeMs, t.resumePositionMs],
        [url('/a.mp3'), 0, 0, 77000],
      );
      expect((await repo.episodeById(episodeId))!.trackId, trackId);
      final row = (await repo.watchEpisodes(podcastId).first).firstWhere(
        (e) => e.episode.id == episodeId,
      );
      expect(row.downloaded, isFalse);
      expect(row.episode.title, 'Episode One');

      expect(
        await dl.download(episodeId),
        trackId,
        reason: 'downloadable again, into the same row',
      );
    });

    test(
      'an episode with no address to stream from loses its row with the file',
      () async {
        final dl = build();
        final id = await addEpisode(
          'guid-ftp',
          'ftp://x/a.mp3',
          mime: 'audio/mpeg',
        );
        final t = await db
            .into(db.tracks)
            .insert(
              TracksCompanion.insert(
                path: p.join(base, 'f.mp3'),
                title: 'f',
                albumKey: 'k',
                format: 'mp3',
                sizeBytes: 1,
                mtimeMs: 1,
                addedAt: 1,
                kind: const Value(1),
              ),
            );
        File(p.join(base, 'f.mp3')).createSync(recursive: true);
        await repo.setTrackId(id, t);
        await dl.deleteFile(id);
        expect(await tracks.getById(t), isNull);
        expect((await repo.episodeById(id))!.trackId, isNull);
      },
    );

    test('a file outside the podcast folder is never deleted, but the row goes back to the address', () async {
      final outside = File(p.join(dir.path, 'music', 'mine.mp3'))
        ..createSync(recursive: true)
        ..writeAsBytesSync([1, 2, 3]);
      final t = await db
          .into(db.tracks)
          .insert(
            TracksCompanion.insert(
              path: outside.path,
              title: 'x',
              albumKey: 'k',
              format: 'mp3',
              sizeBytes: 3,
              mtimeMs: 1,
              addedAt: 1,
              kind: const Value(1),
            ),
          );
      await repo.setTrackId(episodeId, t);

      await build().deleteFile(episodeId);

      expect(outside.existsSync(), isTrue, reason: 'not ours to delete');
      final row = (await tracks.getById(t))!;
      expect(
        row.path,
        startsWith('http'),
        reason: 'streams again, no longer on that file',
      );
      expect(await repo.downloadedEpisodes(), isEmpty);
    });

    test('a music track linked by mistake is left alone', () async {
      final music = File(p.join(base, 'm.mp3'))..createSync(recursive: true);
      final t = await db
          .into(db.tracks)
          .insert(
            TracksCompanion.insert(
              path: music.path,
              title: 'music',
              albumKey: 'k',
              format: 'mp3',
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: 1,
            ),
          );
      await repo.setTrackId(episodeId, t);
      await build().deleteFile(episodeId);
      expect(music.existsSync(), isTrue);
      expect(await tracks.getById(t), isNotNull);
    });

    test('an episode that was never downloaded: nothing happens', () async {
      await build().deleteFile(episodeId);
      await build().deleteFile(424242);
    });
  });

  test('orphan .part files are removed, nothing else', () async {
    final keep = File(p.join(base, '1', 'done.mp3'))
      ..createSync(recursive: true);
    final orphan = File(p.join(base, '1', 'half.mp3.part'))
      ..createSync(recursive: true);
    final orphan2 = File(p.join(base, '2', 'x.m4a.part'))
      ..createSync(recursive: true);
    final outside = File(p.join(dir.path, 'other.part'))..createSync();

    expect(await build().removeOrphanParts(), 2);

    expect(orphan.existsSync(), isFalse);
    expect(orphan2.existsSync(), isFalse);
    expect(keep.existsSync(), isTrue);
    expect(outside.existsSync(), isTrue, reason: 'outside the podcast folder');
  });

  test('file names: safe, unique per guid, short', () {
    final a = episodeFileStem('https://api.spreaker.com/episode/47008027');
    final b = episodeFileStem('https://api.spreaker.com/episode/47008028');
    expect(a, isNot(b));
    expect(a, matches(RegExp(r'^[A-Za-z0-9._ -]+-[0-9a-f]{8}$')));
    expect(episodeFileStem('a/b\\c:d*e?'), isNot(matches(RegExp(r'[\\/:*?]'))));
    expect(episodeFileStem('x' * 500).length, lessThan(70));
    expect(episodeFileStem('???'), startsWith('episode-'));
    expect(episodeFileStem('same'), episodeFileStem('same'));
  });

  test('no length and not enough free space: cut while receiving, nothing left', () async {
    final id = await addEpisode('guid-z1', url('/noext'), mime: 'audio/mp4');
    await expectLater(
      build(free: 100).download(id),
      throwsA(isA<PodcastException>().having((e) => e.kind, 'kind', PodcastErrorKind.episodeTooLarge)),
    );
    expect(Directory(base).listSync(recursive: true).whereType<File>(), isEmpty);
  });

  test('the cap is inclusive: exactly the size is accepted, one byte less is refused', () async {
    expect(await build(maxEpisodeBytes: 3000).download(episodeId), isNotNull);
    final id = await addEpisode('guid-z2', url('/noext'), mime: 'audio/mp4');
    expect(await build(maxEpisodeBytes: 3000).download(id), isNotNull);
    final id2 = await addEpisode('guid-z2b', url('/noext'), mime: 'audio/mp4');
    await expectLater(
      build(maxEpisodeBytes: 2999).download(id2),
      throwsA(isA<PodcastException>().having((e) => e.kind, 'kind', PodcastErrorKind.episodeTooLarge)),
    );
  });

  test('free space is inclusive: margin + size is accepted, one byte less is refused', () async {
    expect(await build(free: StreamCache.freeMargin + 3000).download(episodeId), isNotNull);
    final id = await addEpisode('guid-z3', url('/noext'), mime: 'audio/mp4');
    await expectLater(
      build(free: StreamCache.freeMargin + 2999).download(id),
      throwsA(isA<PodcastException>().having((e) => e.kind, 'kind', PodcastErrorKind.episodeTooLarge)),
    );
  });
}
