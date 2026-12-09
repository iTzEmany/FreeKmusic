import 'dart:async';
import 'dart:io';

import 'package:codecore/app.dart';
import 'package:codecore/data/db/app_database.dart' show Track;
import 'package:codecore/data/settings/settings_store.dart' show StorageMode;
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/player_streams.dart' show PlayContext;
import 'package:codecore/providers/selection_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/online/catalog/artist_link_resolver.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/screens/online/online_song_row.dart';
import 'package:codecore/ui/widgets/track_row.dart' show SwipeToQueue;
import 'package:codecore/ui/screens/online/online_selection_scope.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

const _r = YtResult(
  id: 'v1',
  title: 'Online song',
  channel: 'Chan',
  duration: Duration(seconds: 90),
  artists: ['Ann'],
  artistIds: ['UC1'],
);

class _Ctrl implements PlayerController {
  final calls = <String>[];
  bool failEnqueue = false;
  @override
  bool inJam = false;

  @override
  Future<void> playOnline(YtResult r) async => calls.add('play');
  @override
  Future<bool?> playFromSearch({Track? track, YtResult? online}) async {
    calls.add('play');
    return false;
  }

  @override
  Future<void> enqueueOnline(YtResult r) async {
    if (failEnqueue) throw StateError('no');
    calls.add('enqueue');
  }

  @override
  bool get jamQueueFull => false;

  @override
  Future<void> playMixed(List<MixItem> items,
          {int? index, PlayContext? context, bool? shuffle, Object? listKey}) async =>
      calls.add('mixed ${items.map((i) => i.online!.id).join(',')} at=$index');

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Downloads extends DownloadsNotifier {
  final adds = <String?>[];
  bool instant = false;
  @override
  List<DownloadItem> build() => [];
  void put(List<DownloadItem> x) => state = x;
  @override
  Future<bool> add(YtResult r, {String? tag}) async {
    adds.add(tag ?? 'plain');
    return instant;
  }
}

void main() {
  late _Ctrl ctrl;
  late _Downloads downloads;
  final askedArtists = <String>[];

  Future<Harness> pumpRow(
    WidgetTester tester, {
    bool jam = false,
    Widget? child,
    StorageMode? mode,
    List<Override> extra = const [],
  }) async {
    askedArtists.clear();
    ctrl = _Ctrl()..inJam = jam;
    downloads = _Downloads();
    final h = await Harness.create(tester);
    if (mode != null) await tester.runAsync(() => h.store.writeSettings(h.store.readSettings().copyWith(storageMode: mode)));
    await h.pump(
      tester,
      child ??
          const Scaffold(
            body: OnlineSongTile(result: _r, index: 0, selectionKey: 'k'),
          ),
      extraOverrides: [
        ...extra,
        playerControllerProvider.overrideWithValue(ctrl),
        downloadsProvider.overrideWith(() => downloads),
        artistLinkResolverProvider.overrideWithValue(
          ArtistLinkResolver(
            library: (name) async {
              askedArtists.add(name);
              return null;
            },
            search: (_) async => [],
          ),
        ),
      ],
    );
    return h;
  }

  testWidgets('tap plays and opens the player; the download button is there', (
    tester,
  ) async {
    final h = await pumpRow(tester);
    expect(find.byTooltip('Aggiungi alla libreria'), findsOneWidget);
    await tester.tap(find.text('Online song'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(ctrl.calls, ['play']);
    expect(find.byType(NowPlayingScreen), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a double tap pushes the player once', (tester) async {
    late BuildContext ctx;
    late WidgetRef ref;
    final h = await pumpRow(
      tester,
      child: Consumer(
        builder: (c, r, _) {
          ctx = c;
          ref = r;
          return const Scaffold();
        },
      ),
    );
    unawaited(playOnlineAndOpen(ctx, ref, _r));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(NowPlayingScreen), findsOneWidget);
    unawaited(playOnlineAndOpen(ctx, ref, _r));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(ctrl.calls, ['play', 'play']);
    Navigator.of(ctx, rootNavigator: true).pop();
    await tester.pumpAndSettle();
    expect(find.byType(NowPlayingScreen), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('while picking, tap toggles and there is no swipe or ⋮', (
    tester,
  ) async {
    final h = await pumpRow(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OnlineSongTile)),
    );
    container.read(selectionProvider('k').notifier).toggle(0);
    await tester.pump();
    expect(find.byTooltip('Altre azioni'), findsNothing);
    expect(find.byType(SwipeToQueue), findsNothing);
    await tester.tap(find.text('Online song'));
    await tester.pump();
    expect(container.read(selectionProvider('k')).active, isFalse);
    expect(ctrl.calls, isEmpty);
    expect(find.byType(NowPlayingScreen), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('Ctrl+click picks a song instead of playing it and Shift+click picks the range', (tester) async {
    final h = await pumpRow(
      tester,
      child: Scaffold(
        body: OnlineSelectionScope(
          selectionKey: 'k',
          ids: const [0, 1, 2, 3],
          actions: (_) => const [],
          child: Column(
            children: [
              for (var i = 0; i < 4; i++)
                OnlineSongTile(
                  result: YtResult(id: 'v$i', title: 'Song $i', channel: 'Chan', duration: const Duration(seconds: 90)),
                  index: i,
                  selectionKey: 'k',
                ),
            ],
          ),
        ),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(Column).first));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(find.text('Song 1'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(container.read(selectionProvider('k')).ids, {1});
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.tap(find.text('Song 3'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(container.read(selectionProvider('k')).ids, {1, 2, 3});
    expect(ctrl.calls, isEmpty);
    await h.dispose(tester);
  });

  testWidgets('a wide window shows the artist, the album and the length in columns of their own', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await pumpRow(
      tester,
      child: const Scaffold(
        body: OnlineSongTile(
          result: YtResult(
            id: 'v1',
            title: 'Online song',
            channel: 'Chan',
            duration: Duration(seconds: 90),
            artists: ['Ann'],
            album: 'The record',
          ),
          index: 0,
          selectionKey: 'k',
        ),
      ),
    );
    expect(find.text('Ann'), findsOneWidget);
    expect(find.text('The record'), findsOneWidget);
    expect(find.text('1:30'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a queueing that fails does not say «Aggiunto in coda»', (
    tester,
  ) async {
    final h = await pumpRow(tester);
    await tester.dragFrom(const Offset(120, 36), const Offset(300, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600)); // not settle: the snackbar ring animates until it closes
    expect(
      find.text('Aggiunto in coda'),
      findsOneWidget,
    ); // control: it shows when it works
    ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
        .clearSnackBars();
    await tester.pumpAndSettle();
    ctrl.failEnqueue = true;
    await tester.dragFrom(const Offset(120, 36), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Aggiunto in coda'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('swipe queues; a swipe from the edge does not', (tester) async {
    final h = await pumpRow(tester);
    await tester.dragFrom(const Offset(120, 36), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(ctrl.calls, ['enqueue']);
    await tester.dragFrom(const Offset(4, 36), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(ctrl.calls, ['enqueue']);
    await h.dispose(tester);
  });

  for (final jam in [false, true]) {
    testWidgets('a row of an album list ${jam ? 'in a Jam queues only that song' : 'plays the list from the row'}', (tester) async {
      const second = YtResult(id: 'v2', title: 'Second song', channel: 'Chan', duration: Duration(seconds: 90));
      final h = await pumpRow(
        tester,
        jam: jam,
        child: const Scaffold(
          body: OnlineSongTile(
            result: second,
            index: 1,
            selectionKey: 'k',
            list: (songs: [_r, second], context: PlayContext(PlayContextKind.album, 'W'), listKey: 'k'),
          ),
        ),
      );
      await tester.tap(find.text('Second song'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(ctrl.calls, [jam ? 'enqueue' : 'mixed v1,v2 at=1']);
      await h.dispose(tester);
    });
  }

  testWidgets(
    'with a Jam on, tap queues like a swipe (D-89)',
    (tester) async {
      final h = await pumpRow(tester, jam: true);
      await tester.tap(find.text('Online song'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(ctrl.calls, ['enqueue']);
      expect(find.byType(NowPlayingScreen), findsNothing);
      await h.dispose(tester);
    },
  );

  testWidgets('«Aggiungi alla libreria» in the row calls the adder; while it downloads the bar takes its place', (
    tester,
  ) async {
    final sem = tester.ensureSemantics();
    final h = await pumpRow(tester);
    await tester.tap(find.byTooltip('Aggiungi alla libreria'));
    await tester.pump();
    expect(downloads.adds, ['plain']);
    downloads.put([
      const DownloadItem(id: 1, result: _r, status: DownloadStatus.downloading, progress: 0.4),
    ]);
    await tester.pump();
    expect(find.byTooltip('Aggiungi alla libreria'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Scarico… 40%')), findsOneWidget);
    sem.dispose();
    await h.dispose(tester);
  });

  testWidgets('«Scarica» of an instant promotion says it joined the library', (
    tester,
  ) async {
    final h = await pumpRow(tester);
    downloads.instant = true;
    await tester.tap(find.byTooltip('Altre azioni').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aggiungi alla libreria'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600)); // not settle: the snackbar ring animates until it closes
    expect(find.text('Aggiunto alla libreria'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('in streaming mode «Aggiungi alla libreria» saves a row without a job; «Scarica sul dispositivo» downloads', (
    tester,
  ) async {
    final h = await pumpRow(tester, mode: StorageMode.stream);
    Future<void> open() async {
      await tester.tap(find.byTooltip('Altre azioni').first);
      await tester.pumpAndSettle();
    }

    await open();
    await tester.tap(find.text('Aggiungi alla libreria'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(milliseconds: 600));
    expect(downloads.adds, isEmpty);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    expect(rows!.where((t) => t.kind == 2 && t.saved), hasLength(1));
    expect(find.text('Aggiunto alla libreria'), findsOneWidget);
    // The row follows the saved row: check instead of the button, and no second add.
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(find.byTooltip('Aggiungi alla libreria'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    await open();
    await tester.tap(find.text('Scarica sul dispositivo'));
    await tester.pumpAndSettle();
    expect(downloads.adds, ['plain']);
    await h.dispose(tester);
  });

  testWidgets('in streaming mode a song already downloaded makes no second row', (tester) async {
    final dir = await tester.runAsync(() => Directory.systemTemp.createTemp('adder'));
    final file = File('${dir!.path}/a.m4a')..writeAsStringSync('x');
    final index = DownloadIndex(File('${dir.path}/idx.json'));
    await tester.runAsync(() => index.add('v1', file.path));
    final h = await pumpRow(
      tester,
      mode: StorageMode.stream,
      extra: [downloadIndexProvider.overrideWith((ref) async => index)],
    );
    await tester.tap(find.byTooltip('Altre azioni').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aggiungi alla libreria'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    expect(rows!.where((t) => t.kind == 2), isEmpty);
    await h.dispose(tester);
    await tester.runAsync(() => dir.delete(recursive: true));
  });

  testWidgets('the ⋮ menu has the 5 actions and each runs', (tester) async {
    final h = await pumpRow(tester);
    await tester.runAsync(
      () => h.db.customStatement(
        "INSERT INTO playlists (name, created_at, uuid, updated_at) VALUES ('P1', 1, 'u1', 1)",
      ),
    );
    Future<void> open() async {
      await tester.tap(find.byTooltip('Altre azioni').first);
      await tester.pumpAndSettle();
    }

    await open();
    for (final t in [
      'Aggiungi in coda',
      'Aggiungi a playlist…',
      'Aggiungi alla libreria',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('Vai all’artista'), findsOneWidget);
    expect(find.text('Scarica sul dispositivo'), findsNothing); // the first item already downloads
    await tester.tap(find.text('Aggiungi in coda'));
    await tester.pumpAndSettle();
    expect(ctrl.calls, ['enqueue']);

    await open();
    await tester.tap(find.text('Aggiungi alla libreria'));
    await tester.pumpAndSettle();
    expect(downloads.adds, ['plain']);

    await open();
    await tester.tap(find.text('Aggiungi a playlist…'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('P1'));
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(downloads.adds.length, 2);
    expect(downloads.adds.last, startsWith('addto:'));

    await open();
    await tester.tap(find.text('Vai all’artista'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(askedArtists, ['Ann']); // library first (49.3); the page opens through ShellNav, absent in this harness
    await h.dispose(tester);
  });

  testWidgets(
    'a failed promotion shows a localized snackbar, never the raw message',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester);
      final errors = StreamController<PromoteError>();
      addTearDown(errors.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...h.overrides,
            promoteErrorsProvider.overrideWith((_) => errors.stream),
          ],
          child: const CodecoreApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      errors.add(PromoteError(noSpace: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.text('Spazio insufficiente per scaricare il brano'),
        findsOneWidget,
      );
      // The same message again is a second snackbar, queued behind the first.
      errors.add(PromoteError(noSpace: true));
      await tester.pump();
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
          .hideCurrentSnackBar();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        find.text('Spazio insufficiente per scaricare il brano'),
        findsOneWidget,
      );
      await h.dispose(tester);
    },
  );
}
