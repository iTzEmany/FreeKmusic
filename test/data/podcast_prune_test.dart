import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/podcast_prune.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/services/podcast/podcast_models.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const _day = Duration.millisecondsPerDay;
final _now = DateTime.utc(2026, 12, 1).millisecondsSinceEpoch;

PodcastEpisodeInfo _ep(String g, {int ageDays = 200, String? description, int extraMs = 0}) =>
    PodcastEpisodeInfo(
      guid: g,
      title: g,
      audioUrl: 'https://x/$g.mp3',
      publishedAt: DateTime.fromMillisecondsSinceEpoch(_now - ageDays * _day - extraMs),
      description: description,
    );

void main() {
  late AppDatabase db;
  late PodcastRepository repo;
  late int pid;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = PodcastRepository(db);
    pid = await db
        .into(db.podcasts)
        .insert(
          PodcastsCompanion.insert(
            feedUrl: 'https://x/feed',
            title: 'Show',
            addedAt: 1,
          ),
        );
  });
  tearDown(() => db.close());

  Future<Set<String>> guids() => repo.episodeGuids(pid);
  Future<void> prune([Set<String> feed = const {'live'}]) =>
      repo.pruneGone(pid, feed, _now);

  test('an old unplayed episode absent from the feed goes; one in the feed or recent stays', () async {
    await repo.upsertEpisodes(pid, [
      _ep('old'),
      _ep('live'),
      _ep('recent', ageDays: 10),
    ]);
    await prune();
    expect(await guids(), {'live', 'recent'});
    await prune({'live', 'recent', 'old'}); // nothing left to drop
    expect(await guids(), {'live', 'recent'});
  });

  test('the limit is 90 days: exactly 90 stays, 90 days and 1 ms goes, 89 stays', () async {
    await repo.upsertEpisodes(pid, [
      _ep('exact', ageDays: 90),
      _ep('over', ageDays: 90, extraMs: 1),
      _ep('under', ageDays: 89),
    ]);
    await prune();
    expect(await guids(), {'exact', 'under'});
  });

  test('another podcast keeps its old episodes absent from this feed', () async {
    final other = await db.into(db.podcasts).insert(
          PodcastsCompanion.insert(feedUrl: 'https://x/other', title: 'Other', addedAt: 1),
        );
    await repo.upsertEpisodes(pid, [_ep('mine')]);
    await repo.upsertEpisodes(other, [_ep('theirs')]);
    await prune();
    expect(await guids(), isEmpty);
    expect(await repo.episodeGuids(other), {'theirs'});
  });

  test('a feed with more guids than SQLite can bind (40000) still prunes', () async {
    await repo.upsertEpisodes(pid, [_ep('old'), _ep('live', ageDays: 1)]);
    final many = {for (var i = 0; i < 40000; i++) 'g$i', 'live'};
    await prune(many);
    expect(await guids(), {'live'});
  });

  test('more than 500 gone episodes are all deleted (batches)', () async {
    await repo.upsertEpisodes(pid, [for (var i = 0; i < 1203; i++) _ep('o$i'), _ep('live')]);
    await prune();
    expect(await guids(), {'live'});
  });

  test('an empty feed prunes nothing', () async {
    await repo.upsertEpisodes(pid, [_ep('old')]);
    await prune({});
    expect(await guids(), {'old'});
  });

  test('played, downloaded, queued or playlisted episodes are never pruned', () async {
    await repo.upsertEpisodes(pid, [
      _ep('played'),
      _ep('withTrack'),
      _ep('plain'),
    ]);
    await repo.markPlayed((await repo.episodeByGuid(pid, 'played'))!.id, true, now: 5);
    final t = await db.into(db.tracks).insert(
          TracksCompanion.insert(
            path: 'https://x/withTrack.mp3',
            title: 'T',
            albumKey: 'podcast|$pid',
            format: 'mp3',
            sizeBytes: 1,
            mtimeMs: 1,
            addedAt: 1,
            kind: const Value(1),
          ),
        );
    // a library row is what a download, a queue entry or a playlist entry all rest on
    await repo.setTrackId((await repo.episodeByGuid(pid, 'withTrack'))!.id, t);
    await prune();
    expect(await guids(), {'played', 'withTrack'});
  });

  group('description cap', () {
    test('long descriptions are cut on write and update, short ones kept', () async {
      final long = 'a' * 10000;
      await repo.upsertEpisodes(pid, [
        _ep('a', description: long),
        _ep('b', description: 'short'),
      ]);
      expect((await repo.episodeByGuid(pid, 'a'))!.description, hasLength(kEpisodeDescriptionMax));
      expect((await repo.episodeByGuid(pid, 'b'))!.description, 'short');
      expect(await repo.upsertEpisodes(pid, [_ep('a', description: long)]), 0);
      await repo.upsertEpisodes(pid, [_ep('a', description: '${long}b')]);
      expect((await repo.episodeByGuid(pid, 'a'))!.description, hasLength(kEpisodeDescriptionMax));
    });

    test('never cuts a surrogate pair', () {
      final s = '${'a' * (kEpisodeDescriptionMax - 1)}😀tail';
      final cut = capDescription(s)!;
      expect(cut.length, kEpisodeDescriptionMax - 1);
      expect(capDescription(null), isNull);
    });
  });
}
