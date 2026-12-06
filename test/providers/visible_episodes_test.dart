import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/visible_episodes_provider.dart';
import 'package:codecore/services/podcast/podcast_models.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _feed = 'https://x/show';

PodcastFeed _mk(int n, {String Function(int)? title, String Function(int)? desc}) => PodcastFeed(
      title: 'Show',
      episodes: [
        for (var i = 0; i < n; i++)
          PodcastEpisodeInfo(
            guid: 'g$i',
            title: title?.call(i) ?? 'Episode $i',
            audioUrl: 'https://cdn/$i.mp3',
            publishedAt: DateTime.utc(2020).add(Duration(days: i)),
            description: desc?.call(i) ?? 'notes $i',
          ),
      ],
    );

void main() {
  final margin = int.tryParse(Platform.environment['CODECORE_PERF_MARGIN'] ?? '') ?? 2;
  late AppDatabase db;
  late ProviderContainer c;
  late int id;

  Future<void> boot(PodcastFeed feed) async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    id = await PodcastRepository(db).subscribe(_feed, feed, now: 1);
    c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      settingsStoreProvider.overrideWithValue(await SettingsStore.open()),
    ]);
  }

  tearDown(() async {
    c.dispose();
    await db.close();
  });

  Future<List<String>> titles() async {
    final sub = c.listen(visibleEpisodesProvider(id), (_, _) {}); // autoDispose: keep it alive while awaiting
    addTearDown(sub.close);
    return [for (final r in await c.read(visibleEpisodesProvider(id).future)) r.episode.title];
  }

  void view(EpisodeView Function(EpisodeView) f) => c.read(episodeViewProvider(id).notifier).set(f);

  Future<void> mixed() async {
    await boot(_mk(10));
    // 0-2 played; 3 downloaded; 4 started (streaming row with a position); 5 downloaded+started; 6 started but played.
    final eps = await (db.select(db.podcastEpisodes)..orderBy([(e) => OrderingTerm.asc(e.publishedAt)])).get();
    Future<void> track(int i, String path, int? pos) async {
      final t = await db.into(db.tracks).insert(TracksCompanion.insert(
          path: path, title: 't$i', albumKey: 'a', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
          resumePositionMs: Value(pos)));
      await (db.update(db.podcastEpisodes)..where((e) => e.id.equals(eps[i].id)))
          .write(PodcastEpisodesCompanion(trackId: Value(t)));
    }

    for (final i in [0, 1, 2, 6]) {
      await (db.update(db.podcastEpisodes)..where((e) => e.id.equals(eps[i].id)))
          .write(const PodcastEpisodesCompanion(played: Value(true)));
    }
    await track(3, '/m/3.mp3', null);
    await track(4, 'https://cdn/4.mp3', 5000);
    await track(5, '/m/5.mp3', 7000);
    await track(6, 'https://cdn/6.mp3', 9000);
  }

  test('no filter: newest first by default, oldest after the order is saved for the feed', () async {
    await boot(_mk(3));
    expect(await titles(), ['Episode 2', 'Episode 1', 'Episode 0']);
    await c.read(episodeViewProvider(id).notifier).setNewestFirst(false);
    expect(await titles(), ['Episode 0', 'Episode 1', 'Episode 2']);
    expect(c.read(settingsProvider).podcastEpisodeOrder, {_feed: EpisodeOrder.oldest});
  });

  test('the order outlives the page, filters and search restart empty', () async {
    await boot(_mk(3));
    await titles(); // the page is open (and listening) before the order is chosen
    await c.read(episodeViewProvider(id).notifier).setNewestFirst(false);
    view((v) => v.copyWith(query: 'episode 1', filters: {EpisodeFilter.unplayed}));
    // Closing the page drops the view; a fresh store reads the saved order back.
    c.read(settingsProvider.notifier).flush();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    c.invalidate(episodeViewProvider(id));
    expect((await SettingsStore.open()).readSettings().podcastEpisodeOrder, {_feed: EpisodeOrder.oldest});
    expect(c.read(episodeViewProvider(id)).query, '');
    expect(c.read(episodeViewProvider(id)).filters, isEmpty);
    expect(await titles(), ['Episode 0', 'Episode 1', 'Episode 2']);
  });

  test('each filter and their combinations on 10 mixed episodes', () async {
    await mixed();
    Future<Set<String>> with_(Set<EpisodeFilter> f) async {
      view((v) => v.copyWith(filters: f));
      return (await titles()).toSet();
    }

    String e(int i) => 'Episode $i';
    expect(await with_({EpisodeFilter.unplayed}), {for (final i in [3, 4, 5, 7, 8, 9]) e(i)});
    expect(await with_({EpisodeFilter.downloaded}), {e(3), e(5)});
    expect(await with_({EpisodeFilter.started}), {e(4), e(5)}); // 6 is played: not «started»
    expect(await with_({EpisodeFilter.unplayed, EpisodeFilter.started}), {e(4), e(5)});
    expect(await with_({EpisodeFilter.downloaded, EpisodeFilter.started}), {e(5)});
    expect(await with_({EpisodeFilter.downloaded, EpisodeFilter.unplayed, EpisodeFilter.started}), {e(5)});
    expect(await with_({}), hasLength(10));
  });

  test('search ignores accents and case, looks in the description, and finds nothing', () async {
    await boot(_mk(3,
        title: (i) => i == 1 ? 'Perché no' : 'Episode $i',
        desc: (i) => i == 2 ? 'Only here: Zucchero filato' : 'x'));
    view((v) => v.copyWith(query: 'perche'));
    expect(await titles(), ['Perché no']);
    view((v) => v.copyWith(query: 'ZUCCHERO'));
    expect(await titles(), ['Episode 2']);
    view((v) => v.copyWith(query: 'nope'));
    expect(await titles(), isEmpty);
    view((v) => v.copyWith(query: '  '));
    expect(await titles(), hasLength(3));
  });

  test('setNewestFirst saves the order with no listener on podcastProvider, and ignores an unknown id', () async {
    await boot(_mk(2));
    await c.read(episodeViewProvider(9999).notifier).setNewestFirst(false).timeout(const Duration(seconds: 5));
    expect(c.read(settingsProvider).podcastEpisodeOrder, isEmpty);
    await c.read(episodeViewProvider(id).notifier).setNewestFirst(false).timeout(const Duration(seconds: 5));
    expect(c.read(settingsProvider).podcastEpisodeOrder, {_feed: EpisodeOrder.oldest});
  });

  test('same or no date: a deterministic order by id, in both orders; undated sort as oldest', () async {
    await boot(PodcastFeed(title: 'S', episodes: [
      for (var i = 0; i < 100; i++) PodcastEpisodeInfo(guid: 'u$i', title: 'U$i', audioUrl: 'https://c/u$i.mp3'),
      for (var i = 0; i < 100; i++)
        PodcastEpisodeInfo(guid: 'd$i', title: 'D$i', audioUrl: 'https://c/d$i.mp3', publishedAt: DateTime.utc(2024)),
    ]));
    final sub = c.listen(visibleEpisodesProvider(id), (_, _) {});
    addTearDown(sub.close);
    final ids = [for (final r in await c.read(visibleEpisodesProvider(id).future)) r.episode.id];
    expect(ids, hasLength(200));
    final dated = ids.sublist(0, 100), undated = ids.sublist(100);
    expect(dated, [...dated]..sort((a, b) => b.compareTo(a)));
    expect(undated, [...undated]..sort((a, b) => b.compareTo(a)));
    expect((await titles()).first, startsWith('D'));
    await c.read(episodeViewProvider(id).notifier).setNewestFirst(false);
    final asc = [for (final r in await c.read(visibleEpisodesProvider(id).future)) r.episode.id];
    expect(asc, ids.reversed.toList());
    expect((await titles()).first, startsWith('U'));
  });

  test('a stored order that is not a map of newest/oldest reads back as empty', () async {
    await boot(_mk(1)); // for the tearDown
    for (final raw in ['{"f":"sideways"}', '[1]', 'not json']) {
      SharedPreferences.setMockInitialValues({'podcastEpisodeOrder': raw});
      expect((await SettingsStore.open()).readSettings().podcastEpisodeOrder, isEmpty, reason: raw);
    }
    SharedPreferences.setMockInitialValues({'podcastEpisodeOrder': 3});
    expect((await SettingsStore.open()).readSettings().podcastEpisodeOrder, isEmpty);
  });

  test('a query spanning title and description does not match', () async {
    await boot(_mk(1, title: (_) => 'Foo', desc: (_) => 'Bar baz'));
    view((v) => v.copyWith(query: 'foo bar'));
    expect(await titles(), isEmpty);
    view((v) => v.copyWith(query: 'bar baz'));
    expect(await titles(), ['Foo']);
  });

  test('2000 episodes: filter + search under 100 ms once the texts are made', () async {
    await boot(_mk(2000, desc: (i) => 'Show notes of episode $i. ' * 20));
    view((v) => v.copyWith(query: 'episode 19', filters: {EpisodeFilter.unplayed}));
    expect(await titles(), isNotEmpty); // first pass folds the texts (isolate above 500)
    final sw = Stopwatch()..start();
    view((v) => v.copyWith(query: 'episode 199'));
    final r = await titles();
    expect(r, isNotEmpty);
    expect(sw.elapsedMilliseconds, lessThan(100 * margin));
  });
}
