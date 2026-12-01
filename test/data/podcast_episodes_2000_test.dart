import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/services/podcast/podcast_models.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

PodcastFeed feed(int n) => PodcastFeed(
  title: 'Big Show',
  episodes: [
    for (var i = 0; i < n; i++)
      PodcastEpisodeInfo(
        guid: 'g$i',
        title: 'Episode $i',
        audioUrl: 'https://cdn.example.org/$i.mp3',
        duration: const Duration(minutes: 30),
        link: 'https://example.org/e/$i',
      ),
  ],
);

void main() {
  final margin = int.tryParse(Platform.environment['CODECORE_PERF_MARGIN'] ?? '') ?? 2;
  late AppDatabase db;
  late PodcastRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = PodcastRepository(db);
  });
  tearDown(() => db.close());

  test('upsertEpisodes writes link, also on rows that were saved without it', () async {
    final id = await repo.subscribe('https://x/f', feed(2), now: 1);
    await db.customStatement('UPDATE podcast_episodes SET link = NULL');
    expect(await repo.upsertEpisodes(id, feed(2).episodes), 0);
    expect([for (final e in await db.select(db.podcastEpisodes).get()) e.link]..sort(), ['https://example.org/e/0', 'https://example.org/e/1']);
  });

  test('playableTracks keeps the order, skips unknown ids and a row with nothing to stream from, and is idempotent', () async {
    final id = await repo.subscribe('https://x/f', feed(3), now: 1);
    final ids = [for (final r in await repo.watchEpisodes(id).first) r.episode.id];
    await (db.update(db.podcastEpisodes)..where((e) => e.id.equals(ids.last))).write(const PodcastEpisodesCompanion(audioUrl: Value('relative.mp3')));
    final want = [ids[1], 99999, ids.last, ids[0]];
    final first = await repo.playableTracks(want);
    expect([for (final t in first) t.title], ['Episode ${await _n(db, ids[1])}', 'Episode ${await _n(db, ids[0])}']);
    expect([for (final t in await repo.playableTracks(want)) t.id], [for (final t in first) t.id]);
    expect(await db.select(db.tracks).get(), hasLength(2));
    expect(await repo.playableTracks(const []), isEmpty);
  });

  test('playableTracks on 2 000 episodes is one batch and fast', () async {
    final id = await repo.subscribe('https://x/f', feed(2000), now: 1);
    final ids = [for (final r in await repo.watchEpisodes(id).first) r.episode.id];
    final sw = Stopwatch()..start();
    final tracks = await repo.playableTracks(ids);
    sw.stop();
    // ignore: avoid_print
    print('playableTracks(2000): ${sw.elapsedMilliseconds} ms');
    expect(tracks, hasLength(2000));
    expect(sw.elapsedMilliseconds, lessThan(3000 * margin));
    final again = Stopwatch()..start();
    expect(await repo.playableTracks(ids), hasLength(2000));
    expect(again.elapsedMilliseconds, lessThan(3000 * margin));
  });
}

Future<String> _n(AppDatabase db, int episodeId) async =>
    (await (db.select(db.podcastEpisodes)..where((e) => e.id.equals(episodeId))).getSingle()).title.replaceFirst('Episode ', '');
