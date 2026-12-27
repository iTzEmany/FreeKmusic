import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/constants.dart' show kEnableYoutube;
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/providers/podcast_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/ui_providers.dart';
import 'package:codecore/ui/screens/podcast/podcast_category_screen.dart';
import 'package:codecore/ui/screens/podcast/podcast_preview_screen.dart';
import 'package:codecore/services/online/net/http_client.dart';
import 'package:codecore/services/online/catalog/ytm_podcasts.dart';
import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/services/podcast/podcast_service.dart';
import 'package:codecore/services/podcast/ytm_podcast_sync.dart';
import 'package:codecore/ui/screens/search/search_podcast_section.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Object _fixture(String name) => jsonDecode(File('test/fixtures/$name.json').readAsStringSync()) as Object;

/// Answers by address: the Apple fixtures, or whatever a test put in [answers].
class _Web implements WebClient {
  final answers = <String, Object?>{};
  bool down = false;
  Future<void>? gate, slowFeed;
  final asked = <String>[];

  @override
  Future<Object?> getJson(String url, {Map<String, String>? query, CancelToken? cancel, bool strict = false}) async {
    asked.add(url);
    if (url.contains('lookup')) await gate;
    if (down) throw WebUnavailableException(url, 503);
    for (final e in answers.entries) {
      if (url.contains(e.key)) return e.value;
    }
    return switch (url) {
      final u when u.contains('ws/genres') => _fixture('podcast/apple_genres'),
      final u when u.contains('toppodcasts') => _fixture('apple_top_podcasts_it'),
      final u when u.contains('lookup') => _fixture('apple_lookup'),
      final u when u.contains('/search') => _fixture('apple_search_it_comedy'),
      _ => null,
    };
  }

  @override
  Future<List<int>?> getBytes(String url, {int maxBytes = 5 * 1024 * 1024, CancelToken? cancel}) async => null;
}

class _Ytm implements YtmPodcasts {
  var hits = <YtmShowHit>[];
  var asked = 0;
  bool fail = false;
  @override
  Future<List<YtmShowHit>> searchShows(String query, {String hl = 'en', CancelToken? cancel}) async {
    asked++;
    if (fail) throw StateError('down');
    return hits;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Sync implements YtmPodcastSync {
  _Sync(this.repo);
  @override
  final PodcastRepository repo;
  @override
  Future<int> subscribe(String showId) => repo.subscribe(
        'ytm:$showId',
        const PodcastFeed(title: 'Tintoria', author: 'OnePodcast - The Comedy Club', episodes: []),
        now: 1,
        source: kPodcastSourceYtm,
        sourceId: showId,
      );

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

// Changed by 270.8: names and texts of the glossary.
void main() {
  late Harness h;
  late PodcastRepository repo;
  late _Web web;
  late _Ytm ytm;
  final feeds = <String, PodcastFeed>{};

  Future<void> open(WidgetTester tester, {Future<void> Function()? before}) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 1);
    repo = PodcastRepository(h.db);
    web = _Web();
    ytm = _Ytm();
    feeds.clear();
    await tester.runAsync(() async => before?.call());
    final service = PodcastService(
      repo: repo,
      fetch: (url) async {
        await web.slowFeed;
        return url;
      },
      parse: (text) async => feeds[text] ?? (throw const FormatException('not rss')),
      web: web,
      searchLimiter: RateLimiter(minGap: Duration.zero),
    );
    await h.pump(tester, const Scaffold(body: SearchPodcastSection(bar: null, oneRow: false)), extraOverrides: [
      podcastServiceProvider.overrideWithValue(service),
      ytmPodcastsProvider.overrideWithValue(ytm),
      ytmPodcastSyncProvider.overrideWithValue(_Sync(repo)),
    ]);
    await _settle(tester);
  }

  Future<void> search(WidgetTester tester, String term) async {
    await tester.enterText(find.byType(TextField), term);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await _settle(tester);
  }

  Future<void> subscribeTo(String title, String author, {String url = 'https://x/f'}) =>
      repo.subscribe(url, PodcastFeed(title: title, author: author, episodes: const []), now: 1);

  group('discovery in Search', () {
    Finder place(String id) => find.byKey(ValueKey('listing-apple-$id'));

    testWidgets('«Nel mondo» by default: ten stores, the followed show ticked, no «Segui» on the cells', (tester) async {
      final sem = tester.ensureSemantics();
      await open(tester, before: () => subscribeTo('Lo Zoo di 105', 'Radio 105'));
      expect(web.asked.where((u) => u.contains('toppodcasts')), hasLength(10));
      expect(find.textContaining('Raccolta da 10 paesi, aggiornata'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Numero \d, Lo Zoo di 105, Radio 105, Già seguito$')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Numero 1, ')), findsOneWidget);
      expect(find.text('Segui'), findsNothing);
      sem.dispose();
      await h.dispose(tester);
    });

    testWidgets('a country chip saves the choice and asks only that store', (tester) async {
      await open(tester);
      web.asked.clear();
      await tester.tap(find.byKey(const ValueKey('podcast-country-GB')));
      await _settle(tester);
      expect(web.asked.where((u) => u.contains('toppodcasts')), [contains('/gb/rss/toppodcasts/limit=50/')]);
      final box = ProviderScope.containerOf(tester.element(find.byType(SearchPodcastSection)));
      expect(box.read(settingsProvider).podcastChartCountry, 'GB');
      expect(find.textContaining('Raccolta da'), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('the first place paints on its own sheet, never over the header it scrolls under', (tester) async {
      await open(tester);
      final ink = find.byType(Ink).first;
      final sheet = tester.element(ink).findAncestorWidgetOfExactType<Material>();
      expect(find.ancestor(of: find.byWidget(sheet!), matching: find.byType(CustomScrollView)), findsWidgets);
      await h.dispose(tester);
    });

    testWidgets('on a phone a finger drags the country chips to «Altri paesi…»', (tester) async {
      await open(tester);
      tester.view.physicalSize = const Size(360, 780);
      await _settle(tester);
      final more = find.byKey(const ValueKey('podcast-country-more'));
      expect(tester.getTopRight(more).dx, greaterThan(360));
      final before = tester.getTopRight(more).dx;
      await tester.drag(find.byKey(const ValueKey('podcast-country-world')), const Offset(-300, 0));
      await _settle(tester);
      expect(tester.getTopRight(more).dx, lessThan(before - 200));
      await h.dispose(tester);
    });

    testWidgets('«Altri paesi…» asks nothing by itself; a country picked there gets its chip', (tester) async {
      await open(tester);
      web.asked.clear();
      await tester.ensureVisible(find.byKey(const ValueKey('podcast-country-more')));
      await tester.tap(find.byKey(const ValueKey('podcast-country-more')));
      await _settle(tester);
      expect(web.asked, isEmpty);
      await tester.tap(find.text('Germania'));
      await _settle(tester);
      expect(find.byKey(const ValueKey('podcast-country-DE')), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('a category tile opens its own numbered chart', (tester) async {
      await open(tester);
      web.answers['genre=1303'] = {
        'feed': {
          'entry': {
            'id': {'attributes': {'im:id': '7'}},
            'im:name': {'label': 'Solo comici'},
            'im:artist': {'label': 'Qualcuno'},
          },
        },
      };
      web.asked.clear();
      await tester.scrollUntilVisible(find.byKey(const ValueKey('genre-1303')), 200, scrollable: find.byType(Scrollable).last);
      await tester.ensureVisible(find.byKey(const ValueKey('genre-1303')));
      await _settle(tester);
      await tester.tap(find.byKey(const ValueKey('genre-1303')));
      await _settle(tester);
      expect(find.byType(PodcastCategoryScreen), findsOneWidget);
      expect(find.text('Comicità'), findsOneWidget);
      expect(find.text('Solo comici'), findsOneWidget);
      // One store only: never the ten of «Nel mondo».
      expect(web.asked.where((u) => u.contains('toppodcasts')), hasLength(1));
      await h.dispose(tester);
    });

    testWidgets('a chart that does not answer says so and «Riprova» brings it back', (tester) async {
      await open(tester, before: () async {});
      web.down = true;
      await tester.tap(find.byKey(const ValueKey('podcast-country-US')));
      await _settle(tester);
      expect(find.textContaining('La classifica non risponde'), findsOneWidget);
      web.down = false;
      await tester.tap(find.text('Riprova'));
      await _settle(tester);
      expect(find.textContaining('La classifica non risponde'), findsNothing);
      expect(find.text('Lo Zoo di 105'), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('a text sent from Library is searched by itself', (tester) async {
      await open(tester);
      ProviderScope.containerOf(tester.element(find.byType(SearchPodcastSection)))
          .read(podcastPrefillProvider.notifier)
          .set('tintoria');
      await _settle(tester);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'tintoria');
      expect(web.asked.where((u) => u.contains('/search')), hasLength(1));
      expect(find.text('Tintoria'), findsWidgets);
      await h.dispose(tester);
    });

    testWidgets('a place tapped opens the preview', (tester) async {
      await open(tester);
      await tester.tap(place('1591647170'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(PodcastPreviewScreen), findsOneWidget);
      await _settle(tester);
      await h.dispose(tester);
    });
  });

  testWidgets('a result row gone while following: the message still comes and the button stays off', (tester) async {
    final gate = Completer<void>();
    await open(tester);
    web.gate = gate.future;
    ytm.hits = const [];
    feeds['https://x/gate'] = const PodcastFeed(title: 'Lenta', episodes: []);
    web.answers['/search'] = {
      'results': [
        {'collectionName': 'Lenta', 'feedUrl': 'https://x/gate'},
      ],
    };
    web.slowFeed = gate.future;
    await search(tester, 'lenta');
    await tester.tap(find.byKey(const ValueKey('subscribe-apple-https://x/gate')));
    await tester.pump();
    await search(tester, 'altro');
    await search(tester, 'lenta');
    expect(tester.widget<OutlinedButton>(find.byKey(const ValueKey('subscribe-apple-https://x/gate'))).onPressed, isNull);
    gate.complete();
    await _settle(tester);
    expect(find.text('Ora segui «Lenta»'), findsOneWidget);
    await h.dispose(tester);
  });

  group('search', () {
    testWidgets('Apple and YouTube Music merged, one row per show, each with its origin', (tester) async {
      await open(tester);
      ytm.hits = const [
        YtmShowHit(id: 'MPSPa', title: 'tintoria!', author: 'OnePodcast - The Comedy Club'),
        YtmShowHit(id: 'MPSPb', title: 'Solo su YouTube', author: 'Rai'),
      ];
      await search(tester, 'tintoria');
      expect(find.text('Tintoria'), findsOneWidget, reason: 'same title and author: kept once');
      expect(find.text('Solo su YouTube'), findsOneWidget);
      expect(find.text('Apple Podcasts'), findsNWidgets(3));
      expect(find.text('YouTube Music'), findsOneWidget);
      await h.dispose(tester);
    }, skip: !kEnableYoutube);

    testWidgets('the same show twice keeps the one already followed', (tester) async {
      await open(tester, before: () async {
        await _Sync(repo).subscribe('MPSPa');
      });
      ytm.hits = const [YtmShowHit(id: 'MPSPa', title: 'Tintoria', author: 'OnePodcast - The Comedy Club')];
      await search(tester, 'tintoria');
      expect(find.byKey(const ValueKey('subscribed-ytm-MPSPa')), findsOneWidget);
      expect(find.text('Tintoria'), findsOneWidget);
      expect(find.text('Già seguito'), findsOneWidget);
      await h.dispose(tester);
    }, skip: !kEnableYoutube);

    testWidgets('a YouTube Music row subscribes through the YouTube Music sync and turns «Già seguito»', (tester) async {
      await open(tester);
      ytm.hits = const [YtmShowHit(id: 'MPSPz', title: 'Solo su YouTube', author: 'Rai')];
      await search(tester, 'rai');
      await tester.tap(find.byKey(const ValueKey('subscribe-ytm-MPSPz')));
      await _settle(tester);
      expect(find.byKey(const ValueKey('subscribed-ytm-MPSPz')), findsOneWidget);
      await h.dispose(tester);
    }, skip: !kEnableYoutube);

    testWidgets('lite build: Apple only, YouTube Music never asked and never named', (tester) async {
      await open(tester);
      await search(tester, 'tintoria');
      expect(ytm.asked, 0);
      expect(find.text('YouTube Music'), findsNothing);
      expect(find.text('Apple Podcasts'), findsNWidgets(3));
      await h.dispose(tester);
    }, skip: kEnableYoutube);

    testWidgets('both sources failing gives the network error with «Riprova»', (tester) async {
      await open(tester);
      web.down = true;
      ytm.fail = true;
      await search(tester, 'tintoria');
      expect(find.text('Non riesco a raggiungere il server. Controlla la connessione e riprova.'), findsOneWidget);
      expect(find.text('Riprova'), findsOneWidget);
      await h.dispose(tester);
    });
  });

  testWidgets('a11y: every control is labelled and at least 48 dp', (tester) async {
    final sem = tester.ensureSemantics();
    try {
      await open(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      expect(tester.getSize(find.byKey(const ValueKey('listing-apple-1591647170'))).height, greaterThanOrEqualTo(48));
      await search(tester, 'tintoria');
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await h.dispose(tester);
    } finally {
      sem.dispose();
    }
  });
}
