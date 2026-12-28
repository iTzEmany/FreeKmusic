import 'package:codecore/data/db/app_database.dart' show TracksCompanion;
import 'package:drift/drift.dart' show Value;
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/settings/settings_store.dart' show StorageMode;
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/player_streams.dart' show PlayContext;
import 'package:codecore/providers/selection_providers.dart' show SelectionKey;
import 'package:codecore/services/shuffle_plus/plus_allowed.dart' show ShufflePlusBlock;
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/services/online/catalog/ytm_catalog.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/screens/online/online_album_screen.dart';
import 'package:codecore/ui/widgets/play_buttons.dart' show PlayCircleButton;
import 'package:codecore/ui/widgets/shuffle_button.dart' show ShufflePill;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_ytm.dart';
import '../support/wait_until.dart';
import '../support/mark_finder.dart';

final _album = YtmAlbum(
  browseId: 'MPREb_wall',
  title: 'The Wall',
  artist: const YtmArtistRef(id: 'UCpf', name: 'Pink Floyd'),
  tracks: [
    YtmAlbumTrack(1, ytmSong('a', 'In the Flesh?', seconds: 199)),
    YtmAlbumTrack(2, ytmSong('b', 'The Thin Ice', seconds: 147)),
  ],
);

class _Ctrl implements PlayerController {
  final calls = <String>[];
  @override
  bool inJam = false;

  @override
  Future<void> playMixed(List<MixItem> items,
          {int? index, PlayContext? context, bool? shuffle, Object? listKey}) async =>
      calls.add('mixed ${items.map((i) => i.online!.id).join(',')} at=$index ${context?.kind.name}/${context?.name} key=$listKey');

  @override
  Future<ShufflePlusBlock?> cycleListShuffle(Object key, {List<int>? ids, bool plus = true}) async {
    calls.add('toggle $key plus=$plus');
    return null;
  }
  @override
  bool isPlayingList(Object key) => false;
  @override
  Future<void> enqueueOnline(YtResult r) async => calls.add('enqueue ${r.id}');

  @override
  bool get jamQueueFull => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Downloads extends DownloadsNotifier {
  final adds = <String>[];
  @override
  List<DownloadItem> build() => [];
  @override
  Future<bool> add(YtResult r, {String? tag}) async {
    adds.add('${r.id} ${tag ?? 'plain'}');
    return false;
  }
}

void main() {
  late _Ctrl ctrl;
  late _Downloads downloads;

  Future<Harness> show(WidgetTester tester, {bool jam = false, StorageMode? mode, bool savedElsewhere = false, Future<void> Function(Harness h)? seed}) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ctrl = _Ctrl()..inJam = jam;
    downloads = _Downloads();
    final h = await Harness.create(tester);
    if (mode != null) await tester.runAsync(() => h.store.writeSettings(h.store.readSettings().copyWith(storageMode: mode)));
    await tester.runAsync(() => h.db.customStatement(
        "INSERT INTO playlists (name, created_at, uuid, updated_at) VALUES ('P1', 1, 'u1', 1)"));
    // The same two songs, saved for streaming from other videos.
    if (savedElsewhere) {
      final repo = StreamRowRepository(h.db);
      await tester.runAsync(() async {
        await repo.saveStream(ytmSong('za', 'In the Flesh?', artist: 'Pink Floyd', seconds: 199));
        await repo.saveStream(ytmSong('zb', 'The Thin Ice', artist: 'Pink Floyd', seconds: 147));
      });
    }
    if (seed != null) await tester.runAsync(() => seed(h));
    await h.pump(tester, const OnlineAlbumScreen(browseId: 'MPREb_wall'), extraOverrides: [
      onlineAlbumProvider.overrideWith((ref, id) async => CatalogResult(_album, DateTime(2026, 10, 22))),
      playerControllerProvider.overrideWithValue(ctrl),
      downloadsProvider.overrideWith(() => downloads),
    ]);
    await pumpUntil(tester, () => find.text('The Thin Ice').evaluate().isNotEmpty, reason: 'the album tracks show');
    await tester.pumpAndSettle();
    return h;
  }

  Future<void> menu(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(const ValueKey('album-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey<Object>(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('an album saved for streaming from other videos reads «saved», and the header mark removes it',
      (tester) async {
    final h = await show(tester, savedElsewhere: true);
    await pumpUntil(tester, () => markIcon(Icons.check_circle_outline_rounded).evaluate().length == 3,
        reason: 'header and both rows read «saved»');
    expect(markIcon(Icons.check_circle_rounded), findsNothing);
    await tester.tap(markIcon(Icons.check_circle_outline_rounded).first);
    await pumpUntil(tester, () => find.text('Rimuovi').evaluate().isNotEmpty, reason: 'two songs: it asks first');
    await tester.pump(const Duration(milliseconds: 400)); // the marks spin while the dialog is open
    await tester.tap(find.text('Rimuovi'));
    await pumpUntil(tester, () => markIcon(Icons.add_circle_outline_rounded).evaluate().length == 3,
        reason: 'all removed');
    final rows = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    expect(rows.where((t) => t.saved), isEmpty);
    await h.dispose(tester);
  });

  testWidgets('Play and Shuffle send the album in order and open the player', (tester) async {
    final h = await show(tester);
    await tester.tap(find.byType(PlayCircleButton));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(ctrl.calls, ['mixed a,b at=null album/${_album.title} key=${SelectionKey.ytmAlbumOf('MPREb_wall')}']);
    expect(find.byType(NowPlayingScreen), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a row tapped in the album plays the album from that song, with the album context', (tester) async {
    final h = await show(tester);
    await tester.tap(find.text('The Thin Ice'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(ctrl.calls, ['mixed a,b at=1 album/${_album.title} key=${SelectionKey.ytmAlbumOf('MPREb_wall')}']);
    await h.dispose(tester);
  });

  testWidgets('Shuffle is a toggle of the album: it starts nothing (D-534)', (tester) async {
    final h = await show(tester);
    await tester.tap(find.byType(ShufflePill));
    await tester.pump(const Duration(milliseconds: 400));
    expect(ctrl.calls, ['toggle ${SelectionKey.ytmAlbumOf('MPREb_wall')} plus=true']);
    expect(find.byType(NowPlayingScreen), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('with a Jam on, Play queues the album instead (D-89)', (tester) async {
    final h = await show(tester, jam: true);
    await tester.tap(find.byType(PlayCircleButton));
    await tester.pumpAndSettle();
    expect(ctrl.calls, ['enqueue a', 'enqueue b']);
    expect(find.byType(NowPlayingScreen), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('streaming mode: «Aggiungi a playlist» saves the songs into the playlist, no download job', (tester) async {
    final h = await show(tester, mode: StorageMode.stream);
    await menu(tester, 'album-menu-playlist');
    await pumpUntil(tester, () => find.text('P1').evaluate().isNotEmpty, reason: 'the playlist sheet lists P1');
    await tester.pumpAndSettle();
    await tester.tap(find.text('P1'));
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await pumpUntil(tester, () => find.text('2 brani aggiunti a «P1»').evaluate().isNotEmpty, reason: 'the songs reach the playlist');
    await tester.pump(const Duration(milliseconds: 600));
    expect(downloads.adds, isEmpty);
    final rows = await tester.runAsync(() => h.db.select(h.db.playlistTracks).get());
    expect(rows, hasLength(2));
    expect(find.text('2 brani aggiunti a «P1»'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the heart saves the album and favourites it; tapping again drops only the favourite (D-724)', (tester) async {
    final h = await show(tester);
    Future<List<Object?>> counts() async => (await tester.runAsync(() async => [
          (await h.db.select(h.db.favoriteCollections).get()).length,
          (await h.db.select(h.db.tracks).get()).where((t) => t.saved).length,
        ]))!;
    await tester.tap(find.byKey(const ValueKey('collection-favorite')));
    await pumpUntil(tester, () => markIcon(Icons.favorite_rounded).evaluate().isNotEmpty, reason: 'the album is favourited');
    await tester.pumpAndSettle();
    expect(await counts(), [1, 2]);
    expect(markIcon(Icons.favorite_rounded), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('collection-favorite')));
    await pumpUntil(tester, () => markIcon(Icons.favorite_rounded).evaluate().isEmpty, reason: 'the favourite is dropped');
    await tester.pumpAndSettle();
    expect(await counts(), [0, 2]);
    await h.dispose(tester);
  });

  testWidgets('the header has the same commands as a local collection: Play, Casuale, heart, Condividi, ⋮', (tester) async {
    final h = await show(tester);
    expect(find.byType(PlayCircleButton), findsOneWidget);
    expect(find.byType(ShufflePill), findsOneWidget);
    expect(find.byKey(const ValueKey('collection-favorite')), findsOneWidget);
    expect(find.byTooltip('Condividi'), findsOneWidget);
    expect(find.byKey(const ValueKey('album-more')), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the bar title shows only after scrolling: TalkBack reads it once', (tester) async {
    final sem = tester.ensureSemantics();
    final h = await show(tester);
    expect(find.bySemanticsLabel('The Wall'), findsOneWidget);
    double barOpacity() => tester
        .widget<AnimatedOpacity>(find.descendant(of: find.byType(SliverAppBar), matching: find.byType(AnimatedOpacity)))
        .opacity;
    expect(barOpacity(), 0);
    tester.view.physicalSize = const Size(500, 300);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(barOpacity(), 1);
    sem.dispose();
    await h.dispose(tester);
  });

  for (final owned in [true, false]) {
    testWidgets('the genres under the meta come from its songs in the library ($owned)', (tester) async {
      final h = await show(tester, seed: !owned ? null : (h) async {
        await h.db.into(h.db.tracks).insert(TracksCompanion.insert(
          path: '/m/flesh.mp3', title: 'In the Flesh?', albumKey: 'pink floyd|the wall', format: 'mp3',
          sizeBytes: 1, mtimeMs: 1, addedAt: 1,
          artist: const Value('Pink Floyd'), genre: const Value('Rock'), durationMs: const Value(199000),
        ));
      });
      if (owned) {
        await pumpUntil(tester, () => find.text('Rock').evaluate().isNotEmpty, reason: 'the genre of the library song');
      }
      expect(find.text('Rock'), owned ? findsOneWidget : findsNothing);
      await h.dispose(tester);
    });
  }

  testWidgets('the artist is a 48 dp link', (tester) async {
    final sem = tester.ensureSemantics();
    final h = await show(tester);
    final link = find.byKey(const ValueKey('album-artist'));
    expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
    expect(tester.getSemantics(find.bySemanticsLabel('Pink Floyd').first), isSemantics(isLink: true, hasTapAction: true));
    sem.dispose();
    await h.dispose(tester);
  });

  testWidgets('the ⋮ menu has 4 items; queue and playlist run; Condividi is in view', (tester) async {
    final h = await show(tester);
    await tester.tap(find.byKey(const ValueKey('album-more')));
    await tester.pumpAndSettle();
    for (final k in ['download', 'queue', 'playlist', 'save']) {
      expect(find.byKey(ValueKey<Object>('album-menu-$k')), findsOneWidget, reason: k);
    }
    await tester.tap(find.byKey(const ValueKey<Object>('album-menu-queue')));
    await tester.pumpAndSettle();
    expect(ctrl.calls, ['enqueue a', 'enqueue b']);

    await menu(tester, 'album-menu-playlist');
    await pumpUntil(tester, () => find.text('P1').evaluate().isNotEmpty, reason: 'the playlist sheet lists P1');
    await tester.pumpAndSettle();
    await tester.tap(find.text('P1'));
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(downloads.adds.map((e) => e.split(':').first), ['a addto', 'b addto']);

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'Clipboard.setData') copied = (c.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.tap(find.byTooltip('Condividi'));
    await tester.pumpAndSettle();
    expect(copied, 'https://music.youtube.com/browse/MPREb_wall');
    await h.dispose(tester);
  });
}
