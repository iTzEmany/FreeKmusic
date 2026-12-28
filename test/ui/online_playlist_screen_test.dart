import 'package:codecore/providers/online_collection_providers.dart';
import 'dart:async';

import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/player_streams.dart' show PlayContext;
import 'package:codecore/providers/smart_search_providers.dart';
import 'package:codecore/providers/ui_providers.dart' show searchPrefillProvider;
import 'package:codecore/services/online/catalog/collection_matcher.dart';
import 'package:codecore/services/online/catalog/deezer_client.dart' show DeezerNetworkException;
import 'package:codecore/services/online/catalog/external_collection.dart';
import 'package:codecore/services/online/catalog/external_links.dart';
import 'package:codecore/ui/screens/import/import_intro_page.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/shuffle_plus/plus_allowed.dart' show ShufflePlusBlock;
import 'package:codecore/ui/screens/online/online_playlist_screen.dart';
import 'package:codecore/ui/screens/youtube/playlist_source_sheet.dart';
import 'package:codecore/ui/widgets/play_buttons.dart' show PlayCircleButton;
import 'package:codecore/ui/widgets/shuffle_button.dart' show ShufflePill;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_ytm.dart';
import '../support/fake_youtube.dart';
import '../support/wait_until.dart';
import '../support/mark_finder.dart';
import 'package:codecore/ui/widgets/library_mark.dart';

class _Yt extends FakeYoutube {
  _Yt(this.listing);
  PlaylistListing? listing; // null = fail
  int reads = 0;

  @override
  Future<PlaylistListing> listPlaylist(String url, {int limit = 500}) async {
    reads++;
    return listing ?? (throw const YtException(YtErrorKind.network));
  }
}

class _Ctrl implements PlayerController {
  final calls = <String>[];
  @override
  bool inJam = false;
  @override
  Future<void> playMixed(List<MixItem> items,
          {int? index, PlayContext? context, bool? shuffle, Object? listKey}) async =>
      calls.add('mixed ${items.map((i) => i.online!.id).join(',')} at=$index ${context?.kind.name}/${context?.name}');
  @override
  Future<ShufflePlusBlock?> cycleListShuffle(Object key, {List<int>? ids, bool plus = true}) async {
    calls.add('toggle plus=$plus');
    return null;
  }

  @override
  bool isPlayingList(Object key) => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

PlaylistListing _listing({bool truncated = false}) => PlaylistListing(
      title: 'Road mix',
      owner: 'Chan',
      truncated: truncated,
      entries: [ytmSong('a', 'First song', seconds: 100), ytmSong('b', 'Second song', seconds: 200)],
    );


class _MixCtrl extends _Ctrl {
  final mixed = <List<String>>[];
  final enqueued = <String>[];
  int? at;
  bool playing = false;
  @override
  bool isPlayingList(Object key) => playing;
  @override
  Future<void> playMixed(List<MixItem> items,
      {int? index, PlayContext? context, bool? shuffle, Object? listKey}) async {
    mixed.add([for (final i in items) i.online!.id]);
    at = index;
    playing = true;
  }

  @override
  Future<void> appendOnline(YtResult r) async => enqueued.add(r.id);
}

class _Matcher implements CollectionMatcher {
  final out = StreamController<(int, TrackMatch)>();
  @override
  Stream<(int, TrackMatch)> match(List<ExternalTrack> tracks) => out.stream;
  @override
  void cancel() => out.close();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Reader implements ExternalReader {
  _Reader(this.collection, {this.error});
  final ExternalCollection collection;
  final Object? error;
  @override
  Future<ExternalCollection> read(ExternalLink link, {CancelToken? cancelToken}) async =>
      error == null ? collection : throw error!;
}

ExternalCollection _ext({bool truncated = false, String url = 'https://www.deezer.com/playlist/1'}) =>
    ExternalCollection(
      title: 'Mix',
      kind: CollectionKind.playlist,
      sourceUrl: url,
      truncated: truncated,
      tracks: [
        for (final n in ['One', 'Two', 'Three']) ExternalTrack(title: n, artists: ['Band'], key: n),
      ],
    );

void externalTests() {
  const link = ExternalLink(ExternalService.deezer, ExternalLinkKind.playlist, '1');
  late _MixCtrl ctrl;
  late _Matcher matcher;
  late Harness h;

  Future<void> turn(WidgetTester tester) async {
    // In-memory streams and futures only: event-loop turns deliver them, no clock needed.
    await tester.runAsync(() => pumpEventQueue(times: 100));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> showExt(WidgetTester tester, ExternalCollection c,
      {Object? error, ExternalService service = ExternalService.deezer, bool reopen = false}) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ctrl = _MixCtrl();
    matcher = _Matcher();
    if (!reopen) h = await Harness.create(tester);
    await h.pump(tester, OnlinePlaylistScreen(OnlineCollectionRef.external(ExternalLink(service, link.kind, link.id))),
        extraOverrides: [
          externalReaderProvider.overrideWith((ref, s) => _Reader(c, error: error)),
          collectionMatcherProvider.overrideWith((ref, page) => matcher),
          playerControllerProvider.overrideWithValue(ctrl),
        ]);
    await turn(tester);
  }

  // Pending rows spin forever: pumpAndSettle would never return.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> emit(WidgetTester tester, int i, TrackMatch m) async {
    matcher.out.add((i, m));
    await turn(tester);
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(OnlinePlaylistScreen)));

  for (final (label, last, meta) in [('every song has one', 120000, '3 brani, 6 min'), ('one has none', null, '3 brani')]) {
    testWidgets('the header gives a duration only when $label', (tester) async {
      await showExt(tester, ExternalCollection(
        title: 'Mix',
        kind: CollectionKind.playlist,
        sourceUrl: 'https://www.deezer.com/playlist/1',
        truncated: false,
        tracks: [
          for (final (i, ms) in [120000, 120000, last].indexed)
            ExternalTrack(title: 'T$i', artists: const ['Band'], key: 'T$i', durationMs: ms),
        ],
      ));
      expect(find.text(meta), findsOneWidget);
      await h.dispose(tester);
    });
  }

  testWidgets('one tap on the header «+» waits for the rest, then saves all with one «Annulla»', (tester) async {
    await showExt(tester, _ext());
    await emit(tester, 0, TrackReady.online(ytmSong('y0', 'One found')));
    final mark = find.byType(LibraryMark).first;
    await tester.tap(find.descendant(of: mark, matching: markIcon(Icons.add_circle_outline_rounded)));
    await settle(tester);
    expect(find.byTooltip('Cerco le canzoni, 33 %: tocca per fermare'), findsOneWidget);
    await emit(tester, 1, TrackReady.online(ytmSong('y1', 'Two found')));
    Future<List<bool>> saved() async => (await tester.runAsync(
        () async => [for (final t in await h.db.select(h.db.tracks).get()) if (t.saved) true]))!;
    expect(await saved(), isEmpty, reason: 'still matching');
    await emit(tester, 2, const TrackNotFound());
    await pumpUntil(tester, () => find.textContaining('1 brano non trovato').evaluate().isNotEmpty, reason: 'one message');
    expect(await saved(), hasLength(2));
    expect(find.textContaining('2 brani aggiunti alla libreria'), findsOneWidget);
    expect(find.text('Annulla'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a matcher error leaves no waiting «+»: it saves the rows that were found', (tester) async {
    await showExt(tester, _ext());
    await emit(tester, 0, TrackReady.online(ytmSong('y0', 'One found')));
    matcher.out.addError(const FormatException('boom'));
    await turn(tester);
    final mark = find.byType(LibraryMark).first;
    await tester.tap(find.descendant(of: mark, matching: markIcon(Icons.add_circle_outline_rounded)));
    await settle(tester);
    expect(find.byTooltip('Cerco le canzoni, 33 %: tocca per fermare'), findsNothing);
    await pumpUntil(tester, () => find.text('Annulla').evaluate().isNotEmpty, reason: 'the found row is saved');
    await h.dispose(tester);
  });

  testWidgets('a second tap stops the wait: nothing is saved when the matching ends', (tester) async {
    await showExt(tester, _ext());
    await emit(tester, 0, TrackReady.online(ytmSong('y0', 'One found')));
    final mark = find.byType(LibraryMark).first;
    await tester.tap(find.descendant(of: mark, matching: markIcon(Icons.add_circle_outline_rounded)));
    await settle(tester);
    await tester.tap(find.byTooltip('Cerco le canzoni, 33 %: tocca per fermare'));
    await emit(tester, 1, const TrackNotFound());
    await emit(tester, 2, const TrackNotFound());
    await settle(tester);
    expect((await tester.runAsync(() => h.db.select(h.db.tracks).get()))!.where((t) => t.saved), isEmpty);
    expect(find.textContaining('aggiunt'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the page is there before matching ends, rows pending, Play off', (tester) async {
    await showExt(tester, _ext());
    expect(find.text('Mix'), findsWidgets);
    expect(find.byKey(const ValueKey('pending-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('pending-2')), findsOneWidget);
    expect(find.byType(PlayCircleButton), findsNothing, reason: 'Play is hidden until a row is ready');
    await h.dispose(tester);
  });

  testWidgets('a matched row becomes playable, an unmatched one offers «Cerca a mano»', (tester) async {
    await showExt(tester, _ext());
    await emit(tester, 0, TrackReady.online(ytmSong('y0', 'One found')));
    await emit(tester, 1, const TrackNotFound());
    expect(find.text('One found'), findsOneWidget);
    expect(find.byKey(const ValueKey('pending-0')), findsNothing);
    expect(find.byKey(const ValueKey('pending-2')), findsOneWidget);
    expect(find.text('Cerca a mano'), findsOneWidget);
    await tester.tap(find.text('Cerca a mano'));
    await tester.pump();
    expect(container(tester).read(searchPrefillProvider), 'Two Band');
    await h.dispose(tester);
  });

  testWidgets('Play before the end plays the ready rows; later ones join the queue', (tester) async {
    await showExt(tester, _ext());
    await emit(tester, 0, TrackReady.online(ytmSong('y0', 'One found')));
    await tester.tap(find.byType(PlayCircleButton));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(ctrl.mixed, [
      ['y0']
    ]);
    await emit(tester, 2, TrackReady.online(ytmSong('y2', 'Three found')));
    expect(ctrl.enqueued, ['y2']);
    await h.dispose(tester);
  });

  testWidgets('a ready row of an external page plays the ready rows from that row, as the playlist', (tester) async {
    await showExt(tester, _ext());
    await emit(tester, 0, TrackReady.online(ytmSong('y0', 'One found')));
    await emit(tester, 2, TrackReady.online(ytmSong('y2', 'Three found')));
    await tester.tap(find.text('Three found'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(ctrl.mixed, [
      ['y0', 'y2']
    ]);
    expect(ctrl.at, 1);
    await h.dispose(tester);
  });

  testWidgets('another list with the same name started later gets no rows', (tester) async {
    await showExt(tester, _ext());
    await emit(tester, 0, TrackReady.online(ytmSong('y0', 'One found')));
    await tester.tap(find.byType(PlayCircleButton));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    ctrl.playing = false; // a library playlist with the same name started since
    await emit(tester, 2, TrackReady.online(ytmSong('y2', 'Three found')));
    expect(ctrl.enqueued, isEmpty);
    await h.dispose(tester);
  });

  testWidgets('«Scarica tutto» downloads only the ready rows', (tester) async {
    await showExt(tester, _ext());
    await emit(tester, 0, TrackReady.online(ytmSong('y0', 'One found')));
    await emit(tester, 1, const TrackNotFound());
    await tester.tap(find.byKey(const ValueKey('playlist-more')));
    await settle(tester);
    await tester.tap(find.text('Scarica tutto'));
    await settle(tester);
    expect([for (final d in container(tester).read(downloadsProvider)) d.result.id], ['y0']);
    await h.dispose(tester);
  });

  testWidgets('in streaming mode «Scarica tutto» is not offered: the header «+» does that', (tester) async {
    h = await Harness.create(tester, streamDefault: true);
    await showExt(tester, _ext(), reopen: true);
    await emit(tester, 0, TrackReady.online(ytmSong('y0', 'One found')));
    await tester.tap(find.byKey(const ValueKey('playlist-more')));
    await settle(tester);
    expect(find.text('Scarica tutto'), findsNothing);
    expect(find.text('Aggiorna'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the menu of an external page has «Aggiungi alla libreria» and «Aggiorna»; saving makes a playlist',
      (tester) async {
    await showExt(tester, _ext());
    await emit(tester, 0, TrackReady.online(ytmSong('y0', 'One found')));
    await tester.tap(find.byKey(const ValueKey('playlist-more')));
    await settle(tester);
    expect(find.text('Aggiorna'), findsOneWidget);
    await tester.tap(find.text('Aggiungi alla libreria'));
    await settle(tester);
    await pumpUntil(tester, () => find.text('Salvata come «Mix»').evaluate().isNotEmpty, reason: 'the saved snackbar');
    expect(find.text('Salvata come «Mix»'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the heart saves the page as a playlist and favourites it; tapping again keeps the playlist', (tester) async {
    await showExt(tester, _ext());
    await emit(tester, 0, TrackReady.online(ytmSong('y0', 'One found')));
    expect(tester.widget<IconButton>(find.byKey(const ValueKey('collection-favorite'))).onPressed, isNull,
        reason: 'rows still pending');
    await emit(tester, 1, const TrackNotFound());
    await emit(tester, 2, const TrackNotFound());
    Future<List<int>> counts() async => (await tester.runAsync(() async => [
          (await h.db.select(h.db.favoriteCollections).get()).length,
          (await h.db.select(h.db.playlists).get()).length,
        ]))!;
    await tester.tap(find.byKey(const ValueKey('collection-favorite')));
    await settle(tester);
    await pumpUntil(tester, () => markIcon(Icons.favorite_rounded).evaluate().isNotEmpty, reason: 'saved and favourited');
    await settle(tester);
    expect(await counts(), [1, 1]);
    expect(markIcon(Icons.favorite_rounded), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('collection-favorite')));
    await pumpUntil(tester, () => markIcon(Icons.favorite_rounded).evaluate().isEmpty, reason: 'the favourite is dropped');
    await settle(tester);
    expect(await counts(), [0, 1]);
    await h.dispose(tester);
  });

  testWidgets('a second visit finds the saved copy: the heart is full and no duplicate appears', (tester) async {
    await showExt(tester, _ext());
    for (var i = 0; i < 3; i++) {
      await emit(tester, i, i == 0 ? TrackReady.online(ytmSong('y0', 'One found')) : const TrackNotFound());
    }
    await tester.tap(find.byKey(const ValueKey('collection-favorite')));
    await pumpUntil(tester, () => markIcon(Icons.favorite_rounded).evaluate().isNotEmpty, reason: 'the first visit favourites the page');
    await settle(tester);
    await showExt(tester, _ext(), reopen: true);
    for (var i = 0; i < 3; i++) {
      await emit(tester, i, i == 0 ? TrackReady.online(ytmSong('y0', 'One found')) : const TrackNotFound());
    }
    await pumpUntil(tester, () => markIcon(Icons.favorite_rounded).evaluate().isNotEmpty, reason: 'the second visit finds the saved copy');
    await settle(tester);
    expect(markIcon(Icons.favorite_rounded), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('collection-favorite')));
    await pumpUntil(tester, () => markIcon(Icons.favorite_rounded).evaluate().isEmpty, reason: 'the favourite is dropped');
    await settle(tester);
    final names = await tester.runAsync(() async => [for (final p in await h.db.select(h.db.playlists).get()) p.name]);
    expect(names, ['Mix']);
    await h.dispose(tester);
  });

  testWidgets('a double tap on the heart saves once', (tester) async {
    await showExt(tester, _ext());
    for (var i = 0; i < 3; i++) {
      await emit(tester, i, i == 0 ? TrackReady.online(ytmSong('y0', 'One found')) : const TrackNotFound());
    }
    await tester.tap(find.byKey(const ValueKey('collection-favorite')));
    await tester.tap(find.byKey(const ValueKey('collection-favorite')));
    await pumpUntil(tester, () => markIcon(Icons.favorite_rounded).evaluate().isNotEmpty, reason: 'the page is saved and favourited');
    await settle(tester);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100))); // negative wait: a second save would land here
    await tester.pump();
    final n = await tester.runAsync(() async => (await h.db.select(h.db.playlists).get()).length);
    expect(n, 1);
    await h.dispose(tester);
  });

  testWidgets('Condividi is in view and «Copia link» stays in the menu', (tester) async {
    await showExt(tester, _ext());
    expect(find.byTooltip('Condividi'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('playlist-more')));
    await settle(tester);
    expect(find.byKey(const ValueKey<Object>('playlist-menu-copy')), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a Spotify list cut short offers the full import with Exportify', (tester) async {
    await showExt(tester, _ext(truncated: true, url: 'https://open.spotify.com/playlist/abc'));
    expect(find.text('Mostro i primi 3 brani.'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('playlist-exportify')));
    await tester.tap(find.byKey(const ValueKey('playlist-exportify')));
    await settle(tester);
    expect(find.byType(ImportIntroPage), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a private or missing page says so, with no «Riprova»', (tester) async {
    await showExt(tester, _ext(), error: const CollectionNotFound());
    expect(find.text('Questa playlist non è pubblica o non esiste'), findsOneWidget);
    expect(find.byKey(const ValueKey('error-retry')), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('no network offers «Riprova»; an unreadable Spotify page offers Exportify, a Deezer one not',
      (tester) async {
    await showExt(tester, _ext(), error: const DeezerNetworkException('u'));
    expect(find.byKey(const ValueKey('error-retry')), findsOneWidget);
    await h.dispose(tester);
    await showExt(tester, _ext(), error: const CollectionUnreadable());
    expect(find.byKey(const ValueKey('error-search')), findsNothing);
    await h.dispose(tester);
    await showExt(tester, _ext(), error: const CollectionUnreadable(), service: ExternalService.spotify);
    expect(find.byKey(const ValueKey('error-search')), findsOneWidget);
    await h.dispose(tester);
  });
}

void main() {
  late _Ctrl ctrl;

  Future<Harness> show(WidgetTester tester, _Yt yt) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ctrl = _Ctrl();
    final h = await Harness.create(tester);
    await h.pump(tester, const OnlinePlaylistScreen(OnlineCollectionRef.youtubeListing('u')),
        extraOverrides: [
          youtubeServiceProvider.overrideWithValue(yt),
          playerControllerProvider.overrideWithValue(ctrl),
        ]);
    await tester.runAsync(() => pumpEventQueue(times: 100)); // in-memory fake service: event-loop turns deliver it
    await tester.pumpAndSettle();
    return h;
  }

  testWidgets('shows the header and the songs', (tester) async {
    final h = await show(tester, _Yt(_listing()));
    expect(find.text('Road mix'), findsWidgets);
    expect(find.text('Chan'), findsOneWidget);
    expect(find.text('First song'), findsOneWidget);
    expect(find.text('Second song'), findsOneWidget);
    expect(find.byKey(const ValueKey('playlist-truncated')), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the menu of a YouTube page saves but has no «Aggiorna»', (tester) async {
    final h = await show(tester, _Yt(_listing()));
    await tester.tap(find.byKey(const ValueKey('playlist-more')));
    await tester.pumpAndSettle();
    expect(find.text('Aggiungi alla libreria'), findsOneWidget);
    expect(find.text('Aggiorna'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('Play plays the list from the first song', (tester) async {
    final h = await show(tester, _Yt(_listing()));
    await tester.tap(find.byType(PlayCircleButton));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(ctrl.calls, ['mixed a,b at=null playlist/Road mix']);
    await h.dispose(tester);
  });

  testWidgets('a row tapped in the playlist plays the list from that song, with the playlist context', (tester) async {
    final h = await show(tester, _Yt(_listing()));
    await tester.tap(find.text('Second song'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(ctrl.calls, ['mixed a,b at=1 playlist/Road mix']);
    await h.dispose(tester);
  });

  testWidgets('Shuffle toggles the list shuffle and starts nothing', (tester) async {
    final h = await show(tester, _Yt(_listing()));
    await tester.tap(find.byType(ShufflePill));
    await tester.pump(const Duration(milliseconds: 400));
    expect(ctrl.calls, ['toggle plus=true']);
    await h.dispose(tester);
  });

  testWidgets('«Scarica» in the menu opens the source sheet', (tester) async {
    final h = await show(tester, _Yt(_listing()));
    await tester.tap(find.byKey(const ValueKey('playlist-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<Object>('playlist-menu-download')));
    await tester.pumpAndSettle();
    expect(find.byType(PlaylistSourceSheet), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('an error offers «Riprova», which reads again', (tester) async {
    final yt = _Yt(null);
    final h = await show(tester, yt);
    expect(find.byKey(const ValueKey('error-retry')), findsOneWidget);
    yt.listing = _listing();
    await tester.tap(find.byKey(const ValueKey('error-retry')));
    await pumpUntil(tester, () => yt.reads == 2 && find.text('First song').evaluate().isNotEmpty, reason: 'the retry reads again');
    await tester.pumpAndSettle();
    expect(yt.reads, 2);
    expect(find.text('First song'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('an empty list says so', (tester) async {
    final h = await show(tester, _Yt(const PlaylistListing(title: 'Empty', entries: [])));
    expect(find.text('Non ci sono video da scaricare qui.'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a truncated list says so at the bottom', (tester) async {
    final h = await show(tester, _Yt(_listing(truncated: true)));
    expect(find.byKey(const ValueKey('playlist-truncated')), findsOneWidget);
    expect(find.text('Mostro i primi 2 video.'), findsOneWidget);
    await h.dispose(tester);
  });

  externalTests();
}
