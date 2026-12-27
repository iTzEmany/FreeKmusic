import 'dart:async';

import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/providers/connectivity_providers.dart';
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/podcast_providers.dart';
import 'package:codecore/providers/ui_providers.dart';
import 'package:codecore/services/online/net/http_client.dart';
import 'package:codecore/services/podcast/podcast_service.dart';
import 'package:codecore/ui/screens/podcast/liked_episodes_screen.dart';
import 'package:codecore/ui/screens/podcast/podcasts_screen.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/providers/podcast_ops.dart';
import 'package:codecore/ui/screens/podcast/podcast_refresh_banners.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

/// Any request is a failure of the page.
class _NoWeb implements WebClient {
  var asked = 0;
  @override
  Future<Object?> getJson(String url, {Map<String, String>? query, CancelToken? cancel, bool strict = false}) async {
    asked++;
    return null;
  }

  @override
  Future<List<int>?> getBytes(String url, {int maxBytes = 5 * 1024 * 1024, CancelToken? cancel}) async {
    asked++;
    return null;
  }
}

/// Lets the database and the streams answer until [shown] is on screen.
Future<void> _see(WidgetTester tester, Finder shown) => pumpUntil(
  tester,
  () => shown.evaluate().isNotEmpty,
  step: const Duration(milliseconds: 300),
  reason: '$shown',
);

PodcastFeed _feed(String title, List<String> episodes) => PodcastFeed(
  title: title,
  episodes: [
    for (final (i, e) in episodes.indexed)
      PodcastEpisodeInfo(
        guid: e,
        title: e,
        audioUrl: 'https://x/$e.mp3',
        publishedAt: DateTime.utc(2026, 1, 1 + i),
      ),
  ],
);

class _BrokenOps extends PodcastOps {
  _BrokenOps(super.ref);

  @override
  Future<RefreshReport> refreshAll({void Function(int, int, String)? onProgress}) async => throw StateError('db');
}

// Changed by 270.8: names and texts of the glossary.
void main() {
  late Harness h;
  late _NoWeb web;
  late List<String> fetched;
  Completer<void>? gate;

  Future<void> open(
    WidgetTester tester, {
    Map<String, List<String>> shows = const {},
    List<Override> extra = const [],
    Finder? ready,
    Future<void> Function(PodcastRepository repo)? seed,
  }) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 1);
    final repo = PodcastRepository(h.db);
    for (final e in shows.entries) {
      await repo.subscribe('https://x/${e.key}', _feed(e.key, e.value), now: 1);
    }
    if (seed != null) await seed(repo);
    web = _NoWeb();
    fetched = [];
    // Every feed fails: it is not RSS.
    final service = PodcastService(
      repo: repo,
      fetch: (url) async {
        fetched.add(url);
        await gate?.future;
        return url;
      },
      parse: (text) async => throw const FormatException('not rss'),
      web: web,
    );
    await h.pump(
      tester,
      const PodcastsScreen(),
      extraOverrides: [podcastServiceProvider.overrideWithValue(service), ...extra],
    );
    // The page has read its database once a state of it shows.
    await _see(tester, ready ?? (shows.isEmpty ? find.byType(FilledButton) : find.byKey(const ValueKey('sort-button'))));
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

  testWidgets('empty: opening asks nothing and «Cerca podcast» leads to Search › Podcast', (tester) async {
    await open(tester);
    expect(find.text('Non segui ancora nessun podcast.'), findsOneWidget);
    expect(fetched, isEmpty);
    expect(web.asked, 0);
    await tester.tap(find.widgetWithText(FilledButton, 'Cerca podcast'));
    await tester.pump();
    expect(container(tester).read(searchSectionProvider), SearchSection.podcast);
    await h.dispose(tester);
  });

  testWidgets('a read error says so, with «Riprova» and the log', (tester) async {
    await open(
      tester,
      extra: [podcastsProvider.overrideWith((ref) => Stream.error(StateError('db')))],
      ready: find.text('Non riesco a leggere i tuoi podcast'),
    );
    expect(find.text('Non riesco a leggere i tuoi podcast'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Riprova'), findsOneWidget);
    expect(find.text('Il database non risponde. Il problema è stato annotato nel File di diagnostica.'), findsOneWidget);
    expect(find.text('Apri il Registro'), findsNothing); // «Esporta diagnostica» is release only
    await h.dispose(tester);
  });

  testWidgets('offline: the saved shows stay, «Aggiorna» is off', (tester) async {
    await open(
      tester,
      shows: {'Alpha': ['Uno']},
      extra: [offlineProvider.overrideWith((ref) => Stream.value(true))],
    );
    expect(find.text('Sei offline.'), findsOneWidget);
    expect(find.text('Alpha'), findsWidgets);
    expect(tester.widget<IconButton>(find.byKey(const ValueKey('refresh-all'))).onPressed, isNull);
    await h.dispose(tester);
  });

  testWidgets('a refresh shows which show is read, then two that fail get a banner', (tester) async {
    gate = Completer<void>();
    addTearDown(() => gate = null);
    await open(tester, shows: {'Alpha': ['Uno'], 'Beta': ['Due']});
    await tester.tap(find.byKey(const ValueKey('refresh-all')));
    await _see(tester, find.text('1 di 2, Alpha'));
    gate!.complete();
    await _see(tester, find.text('2 podcast non si aggiornano'));
    expect(find.text('2 podcast non si aggiornano'), findsOneWidget);
    expect(find.text('Feed non raggiungibile'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('retry-failed')));
    await pumpUntil(tester, () => fetched.length == 4);
    await _see(tester, find.text('2 podcast non si aggiornano'));
    expect(fetched, hasLength(4));
    await h.dispose(tester);
  });

  testWidgets('the search looks only among the followed shows and offers Search for the rest', (tester) async {
    await open(tester, shows: {'Alpha': ['Uno']});
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await _see(tester, find.text('Nessun podcast seguito con «zzz»'));
    expect(find.text('Nessun podcast seguito con «zzz»'), findsOneWidget);
    expect(find.byKey(const ValueKey('liked-entry')), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Cerca «zzz» in Podcast'));
    await tester.pump();
    // Search › Podcast takes it and runs the search by itself (podcast_discover_test).
    expect(container(tester).read(podcastPrefillProvider), 'zzz');
    expect(container(tester).read(searchSectionProvider), SearchSection.podcast);
    expect(fetched, isEmpty);
    await h.dispose(tester);
  });

  testWidgets('new episodes on top; the heart of one says where it goes, «Apri» shows it there', (tester) async {
    await open(tester, shows: {'Alpha': ['Vecchio', 'Nuovo']});
    await _see(tester, find.text('Nuovi episodi'));
    await tester.longPress(find.byKey(const ValueKey('new-episode-2')));
    await _see(tester, find.text('Aggiungi ai preferiti'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aggiungi ai preferiti'));
    await _see(tester, find.text('Episodio tra quelli che ti piacciono'));
    // Not pumpAndSettle: it would run the snackbar's countdown to its end.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Episodio tra quelli che ti piacciono'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('open-liked')));
    await _see(tester, find.text('1 episodio'));
    expect(find.byType(LikedEpisodesScreen), findsOneWidget);
    expect(find.descendant(of: find.byType(LikedEpisodesScreen), matching: find.text('Nuovo')), findsOneWidget);
    expect(web.asked, 0);
    await h.dispose(tester);
  });

  testWidgets('a text typed, then the last show unfollowed: the liked episodes and the field stay', (tester) async {
    await open(tester, shows: {'Alpha': ['Uno']}, seed: (repo) async {
      final t = (await repo.playableTrack((await repo.episodeByGuid(1, 'Uno'))!.id))!;
      await TrackWriteRepository(h.db).setFavorite(t.id, true);
    });
    final repo = PodcastRepository(h.db);
    await tester.enterText(find.byType(TextField), 'alp');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(() => repo.setFollowed(1, false));
    await _see(tester, find.text('Non segui ancora nessun podcast.'));
    expect(find.byKey(const ValueKey('liked-entry')), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('opening the page runs the local maintenance', (tester) async {
    var runs = 0;
    await open(tester, extra: [
      podcastMaintenanceProvider.overrideWith((ref) async => ++runs),
    ]);
    expect(runs, 1);
    await h.dispose(tester);
  });

  testWidgets('a refresh that throws is logged and leaves no progress banner', (tester) async {
    final logged = <String>[];
    final print = debugPrint;
    debugPrint = (m, {wrapWidth}) => logged.add(m ?? '');
    addTearDown(() => debugPrint = print);
    await open(tester, shows: {'Alpha': ['Uno']}, extra: [
      podcastOpsProvider.overrideWith(_BrokenOps.new),
    ]);
    await tester.tap(find.byKey(const ValueKey('refresh-all')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    debugPrint = print;
    expect(logged.where((m) => m.contains('podcast refresh all failed')), hasLength(1));
    expect(find.byType(RefreshProgressBanner), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the menu of a new episode, dismissed, makes no library row', (tester) async {
    await open(tester, shows: {'Alpha': ['Uno']});
    await _see(tester, find.text('Nuovi episodi'));
    final before = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await tester.longPress(find.byKey(const ValueKey('new-episode-1')));
    await _see(tester, find.text('Aggiungi ai preferiti'));
    final after = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    expect(after, hasLength(before!.length));
    await h.dispose(tester);
  });
}
