import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

PodcastFeed _feed(String show, List<(String, DateTime?)> episodes) => PodcastFeed(title: show, episodes: [
      for (final (guid, at) in episodes)
        PodcastEpisodeInfo(guid: guid, title: 'Ep $guid', audioUrl: 'https://cdn.x/$guid.mp3', publishedAt: at),
    ]);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late PodcastRepository repo;
  late TrackWriteRepository writes;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    repo = PodcastRepository(db);
    writes = TrackWriteRepository(db);
  });

  Future<int> subscribe(String show, List<(String, DateTime?)> episodes, {bool followed = true}) =>
      repo.subscribe('https://x/$show', _feed(show, episodes), now: 1, followed: followed);

  Future<Track> heart(int podcast, String guid) async {
    final track = (await repo.playableTrack((await repo.episodeByGuid(podcast, guid))!.id))!;
    await writes.setFavorite(track.id, true);
    return track;
  }

  Future<List<LikedEpisode>> liked() => repo.watchLikedEpisodes().first;

  test('followed, unfollowed, removed and missing: every hearted episode is there, the latest heart first', () async {
    final followed = await subscribe('followed', [('a', null), ('quiet', null)]);
    final unfollowed = await subscribe('unfollowed', [('b', null)]);
    final removed = await subscribe('removed', [('c', null)]);
    final lost = await subscribe('lost', [('d', null)]);
    final ids = <int>[];
    for (final (p, g) in [(followed, 'a'), (unfollowed, 'b'), (removed, 'c'), (lost, 'd')]) {
      ids.add((await heart(p, g)).id);
    }
    // Dates a clock would give, one per heart.
    for (final (i, id) in ids.indexed) {
      await (db.update(db.tracks)..where((t) => t.id.equals(id))).write(TracksCompanion(favoritedAt: Value(100 + i)));
    }
    // A hearted song is not an episode.
    final song = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/music/a.mp3', title: 'Song', albumKey: 'a', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1));
    await writes.setFavorite(song, true);
    // Nor is a file opened with «Apri con», of the same kind.
    final outside = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/outside/b.mp3', title: 'Outside', albumKey: 'external|/outside', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
        kind: const Value(1)));
    await writes.setFavorite(outside, true);
    await repo.setFollowed(unfollowed, false);
    await repo.unsubscribe(removed);
    await repo.keepAsMissing(ids.last);

    final list = await liked();
    expect([for (final l in list) (l.title, l.podcastTitle, l.missing)], [
      ('Ep d', 'lost', true),
      ('Ep c', 'removed', false),
      ('Ep b', 'unfollowed', false),
      ('Ep a', 'followed', false),
    ]);
    expect([for (final l in list) l.podcast == null], [false, true, false, false]);
  });

  test('new episodes: followed and unplayed only, newest first, no date last, at most the limit', () async {
    final day = DateTime.utc(2026, 1, 10);
    final p = await subscribe('f', [('old', day), ('none', null), ('new', day.add(const Duration(days: 1))), ('heard', day)]);
    await subscribe('other', [('x', day.add(const Duration(days: 9)))], followed: false);
    await repo.markPlayed((await repo.episodeByGuid(p, 'heard'))!.id, true, now: 1);

    Future<List<String>> guids([int limit = 10]) async =>
        [for (final n in await repo.watchNewEpisodes(limit: limit).first) n.episode.guid];
    expect(await guids(), ['new', 'old', 'none']);
    expect(await guids(1), ['new']);
  });

  test('a saved playback position does not run the new episodes again', () async {
    final p = await subscribe('f', [('a', null)]);
    final track = (await repo.playableTrack((await repo.episodeByGuid(p, 'a'))!.id))!;
    var runs = 0;
    final sub = repo.watchNewEpisodes().listen((_) => runs++);
    addTearDown(sub.cancel);
    await pumpEventQueue();
    expect(runs, 1);
    await writes.setResumePosition(track.id, 1000);
    await pumpEventQueue();
    expect(runs, 1);
  });
}
