import 'dart:async';
import 'dart:io';

import 'package:codecore/core/import_row.dart';
import 'package:codecore/providers/library_add_providers.dart' show savedStreamKeysProvider;
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/smart_search_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/data/library/track_matcher.dart';
import 'package:codecore/services/online/search/merge_results.dart';
import 'package:codecore/services/online/search/query_intent.dart';
import 'package:codecore/services/online/search/query_match.dart' show MediaKind;
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:codecore/services/online/search/smart_search.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/ui/screens/youtube/online_results.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/app_harness.dart';
import '../support/fake_ytm.dart';
import '../support/mark_finder.dart';
import '../support/temp_dir.dart';

// «Nella tua libreria» (92.1): the library's songs on top. The ones already owned stay in the
// online rows, with their check (270).

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 60)),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

SmartResult _row(String id, String title, {String artist = 'Artist'}) =>
    SmartResult(
      primary: ytmSong(id, title, artist: artist, seconds: 200),
      sources: {MediaKind.ytmSong},
      alternatives: const [],
      confidence: 0.9,
      hasVideo: false,
    );

/// Counts the lookups, to show they run once per result and not per build.
class _CountingIndex extends LibraryIndex {
  _CountingIndex(super.tracks);

  var finds = 0;

  @override
  LibraryEntryLite? find(ImportRow r, {String? baseDir}) {
    finds++;
    return super.find(r, baseDir: baseDir);
  }
}

class _FakeDownloads extends DownloadsNotifier {
  final added = <String>[];

  @override
  List<DownloadItem> build() => const [];

  @override
  Future<bool> add(YtResult r, {String? tag}) async {
    added.add(r.id);
    return false;
  }
}

void main() {
  late StreamController<SmartSearchState> engine;
  late Harness h;
  late _CountingIndex index;
  late _FakeDownloads downloads;
  late DownloadIndex downloadIndex;

  /// A library of [n] tracks "Song 0".."Song n-1" by "Artist" (the harness
  /// inserts them), found by the text and known to the library index.
  Future<void> open(
    WidgetTester tester, {
    int n = 5,
    String? savedStream,
  }) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: n);
    final tracks = await h.db.select(h.db.tracks).get();
    index = _CountingIndex([
      for (final t in tracks)
        LibraryEntryLite(
          id: t.id,
          title: t.title,
          artist: t.artist,
          durationMs: t.durationMs,
        ),
      // A song saved for streaming from another video.
      if (savedStream != null)
        LibraryEntryLite(id: 999, title: 'Mother', artist: 'Pink Floyd', durationMs: 200000, path: 'stream:$savedStream'),
    ]);
    engine = StreamController<SmartSearchState>.broadcast();
    addTearDown(engine.close);
    downloads = _FakeDownloads();
    final dir = tempDir();
    downloadIndex = DownloadIndex(File(p.join(dir.path, 'downloads.json')));
    await h.pump(
      tester,
      const Scaffold(body: OnlineResults(query: 'song', submitted: 1)),
      extraOverrides: [
        smartSearchProvider.overrideWith((ref, request) => engine.stream),
        searchTracksProvider.overrideWith(
          (ref, text) => AsyncData(tracks),
        ),
        libraryIndexProvider.overrideWith((ref) async => index),
        downloadsProvider.overrideWith(() => downloads),
        downloadIndexProvider.overrideWith((ref) async => downloadIndex),
        if (savedStream != null) savedStreamKeysProvider.overrideWith((ref) => Stream.value({savedStream})),
      ],
    );
  }

  Future<void> emit(
    WidgetTester tester, {
    List<SmartResult> best = const [],
    List<SmartResult> others = const [],
    SearchIntent intent = SearchIntent.songs,
    bool intentKnown = true,
    TopCard? card,
    Object? error,
    List<YtmArtistRef> artists = const [],
  }) async {
    engine.add(
      SmartSearchState(
        query: 'song',
        artists: artists,
        best: best,
        others: others,
        intent: intent,
        intentKnown: intentKnown,
        card: card,
        error: error,
      ),
    );
    await _settle(tester);
    // The hidden rows' tracks are read from the database after the first build.
    await _settle(tester);
  }

  testWidgets('a song search with 5 local tracks shows 3 and «Mostra tutti (5)»', (
    tester,
  ) async {
    await open(tester);
    await emit(tester, best: [_row('a', 'Mother', artist: 'Pink Floyd')]);
    expect(find.text('Nella tua libreria'), findsOneWidget);
    expect(find.byKey(const ValueKey('online-library')), findsOneWidget);
    expect(find.text('Song 0'), findsOneWidget);
    expect(find.text('Song 2'), findsOneWidget);
    expect(find.text('Song 3'), findsNothing);
    expect(find.text('Mostra tutti (5)'), findsOneWidget);
    // Above the online results.
    expect(
      tester.getTopLeft(find.text('Nella tua libreria')).dy,
      lessThan(tester.getTopLeft(find.text('Migliori risultati')).dy),
    );
    await h.dispose(tester);
  });

  testWidgets('with 3 tracks or fewer there is no «Mostra tutti»', (tester) async {
    await open(tester, n: 2);
    await emit(tester, best: [_row('a', 'Mother', artist: 'Pink Floyd')]);
    expect(find.text('Nella tua libreria'), findsOneWidget);
    expect(find.textContaining('Mostra tutti'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('an artist or album search has no section', (
    tester,
  ) async {
    await open(tester);
    final owned = _row('o', 'Song 1');
    await emit(
      tester,
      best: [owned],
      intent: SearchIntent.artistPage,
      card: const TopArtist(
        YtmArtistRef(id: 'UC1', name: 'Artist', audience: ''),
      ),
    );
    expect(find.text('Nella tua libreria'), findsNothing);
    expect(find.byKey(const ValueKey('row-o')), findsOneWidget);

    engine.add(
      SmartSearchState(
        query: 'song',
        best: [owned],
        intent: SearchIntent.album,
      ),
    );
    await _settle(tester);
    expect(find.text('Nella tua libreria'), findsNothing);
    expect(find.byKey(const ValueKey('row-o')), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a result already in the library stays listed, with its check and no «+»', (tester) async {
    await open(tester);
    await emit(tester, best: [_row('dup', 'Song 1'), _row('a', 'Mother', artist: 'Pink Floyd')]);
    final dup = find.byKey(const ValueKey('row-dup'));
    expect(dup, findsOneWidget);
    expect(find.descendant(of: dup, matching: markIcon(Icons.check_circle_rounded)), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const ValueKey('row-a')), matching: markIcon(Icons.add_circle_outline_rounded)),
      findsOneWidget,
    );
    expect(find.textContaining('nascost'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('a result saved for streaming from another video has the outline check', (tester) async {
    await open(tester, savedStream: 'ytm:other');
    await emit(tester, best: [_row('a', 'Mother', artist: 'Pink Floyd')]);
    final row = find.byKey(const ValueKey('row-a'));
    expect(find.descendant(of: row, matching: markIcon(Icons.check_circle_outline_rounded)), findsOneWidget);
    expect(find.descendant(of: row, matching: markIcon(Icons.check_circle_rounded)), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('a tap on a library song plays the local file', (tester) async {
    await open(tester);
    await emit(tester, best: [_row('a', 'Mother', artist: 'Pink Floyd')]);
    await tester.tap(find.text('Song 1'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(h.backend.loaded, isNotEmpty);
    expect(h.backend.loaded.last, '/m/t1.mp3');
    await h.dispose(tester);
  });

  testWidgets('an empty library has no section', (tester) async {
    await open(tester, n: 0);
    await emit(tester, best: [_row('a', 'Mother', artist: 'Pink Floyd')]);
    expect(find.text('Nella tua libreria'), findsNothing);
    expect(find.byKey(const ValueKey('row-a')), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the owned results are looked up once per result, not at every rebuild', (
    tester,
  ) async {
    await open(tester);
    await emit(
      tester,
      best: [_row('dup', 'Song 1')],
      others: [_row('b', 'Mother', artist: 'Pink Floyd')],
    );
    final once = index.finds;
    expect(once, greaterThan(0));
    await tester.tap(find.byKey(const ValueKey('others-chip')));
    await _settle(tester);
    expect(find.text('Mother'), findsOneWidget, reason: 'the page did rebuild');
    expect(index.finds, once);
    await h.dispose(tester);
  });

  testWidgets('an owned result can be picked but is not downloaded again', (tester) async {
    await open(tester);
    await emit(tester, best: [_row('dup', 'Song 1'), _row('x', 'Mother', artist: 'Pink Floyd')]);
    await tester.longPress(find.text('Mother'));
    await _settle(tester);
    await tester.tap(find.descendant(of: find.byKey(const ValueKey('row-dup')), matching: find.text('Song 1')));
    await _settle(tester);
    expect(find.text('2 selezionati'), findsOneWidget);
    await tester.tap(find.byTooltip('Scarica').first);
    await _settle(tester);
    expect(downloads.added, ['x']);
    await h.dispose(tester);
  });

  testWidgets('the section waits for the intent: an artist search never shows it', (tester) async {
    await open(tester);
    await emit(tester, best: [_row('a', 'Mother', artist: 'Pink Floyd')], intentKnown: false);
    expect(find.byKey(const ValueKey('online-library')), findsNothing);
    expect(find.byKey(const ValueKey('row-a')), findsOneWidget);

    await emit(
      tester,
      best: [_row('a', 'Mother', artist: 'Pink Floyd')],
      intent: SearchIntent.artistPage,
      card: const TopArtist(YtmArtistRef(id: 'UC1', name: 'Artist', audience: '')),
    );
    expect(find.byKey(const ValueKey('online-library')), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the section and the check come in together once the intent is known', (tester) async {
    await open(tester);
    await emit(tester, best: [_row('dup', 'Song 1')], intentKnown: false);
    final check = find.descendant(of: find.byKey(const ValueKey('row-dup')), matching: markIcon(Icons.check_circle_rounded));
    expect(check, findsNothing);
    expect(find.byKey(const ValueKey('online-library')), findsNothing);
    await emit(tester, best: [_row('dup', 'Song 1')]);
    expect(check, findsOneWidget);
    expect(find.byKey(const ValueKey('online-library')), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a song search with nothing online still shows the library', (tester) async {
    await open(tester);
    await emit(tester);
    expect(find.text('Nessun risultato'), findsOneWidget);
    expect(find.byKey(const ValueKey('online-library')), findsOneWidget);
    expect(find.text('Song 0'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a song search shows the library above the Artists row and the online rows', (tester) async {
    await open(tester);
    await emit(
      tester,
      best: [_row('a', 'Mother', artist: 'Pink Floyd')],
      artists: const [YtmArtistRef(id: 'UC9', name: 'Other Artist')],
    );
    final lib = tester.getTopLeft(find.byKey(const ValueKey('online-library'))).dy;
    expect(lib, lessThan(tester.getTopLeft(find.byKey(const ValueKey('online-artists'))).dy));
    expect(lib, lessThan(tester.getTopLeft(find.byKey(const ValueKey('row-a'))).dy));
    await h.dispose(tester);
  });

  testWidgets('a song search whose online part failed shows the library above the error', (
    tester,
  ) async {
    await open(tester);
    await emit(tester, error: const YtException(YtErrorKind.network));
    expect(find.byKey(const ValueKey('online-retry')), findsOneWidget);
    expect(find.byKey(const ValueKey('online-library')), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('online-library'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const ValueKey('online-retry'))).dy),
    );
    await h.dispose(tester);
  });

  testWidgets('an artist search that failed has no library section', (tester) async {
    await open(tester);
    await emit(tester, error: const YtException(YtErrorKind.network), intentKnown: false);
    expect(find.byKey(const ValueKey('online-retry')), findsOneWidget);
    expect(find.byKey(const ValueKey('online-library')), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('a video already downloaded stays listed with the device check', (tester) async {
    await open(tester);
    final file = tempFile('lib92-dl.mp3')..writeAsStringSync('x');
    await tester.runAsync(() => downloadIndex.add('dl', file.path));
    await emit(tester, best: [_row('dl', 'Another Title', artist: 'Someone')]);
    final row = find.byKey(const ValueKey('row-dl'));
    expect(find.descendant(of: row, matching: markIcon(Icons.check_circle_rounded)), findsOneWidget);
    await h.dispose(tester);
  });

}
