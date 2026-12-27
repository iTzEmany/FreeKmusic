import 'dart:async';

import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:codecore/providers/list_sort_providers.dart';
import 'package:codecore/ui/screens/library/all_tracks_screen.dart';
import 'package:codecore/ui/widgets/play_buttons.dart';
import 'package:codecore/ui/widgets/shrinking_header.dart';
import 'package:codecore/ui/widgets/track_row.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:codecore/providers/selection_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/mark_finder.dart';

// Selection, search, sort and drag are covered in selection_lists_test and
// track_drag_test; this file pins what the header buttons and a row tap start.
Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 120)),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<Harness> _open(
  WidgetTester tester, {
  int tracks = 4,
  SortSpec? sort,
}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester, tracks: tracks);
  await h.pump(tester, AllTracksScreen(initialSort: sort));
  await _settle(tester);
  return h;
}


/// A saved stream row (D-607): shown with the outlined check, in the «In streaming» filter only.
Future<void> _insertSaved(Harness h) => h.db.into(h.db.tracks).insert(
  TracksCompanion.insert(
    path: 'stream:youtube:cloud1',
    title: 'Cloud Song',
    albumKey: 'stream|cloud artist|cloud album',
    format: '',
    sizeBytes: 0,
    mtimeMs: 0,
    addedAt: 100,
    kind: const Value(2),
    saved: const Value(true),
    artist: const Value('Cloud Artist'),
    album: const Value('Cloud Album'),
    durationMs: const Value(200000),
  ),
);

Future<void> _sortBy(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(const ValueKey('sort-button')));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ListTile, name));
  await tester.pumpAndSettle();
  await _settle(tester);
}

/// Titles of the rows on screen, top to bottom.
List<String> _visibleTitles(WidgetTester t) {
  final rows = find.byType(TrackRow).evaluate().map((e) => e.widget as TrackRow).toList();
  final tops = {
    for (final f in find.textContaining('Song ').evaluate()) (f.widget as Text).data!: t.getTopLeft(find.byWidget(f.widget)).dy,
  };
  expect(tops, hasLength(rows.length));
  return (tops.keys.toList()..sort((a, b) => tops[a]!.compareTo(tops[b]!)));
}

Future<List<String>> _queueTitles(WidgetTester t, Harness h) async {
  final all = await t.runAsync(() => h.db.select(h.db.tracks).get());
  final byId = {for (final r in all!) r.id: r.title};
  return [for (final id in h.handler.queueIds) byId[id]!];
}

void main() {
  testWidgets('the filter keeps the files or the saved streams; the stream row and the filter have their words', (tester) async {
    final sem = tester.ensureSemantics();
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    await tester.runAsync(() => _insertSaved(h));
    await h.pump(tester, const AllTracksScreen());
    await _settle(tester);
    expect(find.byType(TrackRow), findsNWidgets(5));
    // The mark's outlined check says «streaming»: no cloud beside the title (270).
    expect(find.byIcon(Icons.cloud_outlined), findsNothing);
    expect(markIcon(Icons.check_circle_outline_rounded), findsOneWidget);
    expect(find.bySemanticsLabel('Cloud Song, Cloud Artist, In streaming'), findsOneWidget);
    expect(find.bySemanticsLabel('Filtro della libreria'), findsOneWidget);
    await tester.tap(find.text('In streaming'));
    await _settle(tester);
    expect(find.byType(TrackRow), findsOneWidget);
    expect(find.text('Cloud Song'), findsOneWidget);
    await tester.tap(find.text('Sul dispositivo'));
    await _settle(tester);
    expect(find.byType(TrackRow), findsNWidgets(4));
    expect(markIcon(Icons.check_circle_outline_rounded), findsNothing);
    await tester.tap(find.text('Tutti'));
    await _settle(tester);
    expect(find.byType(TrackRow), findsNWidgets(5));
    sem.dispose();
    await h.dispose(tester);
  });

  testWidgets('the «In streaming» filter with nothing saved says so, not «scan a folder»', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    await h.pump(tester, const AllTracksScreen());
    await _settle(tester);
    await tester.tap(find.text('In streaming'));
    await _settle(tester);
    expect(find.textContaining('Nessun brano in streaming'), findsOneWidget);
    expect(find.textContaining('Scegli una cartella'), findsNothing);
    // The filter must stay: it is the only way out.
    expect(find.text('In streaming'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('downloadedNoPlaylist lists only the matching tracks, with search', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    final folder = await h.db.into(h.db.folders).insert(
      FoldersCompanion.insert(path: '/m', addedAt: 1),
    );
    // Song 0 and 1 are in the download folder; 1 is also in a playlist.
    await (h.db.update(h.db.tracks)..where((t) => t.title.isIn(['Song 0', 'Song 1'])))
        .write(TracksCompanion(folderId: Value(folder)));
    final pl = await h.db.into(h.db.playlists).insert(
      PlaylistsCompanion.insert(name: 'P', createdAt: 1),
    );
    final id1 = (await (h.db.select(h.db.tracks)..where((t) => t.title.equals('Song 1'))).getSingle()).id;
    await h.db.into(h.db.playlistTracks).insert(
      PlaylistTracksCompanion.insert(playlistId: pl, trackId: id1, position: 0),
    );
    h.downloadFolderId = folder;
    await h.pump(tester, const AllTracksScreen(downloadedNoPlaylist: true));
    await _settle(tester);
    expect(find.text('Scaricati senza playlist'), findsOneWidget);
    expect(find.byType(TrackRow), findsOneWidget);
    expect(find.text('Song 0'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump(const Duration(milliseconds: 400));
    await _settle(tester);
    expect(find.byType(TrackRow), findsNothing);
    expect(find.textContaining('Nessun risultato per “'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('downloadedNoPlaylist with nothing to list says every download is in a playlist', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    await h.pump(tester, const AllTracksScreen(downloadedNoPlaylist: true));
    await _settle(tester);
    expect(find.text('Tutti i brani scaricati stanno già in una playlist'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets(
    'the play icon starts the whole list from the first, shuffle off',
    (tester) async {
      final h = await _open(tester);
      expect(
        tester.getSize(find.byType(PlayCircleButton)),
        const Size(48, 48),
      );
      await tester.tap(find.byTooltip('Riproduci'));
      await _settle(tester);
      expect(h.handler.queueIds, hasLength(4));
      expect(h.handler.currentIndex, 0);
      expect(h.handler.shuffleEnabled, isFalse);
      await h.dispose(tester);
    },
  );

  testWidgets('the shuffle icon turns the list mode on: nothing starts (D-534)', (
    tester,
  ) async {
    final h = await _open(tester);
    await tester.tap(_tooltip('Casuale: spenta'));
    await _settle(tester);
    expect(_tooltip('Casuale: attiva'), findsOneWidget);
    expect(h.handler.queueIds, isEmpty);
    expect(h.handler.shuffleEnabled, isFalse, reason: 'not the playing queue');
    // The list's next Play applies its own mode.
    await tester.tap(find.byType(PlayCircleButton));
    await _settle(tester);
    expect(h.handler.shuffleEnabled, isTrue);
    await h.dispose(tester);
  });

  testWidgets('tapping a row plays the list from that row', (tester) async {
    final h = await _open(tester);
    await tester.tap(find.text('Song 2'));
    await _settle(tester);
    expect(h.handler.queueIds, hasLength(4));
    // Default order: latest added first, so Song 2 is the second row.
    expect(h.handler.currentIndex, 1);
    await h.dispose(tester);
  });

  testWidgets('a row tap queues exactly the visible (filtered) list, in order, at the tapped row', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    await tester.runAsync(() => _insertSaved(h));
    await h.pump(tester, const AllTracksScreen());
    await _settle(tester);
    await tester.tap(find.text('Sul dispositivo'));
    await _settle(tester);
    final visible = _visibleTitles(tester);
    expect(visible, hasLength(4));
    expect(find.text('Cloud Song'), findsNothing);
    await tester.tap(find.text(visible[2]));
    await _settle(tester);
    expect(await _queueTitles(tester, h), visible, reason: 'the cloud row is in the library but not in the queue');
    expect(h.handler.currentIndex, 2);
    await h.dispose(tester);
  });

  testWidgets('a row menu offers the track actions', (tester) async {
    final h = await _open(tester);
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(TrackRow, 'Song 1').first,
        matching: find.byTooltip('Altre azioni'),
      ),
    );
    await _settle(tester);
    expect(find.text('Aggiungi in coda'), findsOneWidget);
    expect(find.text('Vai all’album'), findsOneWidget);
    await h.dispose(tester);
  });

  // Rows are Draggables on desktop, so a touch drag would not scroll: use the wheel.
  Future<void> wheel(WidgetTester t, double dy) async {
    final p = TestPointer(1, PointerDeviceKind.mouse);
    await t.sendEventToBinding(p.hover(const Offset(200, 600)));
    await t.sendEventToBinding(p.scroll(Offset(0, dy)));
    await t.pump();
  }

  // Visible height of the search and chips block (0 once it is gone).
  double barHeight(WidgetTester t) =>
      t.renderObject<RenderSliver>(find.byType(ShrinkingHeader, skipOffstage: false)).geometry!.paintExtent;

  testWidgets('the search block follows the scroll 1:1 and returns only at the top', (
    tester,
  ) async {
    final h = await _open(tester, tracks: 40);
    final full = barHeight(tester);
    expect(full, greaterThan(100));
    await wheel(tester, 100);
    expect(barHeight(tester), full - 100);
    await wheel(tester, 400);
    expect(barHeight(tester), 0);
    // The fixed row stays while the block is gone.
    expect(find.byType(PlayCircleButton), findsOneWidget);
    await wheel(tester, -60);
    expect(barHeight(tester), 0); // no overlay on the rows
    await wheel(tester, -1000);
    expect(barHeight(tester), full);
    await h.dispose(tester);
  });

  testWidgets('the search field stays while filters and «Ordina per» scroll away and back', (
    tester,
  ) async {
    final h = await _open(tester, tracks: 40);
    await tester.enterText(find.byType(TextField), 'Song');
    await tester.pump(const Duration(milliseconds: 400));
    await _settle(tester);
    await wheel(tester, 600);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Song');
    expect(find.byKey(const ValueKey('sort-button')).hitTestable(), findsNothing);
    expect(find.byType(TrackRow), findsWidgets);
    await wheel(tester, -600);
    expect(find.byKey(const ValueKey('sort-button')).hitTestable(), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the A-Z strip reaches the last letter with the block gone', (
    tester,
  ) async {
    final h = await _open(tester, tracks: 120, sort: SortSpec.title);
    await wheel(tester, 400);
    expect(barHeight(tester), 0);
    await tester.dragFrom(const Offset(390, 500), const Offset(0, 395));
    await _settle(tester);
    // Title order: «Song 99» is the last row.
    expect(find.text('Song 99'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('initialSort orders that opening only and never writes the saved order', (tester) async {
    final h = await _open(tester);
    final c = ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
    const saved = SortSpec(SortKey.title, false);
    c.read(listSortProvider(ListScreen.tracks).notifier).set(saved);
    await h.pump(tester, const AllTracksScreen(key: ValueKey('again'), initialSort: SortSpec.added));
    await _settle(tester);
    expect(_visibleTitles(tester), ['Song 3', 'Song 2', 'Song 1', 'Song 0']);
    expect(c.read(listSortProvider(ListScreen.tracks)), saved);
    // A choice made on this opening is saved and takes over.
    await _sortBy(tester, 'Titolo');
    expect(c.read(listSortProvider(ListScreen.tracks)), SortSpec.title);
    expect(_visibleTitles(tester), ['Song 0', 'Song 1', 'Song 2', 'Song 3']);
    await h.dispose(tester);
  });

  testWidgets('initialSort is applied and typing filters this screen', (
    tester,
  ) async {
    final h = await _open(tester, sort: SortSpec.title);
    await tester.enterText(find.byType(TextField), 'Song 2');
    await tester.pump(const Duration(milliseconds: 400));
    await _settle(tester);
    expect(find.byType(TrackRow), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('changing the sort reorders the rows', (tester) async {
    final h = await _open(tester);
    double y(String t) => tester.getTopLeft(find.text(t)).dy;
    expect(y('Song 0'), lessThan(y('Song 1'))); // default: by album
    expect(y('Song 2'), lessThan(y('Song 1')));
    final c = ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
    c.read(listSortProvider(ListScreen.tracks).notifier).set(SortSpec.added);
    await _settle(tester);
    expect(y('Song 3'), lessThan(y('Song 2'))); // newest first
    expect(y('Song 1'), lessThan(y('Song 0')));
    await h.dispose(tester);
  });
  testWidgets('«Ordina per» orders by title and saves it for this screen only', (tester) async {
    final h = await _open(tester);
    await _sortBy(tester, 'Titolo');
    expect(_visibleTitles(tester), ['Song 0', 'Song 1', 'Song 2', 'Song 3']);
    final c = ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
    expect(c.read(listSortProvider(ListScreen.tracks)), SortSpec.title);
    // Flipped by F-1755: «Scaricati senza playlist» keeps its own.
    expect(c.read(listSortProvider(ListScreen.downloaded)), SortSpec.personal);
    await h.dispose(tester);
  });

  testWidgets('Ctrl+click starts a selection and Shift+click extends it, without playing', (tester) async {
    final h = await _open(tester);
    final titles = _visibleTitles(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(find.text(titles[0]));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await _settle(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.tap(find.text(titles[2]));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await _settle(tester);
    final c = ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
    expect(c.read(selectionProvider(SelectionKey.all.key)).count, 3);
    expect(h.handler.queueIds, isEmpty);
    await h.dispose(tester);
  });

  testWidgets('two screens open together do not share the search text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    await h.pump(tester, const Scaffold(body: SizedBox()));
    final nav = Navigator.of(tester.element(find.byType(Scaffold)));
    for (var i = 0; i < 2; i++) {
      unawaited(
        nav.push(
          MaterialPageRoute<void>(builder: (_) => const AllTracksScreen()),
        ),
      );
      await _settle(tester);
    }
    await tester.enterText(find.byType(TextField, skipOffstage: false).last, 'Song 2');
    await tester.pump(const Duration(milliseconds: 400));
    await _settle(tester);
    final fields = tester
        .widgetList<TextField>(find.byType(TextField, skipOffstage: false))
        .toList();
    expect(fields, hasLength(2));
    expect(fields.where((f) => f.controller!.text.isEmpty), hasLength(1));
    await h.dispose(tester);
  });
}

// find.byTooltip cannot see a material_ui Tooltip that excludes its semantics.
Finder _tooltip(String m) => find.byWidgetPredicate((w) => w is Tooltip && w.message == m);
