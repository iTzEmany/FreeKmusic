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
  }) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 1);
    final repo = PodcastRepository(h.db);
    for (final e in shows.entries) {
      await repo.subscribe('https://x/${e.key}', _feed(e.key, e.value), now: 1);
    }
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
    expect(find.widgetWithText(OutlinedButton, 'Apri il Registro'), findsOneWidget);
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
}
