import 'package:codecore/providers/list_sort_providers.dart';
import 'package:codecore/data/sort_spec.dart';
import 'dart:async';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/data/repositories/library_entries.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/ui/screens/library/library_screen.dart';
import 'package:codecore/ui/screens/library/library_genres_screen.dart';
import 'package:codecore/ui/screens/search/genre_screen.dart';
import 'package:codecore/data/repositories/library_queries.dart' show GenreSummary;
import 'package:codecore/ui/widgets/empty_state.dart';
import 'package:codecore/providers/library_providers.dart' show genresProvider;
import 'package:codecore/ui/screens/library/library_results.dart' show LibraryResults;
import 'package:codecore/ui/screens/library/library_toolbar.dart';
import 'package:codecore/providers/ui_providers.dart' show librarySearchRequestProvider;
import 'package:codecore/providers/playlist_delete_providers.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/widgets/alpha_scroller.dart' show alphaScrollerMinItems;
import 'package:codecore/ui/widgets/cc_search_field.dart';
import 'package:codecore/ui/widgets/skeleton.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/ui/widgets/tab_header.dart';
import 'package:codecore/ui/screens/playlists/export_dialog.dart' show ExportDialog;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:codecore/providers/activity_providers.dart';
import 'package:codecore/providers/selection_providers.dart';
import 'package:codecore/ui/widgets/activity_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../support/app_harness.dart';
import '../support/search_input.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}


void main() {
  testWidgets('the sort row is whole at 360 dp, for every criterion, direction and language', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    for (final locale in AppLocalizations.supportedLocales) {
      for (final key in ListScreen.albums.keys) {
        for (final ascending in [true, false]) {
          await h.pump(
            tester,
            Scaffold(
              body: LibraryToolbar(
                countLabel: '2.120 elementi',
                kind: LibraryKind.album,
                sort: SortSpec(key, ascending),
                grid: false,
                onSort: (_) {},
                onToggleGrid: () {},
              ),
            ),
            locale: locale,
          );
          expect(tester.takeException(), isNull, reason: '$locale/$key');
          expect(tester.getRect(find.byKey(const ValueKey('sort-button'))).right, lessThanOrEqualTo(360 - 48));
        }
      }
    }
    await h.dispose(tester);
  });

  Future<Harness> open(
    WidgetTester tester, {
    double width = 400,
    int tracks = 4,
  }) async {
    tester.view.physicalSize = Size(width, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: tracks);
    if (width >= 840) {
      await h.pump(tester, const LibraryScreen());
    } else {
      await h.pump(tester, const AppShell());
      await tester.tap(find.text('Libreria'));
    }
    await _settle(tester);
    return h;
  }

  /// The Album or Artisti screen, from its button.
  Future<void> openKind(WidgetTester t, String label) async {
    await t.tap(find.text(label).first);
    await _settle(t);
    await t.pumpAndSettle();
  }

  testWidgets('header: title, lens, export, «+», no ⋮; targets are 48 dp', (t) async {
    final h = await open(t, width: 900);
    final title = t.getCenter(find.text('Libreria')).dy;
    final icons = [
      for (final i in [Icons.search_rounded, Icons.upload_file_rounded, Icons.add_rounded])
        find.widgetWithIcon(IconButton, i),
    ];
    for (final f in icons) {
      expect((t.getCenter(f).dy - title).abs(), lessThan(1));
      expect(t.getSize(f).shortestSide, greaterThanOrEqualTo(48));
    }
    expect(find.byTooltip('Altre azioni'), findsNothing);
    expect(find.byTooltip('Registro'), findsNothing);
    expect(find.text('Tutto'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('the export icon opens the export of all the playlists', (t) async {
    final h = await open(t);
    await t.tap(find.byTooltip('Esporta tutte le playlist'));
    await t.pumpAndSettle();
    expect(find.byType(ExportDialog), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('leaving the tab brings the page back: no screen is remembered', (t) async {
    final h = await open(t);
    await openKind(t, 'Album');
    expect(find.text('2 album'), findsOneWidget);
    await t.tap(find.text('Home'));
    await _settle(t);
    await t.tap(find.text('Libreria').last);
    await _settle(t);
    expect(find.text('Tutti i brani'), findsOneWidget);
    expect(find.text('2 album'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('first load shows skeleton rows, not a spinner', (t) async {
    final h = await open(t);
    await t.pumpWidget(const SizedBox());
    await h.pump(
      t,
      const LibraryScreen(),
      extraOverrides: [
        playlistsProvider.overrideWith((_) => Completer<List<PlaylistSummary>>().future.asStream()),
      ],
    );
    expect(find.byType(Skeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await h.dispose(t);
  });

  testWidgets('the lens opens a search without the keyboard with grouped results; Back closes it', (t) async {
    final sem = t.ensureSemantics();
    final h = await open(t, width: 900);
    await t.tap(find.byIcon(Icons.search_rounded));
    await _settle(t);
    expect(find.byType(CcSearchField), findsOneWidget);
    expect(t.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isFalse);
    expect(find.text('Libreria'), findsNothing);
    expect(find.text('Tutti i brani').hitTestable(), findsNothing);
    await t.enterText(find.byType(TextField), 'Song');
    await t.pump(const Duration(milliseconds: 300));
    await indexReady(t);
    await _settle(t);
    expect(find.text('Brani'), findsOneWidget);
    expect(find.text('Song 0'), findsOneWidget);
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(find.byType(CcSearchField), findsNothing);
    expect(find.text('Libreria').hitTestable(), findsOneWidget);
    expect(find.text('Tutti i brani').hitTestable(), findsOneWidget);
    sem.dispose();
    await h.dispose(t);
  });

  testWidgets('Ctrl+F opens the search focused', (t) async {
    final h = await open(t, width: 900);
    ProviderScope.containerOf(
      t.element(find.byType(LibraryScreen)),
    ).read(librarySearchRequestProvider.notifier).request();
    await _settle(t);
    expect(find.byType(CcSearchField), findsOneWidget);
    expect(t.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);
    await h.dispose(t);
  });

  testWidgets('Back first clears a selection in the results, then closes', (t) async {
    final h = await open(t, width: 900);
    await t.tap(find.byIcon(Icons.search_rounded));
    await _settle(t);
    await t.enterText(find.byType(TextField), 'Song');
    await t.pump(const Duration(milliseconds: 300));
    await indexReady(t);
    await _settle(t);
    final c = ProviderScope.containerOf(t.element(find.byType(LibraryScreen)));
    final key = SelectionKey.search.key;
    c.listen(selectionProvider(key), (_, _) {});
    c.read(selectionProvider(key).notifier).toggle(1);
    await t.pump();
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(c.read(selectionProvider(key)).active, isFalse);
    expect(find.byType(CcSearchField), findsOneWidget);
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(find.byType(CcSearchField), findsNothing);
    await h.dispose(t);
  });

  double offset(WidgetTester t) => t.state<ScrollableState>(find.byType(Scrollable).first).position.pixels;

  testWidgets('opening and closing the search keeps the scroll', (t) async {
    final h = await open(t, width: 900);
    t.view.physicalSize = const Size(900, 300);
    await _settle(t);
    await t.drag(find.byType(ListView).first, const Offset(0, -150));
    await _settle(t);
    final before = offset(t);
    expect(before, greaterThan(0));
    ProviderScope.containerOf(t.element(find.byType(LibraryScreen))).read(librarySearchRequestProvider.notifier).request();
    await _settle(t);
    expect(find.byType(CcSearchField).hitTestable(), findsOneWidget);
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(offset(t), before);
    await h.dispose(t);
  });

  testWidgets('at text scale 2.0 the header and the field are whole', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final h = await open(t, width: 360);
    expect(t.takeException(), isNull);
    expect(find.descendant(of: find.byType(TabHeader), matching: find.text('Libreria')), findsOneWidget);
    await t.tap(find.descendant(of: find.byType(TabHeader), matching: find.byIcon(Icons.search_rounded)));
    await _settle(t);
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('with the activity chip showing, the title is not cut to an ellipsis', (t) async {
    t.view.physicalSize = const Size(360, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 4);
    await h.pump(
      t,
      const LibraryScreen(),
      textScale: 1.3,
      extraOverrides: [
        activityProvider.overrideWithValue(const ActivityState([
          ActivityItem(kind: ActivityKind.scan, key: 'scan', name: null, progress: 0.3),
        ], [])),
      ],
    );
    await _settle(t);
    expect(find.byType(ActivityButton), findsOneWidget);
    final p = t.renderObject<RenderParagraph>(find.text('Libreria'));
    expect(p.didExceedMaxLines, isFalse);
    expect(t.getSize(find.text('Libreria')).width, greaterThan(60));
    expect(find.text('Libreria'), findsOneWidget);
    await h.dispose(t);
  });

  Future<void> openSearch(WidgetTester t) async {
    await t.tap(find.byIcon(Icons.search_rounded));
    await _settle(t);
  }

  Future<void> type(WidgetTester t, String text, {bool wait = true}) async {
    await t.enterText(find.byType(TextField), text);
    if (!wait) return;
    await t.pump(const Duration(milliseconds: 300));
    await indexReady(t);
    await _settle(t);
  }

  testWidgets('search trims the text; only spaces show nothing', (t) async {
    final h = await open(t, width: 900);
    await openSearch(t);
    await type(t, '  Song  ');
    expect(find.text('Song 0'), findsOneWidget);
    await type(t, '     ');
    expect(find.text('Brani'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('typing again inside the debounce searches only the last text', (t) async {
    final h = await open(t, width: 900);
    await openSearch(t);
    await type(t, 'Song 0', wait: false);
    await t.pump(const Duration(milliseconds: 100));
    await type(t, 'Song 1');
    Finder row(String s) =>
        find.descendant(of: find.byType(LibraryResults), matching: find.text(s));
    expect(row('Song 1'), findsOneWidget);
    expect(row('Song 0'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('closing before the debounce leaves no old text or results', (t) async {
    final h = await open(t, width: 900);
    await openSearch(t);
    await type(t, 'Song', wait: false);
    await t.binding.handlePopRoute();
    await _settle(t);
    await openSearch(t);
    expect(t.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    expect(find.text('Brani'), findsNothing);
    expect(find.text('Song 0'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('Esc closes the search and it reopens empty', (t) async {
    final h = await open(t, width: 900);
    await openSearch(t);
    await type(t, 'Song');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settle(t);
    expect(find.byType(CcSearchField), findsNothing);
    await openSearch(t);
    expect(t.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    await h.dispose(t);
  });

  testWidgets('with reduced motion the search opens at once', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = await open(t, width: 900);
    await t.tap(find.byIcon(Icons.search_rounded));
    await t.pump();
    await t.pump();
    expect(find.byType(CcSearchField), findsOneWidget);
    expect(find.text('Libreria').hitTestable(), findsNothing);
    await h.dispose(t);
  });

  testWidgets('sort button: one node that says criterion and direction', (t) async {
    final semantics = t.ensureSemantics();
    final h = await open(t);
    await openKind(t, 'Album');
    expect(find.bySemanticsLabel('Ordina per: Ultimo ascolto, Prima i più recenti'), findsOneWidget);
    // The starting direction is said, not written.
    expect(find.textContaining('Ordina per Ultimo ascolto'), findsOneWidget);
    final c = ProviderScope.containerOf(t.element(find.byType(LibraryScreen, skipOffstage: false)));
    c.read(listSortProvider(ListScreen.albums).notifier).set(const SortSpec(SortKey.recent, true));
    await t.pumpAndSettle();
    expect(find.textContaining('Ultimo ascolto, prima i meno recenti'), findsOneWidget);
    semantics.dispose();
    await h.dispose(t);
  });

  testWidgets('sort sheet: albums and artists have their criteria; «Più ascoltati» is saved descending', (t) async {
    final h = await open(t);
    await openKind(t, 'Album');
    await t.tap(find.byKey(const ValueKey('sort-button')));
    await t.pumpAndSettle();
    expect(find.text('Data di aggiunta'), findsOneWidget);
    expect(find.text('Numero di brani'), findsOneWidget);
    await t.tap(find.text('Più ascoltati'));
    await t.pumpAndSettle();
    final c = ProviderScope.containerOf(t.element(find.byType(LibraryScreen, skipOffstage: false)));
    expect(c.read(listSortProvider(ListScreen.albums)), const SortSpec(SortKey.plays, false));
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await openKind(t, 'Artisti');
    await t.tap(find.byKey(const ValueKey('sort-button'))); // the artists keep their own order
    await t.pumpAndSettle();
    expect(find.text('Numero di album'), findsOneWidget);
    expect(find.text('Anno'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('wide: first start is a grid, and the choice and density survive a restart', (t) async {
    final h = await open(t, width: 1440);
    await openKind(t, 'Album');
    expect(find.byIcon(Icons.view_list_rounded), findsOneWidget, reason: 'grid shown: the toggle offers the list');
    expect(find.byKey(const ValueKey('library-density')), findsOneWidget);
    await t.tap(find.text('L'));
    await _settle(t);
    await t.tap(find.byIcon(Icons.view_list_rounded));
    await _settle(t);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    final s = (await t.runAsync(() async => (await SettingsStore.open()).readSettings()))!;
    expect((s.libraryGrid, s.libraryDensity), (false, 2));
    await h.dispose(t);
  });

  testWidgets('wide: an old saved «false» that was never a choice still starts as a grid', (t) async {
    SharedPreferences.setMockInitialValues({'storageMode': 'device', 'libraryGrid': false});
    final old = (await t.runAsync(() async => (await SettingsStore.open()).readSettings()))!;
    expect(old.libraryGrid, isNull);
    final store = (await t.runAsync(() async => await SettingsStore.open()))!;
    await t.runAsync(() => store.writeSettings(old.copyWith(libraryGrid: false)));
    final chosen = (await t.runAsync(() async => (await SettingsStore.open()).readSettings()))!;
    expect(chosen.libraryGrid, isFalse, reason: 'a real choice is kept');
  });

  testWidgets('phone: Album and Artisti start as a list, no density control', (t) async {
    final h = await open(t);
    await openKind(t, 'Artisti');
    expect(find.text('1 artista'), findsOneWidget);
    expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
    expect(find.byKey(const ValueKey('library-density')), findsNothing);
    await h.dispose(t);
  });

  testWidgets('the grid has no Statistiche shortcut (D-484)', (t) async {
    final h = await open(t, width: 360);
    expect(find.text('Statistiche'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('Generi opens the local genres and a genre opens its tracks', (t) async {
    t.view.physicalSize = const Size(360, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t);
    await h.pump(
      t,
      const LibraryGenresScreen(),
      extraOverrides: [
        genresProvider.overrideWith((ref) => Stream.value(const [GenreSummary('Rock', 3)])),
      ],
    );
    await _settle(t);
    expect(find.text('Rock'), findsOneWidget);
    await t.tap(find.text('Rock'));
    await _settle(t);
    expect(find.byType(GenreScreen), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('Generi with no genres says so instead of a blank page', (t) async {
    final h = await Harness.create(t);
    await h.pump(
      t,
      const LibraryGenresScreen(),
      extraOverrides: [genresProvider.overrideWith((ref) => Stream.value(const []))],
    );
    await _settle(t);
    expect(find.byType(EmptyState), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('Library has a Generi shortcut that opens the genres screen', (t) async {
    final h = await open(t, width: 360);
    await t.tap(find.text('Generi'));
    await _settle(t);
    expect(find.byType(LibraryGenresScreen), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('A–Z headers follow leadingLetter', (t) async {
    final h = await open(t, tracks: 0);
    var i = 0;
    for (final album in ['Abba', 'Ägypten', '1999', 'Beta']) {
      await h.db
          .into(h.db.tracks)
          .insert(
            TracksCompanion.insert(
              path: '/m/x${i++}.mp3',
              title: 'T$i',
              albumKey: 'a|$album',
              format: 'mp3',
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: i,
              artist: const Value('Zed'),
              album: Value(album),
            ),
          );
    }
    await _settle(t);
    await openKind(t, 'Album');
    expect(find.text('A'), findsNothing);
    await t.tap(find.byKey(const ValueKey('sort-button')));
    await t.pumpAndSettle();
    await t.tap(find.text('Titolo').last);
    await t.pumpAndSettle();
    await _settle(t);
    // Headers only: covers may also show an initial.
    Finder header(String x) => find.byWidgetPredicate(
      (w) =>
          w is Text &&
          w.data == x &&
          w.style?.color == CcColors.notte.accentSoft,
    );
    for (final x in ['A', 'B', '#']) {
      expect(header(x), findsOneWidget, reason: x);
    }
    await h.dispose(t);
  });

  testWidgets('the scroll strip shows from alphaScrollerMinItems entries on', (t) async {
    final h = await open(t, tracks: 0);
    final handle = find.byKey(const ValueKey('scroller-handle'));
    for (var i = 0; i < alphaScrollerMinItems; i++) {
      await h.db.into(h.db.tracks).insert(
        TracksCompanion.insert(
          path: '/m/s$i.mp3',
          title: 'T$i',
          albumKey: 'a|album $i',
          format: 'mp3',
          sizeBytes: 1,
          mtimeMs: 1,
          addedAt: i,
          artist: const Value('Zed'),
          album: Value('Album $i'),
        ),
      );
    }
    await _settle(t);
    await openKind(t, 'Album');
    expect(handle, findsNothing, reason: 'by last played: no strip');
    final c = ProviderScope.containerOf(t.element(find.byType(LibraryScreen, skipOffstage: false)));
    c.read(listSortProvider(ListScreen.albums).notifier).set(SortSpec.title);
    await t.pumpAndSettle();
    expect(handle, findsOneWidget);
    await h.dispose(t);
  });
}
