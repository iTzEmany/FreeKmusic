import 'package:dio/dio.dart' show CancelToken;
import 'package:codecore/ui/screens/online/online_playlist_screen.dart';
import 'package:codecore/services/online/catalog/external_links.dart';
import 'package:codecore/services/online/catalog/external_collection.dart';
import 'package:codecore/services/online/catalog/collection_matcher.dart';
import 'package:codecore/providers/online_collection_providers.dart';
import 'package:codecore/data/db/app_database.dart' show Track;
import 'dart:async';

import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/smart_search_providers.dart';
import 'package:codecore/services/online/search/merge_results.dart';
import 'package:codecore/services/online/search/query_intent.dart';
import 'package:codecore/services/online/search/query_match.dart' show MediaKind;
import 'package:codecore/services/online/search/smart_search.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/ui/screens/online/album_card.dart';
import 'package:codecore/ui/screens/online/artist_card.dart';
import 'package:codecore/ui/screens/online/online_album_screen.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/ui/screens/youtube/online_results.dart';
import 'package:codecore/ui/screens/youtube/online_results_sections.dart' show SourceFilter;
import 'package:codecore/ui/widgets/segmented_blocks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:codecore/providers/selection_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_ytm.dart';
import '../support/fake_youtube.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 60)),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

SmartResult _song(
  String id,
  String title, {
  String artistId = 'UCpf',
  bool hasVideo = false,
}) => SmartResult(
  primary: ytmSong(id, title, seconds: 200, artistId: artistId),
  sources: {MediaKind.ytmSong, if (hasVideo) MediaKind.ytVideo},
  alternatives: hasVideo
      ? [
          YtResult(
            id: '$id-v',
            title: '$title (Official Video)',
            channel: 'Pink Floyd',
            duration: null,
          ),
        ]
      : const [],
  confidence: 0.9,
  hasVideo: hasVideo,
);

SmartResult _video(String id, String title) => SmartResult(
  primary: YtResult(
    id: id,
    title: title,
    channel: 'Chan',
    duration: const Duration(minutes: 3),
  ),
  sources: {MediaKind.ytVideo},
  alternatives: const [],
  confidence: 0.7,
  hasVideo: false,
);

SmartSearchState _state({
  List<SmartResult> best = const [],
  List<SmartResult> others = const [],
  TopCard? card,
  SearchIntent intent = SearchIntent.songs,
  Set<MediaKind> pending = const {},
  List<SearchNotice> notices = const [],
  bool noneSure = false,
  Object? error,
}) => SmartSearchState(
  query: 'pink floyd',
  best: best,
  others: others,
  card: card,
  intent: intent,
  pending: pending,
  notices: notices,
  noneSure: noneSure,
  error: error,
);

class _EnqueueSpy implements PlayerController {
  final calls = <String>[];
  @override
  bool inJam = true;
  @override
  Future<void> enqueueOnline(YtResult r) async => calls.add(r.id);
  @override
  bool get jamQueueFull => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _PlaySpy implements PlayerController {
  final played = <String>[];
  @override
  bool inJam = false;
  @override
  Future<bool?> playFromSearch({Track? track, YtResult? online}) async {
    played.add(online!.id);
    return false;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FailingYoutube extends FakeYoutube {
  @override
  Future<List<YtResult>> search(String query) async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    throw const YtException(YtErrorKind.network, 'timed out');
  }
}

const _pink = YtmArtistRef(
  id: 'UCpf',
  name: 'Pink Floyd',
  audience: '25.9M monthly audience',
);

void main() {
  late StreamController<SmartSearchState> engine;
  late List<SmartSearchRequest> requests;
  late List<Override> overrides;

  Future<Harness> open(
    WidgetTester tester, {
    int submitted = 1,
    Widget? page,
    List<Override> more = const [],
  }) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    engine = StreamController<SmartSearchState>.broadcast();
    addTearDown(engine.close);
    requests = [];
    overrides = [
      smartSearchProvider.overrideWith((ref, request) {
        requests.add(request);
        return engine.stream;
      }),
      ...more,
    ];
    await h.pump(
      tester,
      page ??
          Scaffold(
            body: OnlineResults(query: 'pink floyd', submitted: submitted),
          ),
      extraOverrides: overrides,
    );
    return h;
  }

  Future<void> emit(WidgetTester tester, SmartSearchState s) async {
    engine.add(s);
    await _settle(tester);
  }

  testWidgets('Ctrl+click on a result picks it instead of playing (156.6)', (tester) async {
    final h = await open(tester);
    await emit(tester, _state(best: [_song('s0', 'Song 0'), _song('s1', 'Song 1')]));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(find.text('Song 0'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await _settle(tester);
    expect(h.handler.queueIds, isEmpty);
    // A picked list: a plain click picks the next one too, still no play.
    await tester.tap(find.text('Song 1'));
    await _settle(tester);
    expect(h.handler.queueIds, isEmpty);
    await h.dispose(tester);
  });

  testWidgets('Shift+click picks only the shown rows between the anchor and the row', (tester) async {
    final h = await open(tester);
    await emit(
      tester,
      _state(best: [
        _song('s0', 'Song 0'),
        _video('v1', 'Clip 1'),
        _song('s2', 'Song 2'),
        _video('v3', 'Clip 3'),
        _song('s4', 'Song 4'),
      ]),
    );
    await _tapFilter(tester, 'YouTube Music');
    await _settle(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(find.text('Song 0'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await _settle(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.tap(find.text('Song 4'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await _settle(tester);
    final c = ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
    expect(c.read(selectionProvider(SelectionKey.online.key)).orderedIds, [0, 2, 4]);
    await h.dispose(tester);
  });

  testWidgets('the last row scrolls above the dock and can be tapped', (tester) async {
    final h = await open(
      tester,
      page: Scaffold(
        extendBody: true,
        bottomNavigationBar: const SizedBox(key: ValueKey('dock'), height: 130),
        body: const OnlineResults(query: 'pink floyd', submitted: 1),
      ),
    );
    await emit(
      tester,
      _state(best: [for (var i = 0; i < 12; i++) _song('s$i', 'Song $i')]),
    );
    await tester.fling(find.byType(ListView), const Offset(0, -2000), 3000);
    await _settle(tester);
    final last = find.text('Song 11');
    final dockTop = tester.getTopLeft(find.byKey(const ValueKey('dock'))).dy;
    expect(tester.getBottomLeft(last).dy, lessThanOrEqualTo(dockTop));
    await h.dispose(tester);
  });

  testWidgets(
    '«Altri risultati» stays closed until it is tapped, then lists its rows',
    (tester) async {
      final h = await open(tester);
      await emit(
        tester,
        _state(
          best: [_song('a', 'Mother')],
          others: [_song('b', 'Mother (Live)'), _song('c', 'Time')],
        ),
      );
      expect(find.text('Migliori risultati'), findsOneWidget);
      expect(find.text('Mother'), findsOneWidget);
      expect(find.text('Altri risultati (2)'), findsOneWidget);
      expect(find.text('Mother (Live)'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('others-chip')));
      await _settle(tester);
      expect(find.text('Mother (Live)'), findsOneWidget);
      expect(find.text('Time'), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'the source filter hides the rows that are only a video, without a new request',
    (tester) async {
      final h = await open(tester);
      await emit(
        tester,
        _state(best: [_song('a', 'Mother'), _video('v', 'Mother clip')]),
      );
      expect(find.text('Mother clip'), findsOneWidget);

      await _tapFilter(tester, 'YouTube Music');
      await _settle(tester);
      expect(find.text('Mother'), findsOneWidget);
      expect(find.text('Mother clip'), findsNothing);

      await _tapFilter(tester, 'YouTube');
      await _settle(tester);
      expect(find.text('Mother clip'), findsOneWidget);
      expect(find.text('Mother'), findsNothing);

      await _tapFilter(tester, 'Tutte');
      await _settle(tester);
      expect(find.text('Mother'), findsOneWidget);
      expect(
        requests,
        hasLength(1),
        reason: 'a filter only looks at what already arrived',
      );
      await h.dispose(tester);
    },
  );

  testWidgets(
    'a search that is just the artist: big card, then «Brani di» with their songs only',
    (tester) async {
      final h = await open(tester);
      await emit(
        tester,
        _state(
          card: const TopArtist(_pink),
          intent: SearchIntent.artistPage,
          best: [
            _song('o', 'Cover by someone else', artistId: 'UCother'),
            _song('m', 'Mother'),
          ],
        ),
      );
      expect(tester.widget<ArtistCard>(find.byType(ArtistCard)).large, isTrue);
      expect(find.text('Brani di Pink Floyd'), findsOneWidget);
      // «Mother» (his) comes before the song of another artist, which is under «Migliori risultati».
      expect(
        tester.getTopLeft(find.text('Mother')).dy,
        lessThan(tester.getTopLeft(find.text('Cover by someone else')).dy),
      );
      expect(find.text('Migliori risultati'), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'an artist with more words gets the small card; an album gets its own card',
    (tester) async {
      var h = await open(tester);
      await emit(
        tester,
        _state(
          card: const TopArtist(_pink),
          intent: SearchIntent.artistAndSongs,
          best: [_song('m', 'Mother')],
        ),
      );
      expect(tester.widget<ArtistCard>(find.byType(ArtistCard)).large, isFalse);
      expect(find.text('Brani di Pink Floyd'), findsNothing);
      await h.dispose(tester);

      h = await open(tester);
      await emit(
        tester,
        _state(
          card: const TopAlbum(
            YtmRelease(
              browseId: 'MPREb_x',
              title: 'The Wall',
              subtitle: '1979',
            ),
            _pink,
          ),
          intent: SearchIntent.album,
          best: [_song('m', 'Mother')],
        ),
      );
      expect(find.byType(AlbumCard), findsOneWidget);
      expect(find.text('The Wall'), findsOneWidget);
      expect(find.text('Album, Pink Floyd, 1979'), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'a source that arrives late does not move the rows already shown',
    (tester) async {
      final h = await open(tester);
      final a = _song('a', 'Mother'), b = _song('b', 'Time');
      await emit(tester, _state(best: [a, b], pending: {MediaKind.ytVideo}));
      expect(
        find.byType(LinearProgressIndicator),
        findsOneWidget,
        reason: 'a source is still missing',
      );
      final before = [
        tester.getTopLeft(find.text('Mother')),
        tester.getTopLeft(find.text('Time')),
      ];

      await emit(tester, _state(best: [a, b, _video('c', 'Money')]));
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect([
        tester.getTopLeft(find.text('Mother')),
        tester.getTopLeft(find.text('Time')),
      ], before);
      expect(
        tester.getTopLeft(find.text('Money')).dy,
        greaterThan(before[1].dy),
      );
      await h.dispose(tester);
    },
  );

  testWidgets(
    'a row says where it comes from, and «anche come video» when there is a video too',
    (tester) async {
      final h = await open(tester);
      await emit(
        tester,
        _state(
          best: [
            _song('a', 'Mother', hasVideo: true),
            _video('v', 'Time clip'),
          ],
        ),
      );
      expect(
        find.text('YouTube Music'),
        findsNWidgets(2),
        reason: 'a filter chip and the row',
      );
      expect(
        find.text('YouTube'),
        findsNWidgets(2),
        reason: 'a filter chip and the video row',
      );
      expect(find.text('anche come video'), findsOneWidget);
      expect(find.byKey(const ValueKey('listen-video-a')), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets('«anche come video» with a Jam on queues the video (D-89)', (tester) async {
    final spy = _EnqueueSpy();
    final h = await open(tester, more: [
      playerControllerProvider.overrideWithValue(spy),
    ]);
    await emit(tester, _state(best: [_song('a', 'Mother', hasVideo: true)]));
    await tester.tap(find.byKey(const ValueKey('listen-video-a')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(spy.calls, ['a-v']);
    await h.dispose(tester);
  });

  testWidgets(
    'nothing sure says so; a source that gave nothing has a line above the list',
    (tester) async {
      final h = await open(tester);
      await emit(
        tester,
        _state(
          best: [_song('a', 'Mother')],
          noneSure: true,
          notices: const [
            SearchNotice(MediaKind.ytVideo, NoticeKind.rateLimited),
          ],
        ),
      );
      expect(find.text('Nessun risultato sicuro'), findsOneWidget);
      expect(find.text('Migliori risultati'), findsNothing);
      expect(
        find.text('YouTube chiede una pausa: risultati solo da YouTube Music'),
        findsOneWidget,
      );
      await h.dispose(tester);
    },
  );

  testWidgets(
    'every source failing shows the error with «Riprova», which asks again skipping the saved copy',
    (tester) async {
      final h = await open(tester);
      await emit(
        tester,
        _state(error: const YtException(YtErrorKind.network, 'offline')),
      );
      expect(find.text('Rete non disponibile'), findsOneWidget);
      expect(requests.single, (query: 'pink floyd', refresh: false, serial: 1, videoOnly: false));

      await tester.tap(find.byKey(const ValueKey('online-retry')));
      await tester.pump();
      expect(requests.last, (query: 'pink floyd', refresh: true, serial: 2, videoOnly: false));
      await h.dispose(tester);
    },
  );

  testWidgets(
    'a pasted video link whose search fails shows the error with «Riprova»',
    (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester);
      await h.pump(
        tester,
        const Scaffold(
          body: OnlineResults(
            query: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
            submitted: 1,
          ),
        ),
        extraOverrides: [
          youtubeServiceProvider.overrideWithValue(_FailingYoutube()),
          ytmCatalogProvider.overrideWithValue(FakeCatalog((_) async => null)),
        ],
      );
      await _settle(tester);
      expect(find.text('Rete non disponibile'), findsWidgets);
      expect(find.byKey(const ValueKey('online-retry')), findsOneWidget);
      expect(find.text('Nessun risultato'), findsNothing);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'each submit is a new request, and the filter starts over from «Tutte»',
    (tester) async {
      final h = await open(tester);
      await emit(
        tester,
        _state(best: [_song('a', 'Mother'), _video('v', 'Mother clip')]),
      );
      await _tapFilter(tester, 'YouTube Music');
      await _settle(tester);
      expect(find.text('Mother clip'), findsNothing);

      await h.pump(
        tester,
        const Scaffold(body: OnlineResults(query: 'pink floyd', submitted: 2)),
        extraOverrides: overrides,
      );
      await emit(
        tester,
        _state(best: [_song('a', 'Mother'), _video('v', 'Mother clip')]),
      );
      expect(requests.map((r) => r.serial), [1, 2]);
      expect(
        find.text('Mother clip'),
        findsOneWidget,
        reason: 'not filtered any more',
      );
      await h.dispose(tester);
    },
  );

  testWidgets(
    'Karaoke asks «<q> karaoke» on videos only, lists the karaoke titles and a tap plays one',
    (tester) async {
      final spy = _PlaySpy();
      final h = await open(
        tester,
        more: [playerControllerProvider.overrideWithValue(spy)],
      );
      await emit(tester, _state(best: [_song('a', 'Mother')]));
      await _tapFilter(tester, 'Karaoke');
      await tester.pump();
      expect(
        requests.last,
        (query: 'pink floyd karaoke', refresh: false, serial: 2, videoOnly: true),
      );
      await emit(
        tester,
        _state(
          best: [
            _video('r', 'Mother reaction'),
            _video('k', 'Mother (Karaoke Version)'),
          ],
        ),
      );
      expect(find.text('Mother reaction'), findsNothing);
      await tester.tap(find.text('Mother (Karaoke Version)'));
      await tester.pump();
      expect(spy.played, ['k']);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'back from Karaoke to Tutte asks the original text again; a text with «karaoke» is not doubled',
    (tester) async {
      final h = await open(tester);
      await emit(tester, _state(best: [_song('a', 'Mother')]));
      await _tapFilter(tester, 'Karaoke');
      await tester.pump();
      expect(requests.last.videoOnly, isTrue);
      await _tapFilter(tester, 'Tutte');
      await tester.pump();
      expect(requests.last, (query: 'pink floyd', refresh: false, serial: 3, videoOnly: false));
      await h.dispose(tester);

      final h2 = await open(
        tester,
        page: const Scaffold(body: OnlineResults(query: 'adele KARAOKE', submitted: 1)),
      );
      await emit(tester, _state(best: [_song('a', 'Mother')]));
      await _tapFilter(tester, 'Karaoke');
      await tester.pump();
      expect(requests.last.query, 'adele KARAOKE');
      await h2.dispose(tester);
    },
  );

  testWidgets('Riprova under Karaoke asks the karaoke request again, with refresh', (tester) async {
    final h = await open(tester);
    await emit(tester, _state(best: [_song('a', 'Mother')]));
    await _tapFilter(tester, 'Karaoke');
    await tester.pump();
    await emit(tester, _state(error: const YtException(YtErrorKind.network, 'offline')));
    await tester.tap(find.byKey(const ValueKey('online-retry')));
    await tester.pump();
    expect(
      requests.last,
      (query: 'pink floyd karaoke', refresh: true, serial: 3, videoOnly: true),
    );
    expect(_filter('Karaoke'), findsOneWidget, reason: 'the chips stay');
    await h.dispose(tester);
  });

  testWidgets(
    'a video link plays its video once, as soon as that result arrives, and the row stays',
    (tester) async {
      final spy = _PlaySpy();
      final h = await open(
        tester,
        page: const Scaffold(
          body: OnlineResults(query: 'https://youtu.be/vid1', submitted: 1),
        ),
        more: [playerControllerProvider.overrideWithValue(spy)],
      );
      await emit(tester, _state(best: [_video('other', 'Other clip')]));
      expect(spy.played, isEmpty, reason: 'no result with that id yet');
      await emit(tester, _state(best: [_video('vid1', 'The clip')]));
      await emit(tester, _state(best: [_video('vid1', 'The clip'), _video('x', 'More')]));
      expect(spy.played, ['vid1']);
      // The player opened over the page, like a tap on the row.
      expect(find.text('The clip', skipOffstage: false), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets('a link that resolves after a newer search plays and opens nothing', (tester) async {
    final spy = _PlaySpy();
    final gate = Completer<ExternalCollection>();
    final query = ValueNotifier('https://www.deezer.com/track/1');
    final h = await open(
      tester,
      page: Scaffold(
        body: ValueListenableBuilder<String>(
          valueListenable: query,
          builder: (_, q, _) => OnlineResults(query: q, submitted: q.startsWith('http') ? 1 : 2),
        ),
      ),
      more: [
        playerControllerProvider.overrideWithValue(spy),
        externalReaderProvider.overrideWith((ref, s) => _GateReader(gate.future)),
        collectionMatcherProvider.overrideWith((ref, p) => _OneShotMatcher(ytmSong('late', 'Late'))),
      ],
    );
    query.value = 'pink floyd';
    await _settle(tester);
    gate.complete(const ExternalCollection(
      title: 'T',
      kind: CollectionKind.playlist,
      sourceUrl: 'https://www.deezer.com/track/1',
      tracks: [ExternalTrack(title: 'Late', artists: ['A'], key: 'k')],
    ));
    await _settle(tester);
    expect(spy.played, isEmpty);
    expect(find.byType(OnlinePlaylistScreen), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('a Deezer playlist link typed into a live page opens it without a build error', (tester) async {
    final query = ValueNotifier('');
    final submitted = ValueNotifier(0);
    final h = await open(
      tester,
      page: Scaffold(
        body: ListenableBuilder(
          listenable: Listenable.merge([query, submitted]),
          builder: (_, _) => OnlineResults(query: query.value, submitted: submitted.value),
        ),
      ),
      more: [
        externalReaderProvider.overrideWith(
          (ref, s) => _GateReader(Completer<ExternalCollection>().future),
        ),
      ],
    );
    query.value = 'https://www.deezer.com/playlist/123';
    submitted.value = 1;
    await _settle(tester);
    await tester.pump(const Duration(seconds: 1)); // the route transition
    expect(tester.takeException(), isNull);
    expect(find.byType(OnlinePlaylistScreen), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a YouTube Music album link opens the album page', (tester) async {
    final h = await open(
      tester,
      page: const Scaffold(
        body: OnlineResults(
          query: 'https://music.youtube.com/browse/MPREb_abc?si=x',
          submitted: 1,
        ),
      ),
      more: [
        youtubeServiceProvider.overrideWithValue(FakeYoutube()),
        ytmCatalogProvider.overrideWithValue(FakeCatalog((_) async => null)),
      ],
    );
    await _settle(tester);
    expect(find.byType(OnlineAlbumScreen), findsOneWidget);
    expect(tester.widget<OnlineAlbumScreen>(find.byType(OnlineAlbumScreen)).browseId, 'MPREb_abc');
    expect(requests, isEmpty, reason: 'an album link is not searched');
    await h.dispose(tester);
  });
}

/// A block of the source filter (the rows carry the same words).
Finder _filter(String label) => find.descendant(
  of: find.byType(SegmentedBlocks<SourceFilter>),
  matching: find.text(label),
);

/// The filter is one scrolling row: bring the block into view before tapping it.
Future<void> _tapFilter(WidgetTester tester, String label) async {
  await tester.ensureVisible(_filter(label));
  await tester.pump();
  await tester.tap(_filter(label));
}

class _GateReader implements ExternalReader {
  _GateReader(this.result);
  final Future<ExternalCollection> result;
  @override
  Future<ExternalCollection> read(ExternalLink link, {CancelToken? cancelToken}) => result;
}

class _OneShotMatcher implements CollectionMatcher {
  _OneShotMatcher(this.song);
  final YtResult song;
  @override
  Stream<(int, TrackMatch)> match(List<ExternalTrack> tracks) =>
      Stream.value((0, TrackReady.online(song)));
  @override
  void cancel() {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
