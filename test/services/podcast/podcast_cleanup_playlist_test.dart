import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/podcast/episode_downloader.dart';
import 'package:codecore/services/podcast/podcast_cleanup.dart';
import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/core/tags/tag_reader.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:codecore/data/repositories/track_write_repository.dart';

class _NoTags implements TagReader {
  @override
  Future<TagInfo> read(String path, {bool withCover = true}) async => const TagInfo();
}

/// R107: every way a downloaded episode can lose its file keeps the row a playlist or the heart holds.
void main() {
  late Directory dir;
  late String base;
  late AppDatabase db;
  late PodcastRepository repo;
  late TrackRepository tracks;
  late PlaylistRepository playlists;
  late int podcastId;
  late int playlist;
  final clock = DateTime.utc(2026, 10, 17, 12);

  EpisodeDownloader downloader() => EpisodeDownloader(repo: repo, tracks: tracks, trackWrites: TrackWriteRepository(db), tags: _NoTags(), baseDir: base);

  /// A downloaded episode, in [playlist] when [inList]; returns (episode id, track id, file).
  Future<(int, int, File)> episode(String guid, {bool inList = false, String? audioUrl, bool heart = false}) async {
    await repo.upsertEpisodes(podcastId, [
      PodcastEpisodeInfo(guid: guid, title: guid, audioUrl: audioUrl ?? 'https://x/$guid.mp3'),
    ]);
    final e = (await repo.watchEpisodes(podcastId).first).firstWhere((r) => r.episode.guid == guid).episode;
    final file = File(p.join(base, '$podcastId', '$guid.mp3'))
      ..createSync(recursive: true)
      ..writeAsBytesSync([1, 2, 3]);
    final t = await db.into(db.tracks).insert(TracksCompanion.insert(
          path: file.path,
          title: guid,
          albumKey: 'podcast|$podcastId',
          format: 'mp3',
          sizeBytes: 3,
          mtimeMs: 1,
          addedAt: 1,
          kind: const Value(1),
          resumePositionMs: const Value(5000),
          isFavorite: Value(heart),
        ));
    await repo.setTrackId(e.id, t);
    await repo.markPlayed(e.id, true, now: clock.millisecondsSinceEpoch - 10 * Duration.millisecondsPerDay);
    if (inList) await playlists.addTracks(playlist, [t]);
    return (e.id, t, file);
  }

  Future<List<int>> entries() async => [for (final e in await db.select(db.playlistTracks).get()) e.trackId];

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('cleanup_pl');
    base = p.join(dir.path, 'podcasts');
    db = AppDatabase(NativeDatabase.memory());
    repo = PodcastRepository(db);
    tracks = TrackRepository(db);
    playlists = PlaylistRepository(db);
    playlist = await playlists.create('Mix');
    podcastId = await repo.subscribe('https://x/f', const PodcastFeed(title: 'Show', episodes: []), now: 1);
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  test('deleteFile: the row goes back to streaming, entry and bookmark intact', () async {
    final (epId, t, file) = await episode('a', inList: true);
    await downloader().deleteFile(epId);
    expect(file.existsSync(), isFalse);
    final row = (await tracks.getById(t))!;
    expect((row.kind, row.path, row.resumePositionMs, row.missing), (1, 'https://x/a.mp3', 5000, false));
    expect(await entries(), [t]);
    expect((await playlists.watchTracks(playlist).first).map((x) => x.id), [t]);
  });

  test('deleteFile with no address to stream from: a held row stays (missing), a loose one is dropped', () async {
    final (a, held, _) = await episode('a', inList: true, audioUrl: 'relative/a.mp3');
    final (b, loose, _) = await episode('b', audioUrl: 'relative/b.mp3');
    await downloader().deleteFile(a);
    await downloader().deleteFile(b);
    expect((await tracks.getById(held))!.missing, isTrue);
    expect(await entries(), [held]);
    expect(await tracks.getById(loose), isNull);
  });

  test('autoDeleteDays: the file goes, the playlist entry stays', () async {
    await repo.setAutoDeleteDays(podcastId, 7);
    final (_, t, file) = await episode('a', inList: true);
    final cleanup = PodcastCleanup(
      repo: repo,
      downloader: downloader(),
      baseDir: base,
      inUse: () => {},
      now: () => clock,
    );
    expect(await cleanup.run(), 1);
    expect(file.existsSync(), isFalse);
    expect((await tracks.getById(t))!.path, 'https://x/a.mp3');
    expect(await entries(), [t]);
  });

  test('unsubscribe: held rows (playlist, heart) stream again and survive; the others go; files are handed back', () async {
    final (_, inPl, f1) = await episode('a', inList: true);
    final (_, hearted, f2) = await episode('b', heart: true);
    final (_, loose, f3) = await episode('c');
    final paths = await repo.unsubscribe(podcastId);
    expect(paths.toSet(), {f1.path, f2.path, f3.path});
    expect(await repo.byId(podcastId), isNull);
    expect((await tracks.getById(inPl))!.path, 'https://x/a.mp3');
    expect((await tracks.getById(inPl))!.resumePositionMs, 5000);
    expect((await tracks.getById(hearted))!.path, 'https://x/b.mp3');
    expect(await tracks.getById(loose), isNull);
    expect(await entries(), [inPl]);
  });

  test('removeOrphans leaves a row a playlist holds, drops a loose one', () async {
    final held = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: 'https://x/h.mp3', title: 'h', albumKey: 'podcast|9', format: 'mp3', sizeBytes: 0, mtimeMs: 0, addedAt: 1, kind: const Value(1)));
    final loose = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: 'https://x/l.mp3', title: 'l', albumKey: 'podcast|9', format: 'mp3', sizeBytes: 0, mtimeMs: 0, addedAt: 1, kind: const Value(1)));
    await playlists.addTracks(playlist, [held]);
    await downloader().removeOrphans();
    expect(await tracks.getById(held), isNotNull);
    expect(await tracks.getById(loose), isNull);
    expect(await entries(), [held]);
  });

  test('a not downloaded episode put in a playlist plays from its row and resumes where it was', () async {
    await repo.upsertEpisodes(podcastId, [const PodcastEpisodeInfo(guid: 'n', title: 'n', audioUrl: 'https://x/n.mp3')]);
    final e = (await repo.watchEpisodes(podcastId).first).single.episode;
    final t = (await repo.playableTrack(e.id))!;
    await (db.update(db.tracks)..where((x) => x.id.equals(t.id))).write(const TracksCompanion(resumePositionMs: Value(7000)));
    expect(await playlists.addTracks(playlist, [t.id]), 1);
    final again = (await repo.playableTrack(e.id))!;
    expect((again.id, again.path, again.resumePositionMs), (t.id, 'https://x/n.mp3', 7000));
    expect((await playlists.watchTracks(playlist).first).map((x) => x.id), [t.id]);
  });
}
