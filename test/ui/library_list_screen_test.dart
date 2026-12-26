// Fase 263.4-5: the common screen of Playlist, Album and Artisti, its orders, filters and states.
import 'dart:async';

import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/library_queries.dart' show AlbumSummary;
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_kinds.dart' show LibraryFilter;
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/list_sort_providers.dart';
import 'package:codecore/ui/screens/library/albums_screen.dart';
import 'package:codecore/ui/screens/library/artists_screen.dart';
import 'package:codecore/ui/screens/library/library_screen.dart';
import 'package:codecore/ui/screens/playlists/playlists_screen.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/shell/desktop_sidebar.dart';
import 'package:codecore/ui/widgets/cover_image.dart';
import 'package:codecore/ui/widgets/empty_state.dart';
import 'package:codecore/ui/widgets/error_state.dart';
import 'package:codecore/ui/widgets/library_filter_bar.dart';
import 'package:codecore/ui/widgets/skeleton.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

/// One album per row, each by its own artist. Written in the test zone, where the database was opened.
Future<void> _album(AppDatabase db, String title, {int added = 1, int? played, String? cover, bool stream = false}) =>
    db.into(db.tracks).insert(TracksCompanion.insert(
          path: stream ? 'stream:youtube:$title' : '/m/$title.mp3',
          title: 'T $title',
          albumKey: 'by $title|$title',
          format: 'mp3',
          sizeBytes: 1,
          mtimeMs: 1,
          addedAt: added,
          artist: Value('By $title'),
          album: Value(title),
          lastPlayedAt: Value(played),
          coverKey: Value(cover),
          kind: Value(stream ? 2 : 0),
          saved: Value(stream),
        ));

Future<void> _playlist(AppDatabase db, String name, int created) =>
    db.into(db.playlists).insert(PlaylistsCompanion.insert(name: name, createdAt: created));

void main() {
  Future<Harness> open(WidgetTester t, Widget screen,
      {Future<void> Function(AppDatabase db)? seed, List<Override> extra = const [], Size size = const Size(400, 1400)}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t);
    if (seed != null) await seed(h.db);
    await h.pump(t, screen, extraOverrides: extra);
    return h;
  }

  Future<void> see(WidgetTester t, String text) =>
      pumpUntil(t, () => find.text(text).evaluate().isNotEmpty, step: const Duration(milliseconds: 100), reason: text);

  List<String> byHeight(WidgetTester t, List<String> names) =>
      [...names]..sort((a, b) => t.getTopLeft(find.text(a)).dy.compareTo(t.getTopLeft(find.text(b)).dy));

  ProviderContainer container(WidgetTester t, Finder f) => ProviderScope.containerOf(t.element(f));

  Future<void> sortBy(WidgetTester t, Type screen, ListScreen list, SortSpec spec) async {
    container(t, find.byType(screen)).read(listSortProvider(list).notifier).set(spec);
    await t.pumpAndSettle();
  }

  const names = ['Bravo', 'Alfa', 'Carlo'];

  Future<void> threeAlbums(AppDatabase db) async {
    await _album(db, 'Bravo', added: 3, played: 10);
    await _album(db, 'Alfa', added: 1, played: 30);
    await _album(db, 'Carlo', added: 2, played: 20);
  }

  testWidgets('Album: the chosen order orders the list', (t) async {
    final h = await open(t, const AlbumsScreen(), seed: threeAlbums);
    await see(t, 'Bravo');
    expect(byHeight(t, names), ['Alfa', 'Carlo', 'Bravo'], reason: 'last played first');
    await sortBy(t, AlbumsScreen, ListScreen.albums, SortSpec.title);
    expect(byHeight(t, names), ['Alfa', 'Bravo', 'Carlo']);
    await sortBy(t, AlbumsScreen, ListScreen.albums, const SortSpec(SortKey.added, false));
    expect(byHeight(t, names), ['Bravo', 'Carlo', 'Alfa']);
    await h.dispose(t);
  });

  testWidgets('Artisti: the chosen order orders the list', (t) async {
    final h = await open(t, const ArtistsScreen(), seed: threeAlbums);
    await see(t, 'By Bravo');
    const artists = ['By Bravo', 'By Alfa', 'By Carlo'];
    expect(byHeight(t, artists), ['By Alfa', 'By Carlo', 'By Bravo']);
    await sortBy(t, ArtistsScreen, ListScreen.artists, SortSpec.title);
    expect(byHeight(t, artists), ['By Alfa', 'By Bravo', 'By Carlo']);
    await h.dispose(t);
  });

  Future<void> mixedPlaylists(AppDatabase db) async {
    await _playlist(db, 'Bravo', 3);
    await _playlist(db, 'Carlo', 1);
    await SmartPlaylistRepository(db, TrackRepository(db)).create(name: 'Alfa', rules: '');
  }

  testWidgets('Playlist: normal and smart together, ordered, with their chips and search', (t) async {
    final h = await open(t, const PlaylistsScreen(), seed: mixedPlaylists);
    await see(t, 'Alfa');
    await sortBy(t, PlaylistsScreen, ListScreen.playlists, SortSpec.title);
    expect(byHeight(t, names), ['Alfa', 'Bravo', 'Carlo']);
    expect(find.text('3 playlist'), findsOneWidget);
    await t.tap(find.text('Intelligenti'));
    await t.pumpAndSettle();
    expect(find.text('Bravo'), findsNothing);
    expect(find.text('Alfa'), findsOneWidget);
    await t.tap(find.text('Create da te'));
    await t.pumpAndSettle();
    expect(find.text('Alfa'), findsNothing);
    expect(find.text('2 playlist'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'brav');
    await see(t, '1 playlist');
    expect(find.text('Carlo'), findsNothing);
    await t.enterText(find.byType(TextField), 'zzz');
    await see(t, 'Nessun risultato');
    await h.dispose(t);
  });

  testWidgets('the filter is one per screen, and leaving the Library puts «Tutto» back', (t) async {
    final h = await open(t, const AppShell(), seed: (db) async {
      await _album(db, 'Local');
      await _album(db, 'Cloud', stream: true);
    });
    await t.tap(find.text('Libreria'));
    await see(t, 'Album');
    await t.tap(find.text('Album'));
    await see(t, '2 album');
    await t.tap(find.text('In streaming'));
    await see(t, '1 album');
    expect(find.text('Local'), findsNothing);
    final c = container(t, find.byType(AlbumsScreen));
    expect(c.read(libraryFilterProvider(ListScreen.artists)), LibraryFilter.all);
    expect(c.read(libraryFilterProvider(ListScreen.tracks)), LibraryFilter.all);
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await t.tap(find.text('Artisti'));
    await see(t, '2 artisti');
    await t.tap(find.text('Home'));
    await t.pumpAndSettle();
    expect(c.read(libraryFilterProvider(ListScreen.albums)), LibraryFilter.all);
    await h.dispose(t);
  });

  testWidgets('no filter changes the cover of the Album button', (t) async {
    final h = await open(t, const LibraryScreen(), seed: (db) async {
      await _album(db, 'Local', played: 20, cover: 'local');
      await _album(db, 'Cloud', played: 10, cover: 'cloud', stream: true);
    });
    String? albumCover() => t
        .widgetList<CoverImage>(find.descendant(
            of: find.ancestor(of: find.text('Album'), matching: find.byType(InkWell)).first,
            matching: find.byType(CoverImage)))
        .firstOrNull
        ?.coverKey;
    await pumpUntil(t, () => albumCover() == 'local', reason: 'cover');
    final c = container(t, find.byType(LibraryScreen));
    for (final s in [ListScreen.tracks, ListScreen.albums]) {
      c.listen(libraryFilterProvider(s), (_, _) {});
      c.read(libraryFilterProvider(s).notifier).set(LibraryFilter.stream);
    }
    c.listen(filteredAlbumsProvider, (_, _) {});
    // The filtered list has reloaded once it holds the stream album only.
    await pumpUntil(t, () => c.read(filteredAlbumsProvider).value?.length == 1, reason: 'filter applied');
    await t.pumpAndSettle();
    expect(albumCover(), 'local');
    await h.dispose(t);
  });

  testWidgets('Album: thousands of titles are normalised off the UI thread', (t) async {
    final many = [
      for (var i = 0; i < 2500; i++)
        AlbumSummary(
            albumKey: '$i', title: 'Disco $i', artist: 'X', variousArtists: false,
            trackCount: 1, durationMs: 1, year: null, coverKey: null),
    ];
    final h = await open(t, const AlbumsScreen(),
        extra: [filteredAlbumsProvider.overrideWith((_) => Stream.value(many))]);
    await see(t, '2.500 album');
    await t.enterText(find.byType(TextField), 'disco 2499');
    await t.pump(const Duration(seconds: 1));
    // Another isolate is still at work: nothing was normalised on the spot.
    expect(find.text('2.500 album'), findsOneWidget);
    await see(t, '1 album');
    await h.dispose(t);
  });

  testWidgets('switching the filter keeps the bar and the list while the new one loads', (t) async {
    final h = await open(t, const AlbumsScreen(), seed: (db) async {
      await _album(db, 'Local');
      await _album(db, 'Cloud', stream: true);
    });
    await see(t, '2 album');
    await t.tap(find.text('In streaming'));
    await t.pump(); // the new query has not answered yet
    expect(find.byType(LibraryFilterBar), findsOneWidget);
    expect(find.byType(Skeleton), findsNothing);
    await see(t, '1 album');
    await h.dispose(t);
  });

  for (final (scale, lines) in [(1.0, 1), (2.0, 2)]) {
    testWidgets('grid on 360 dp at $scale: two columns, covers fill them, title on $lines lines', (t) async {
      t.view.physicalSize = const Size(360, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final h = await Harness.create(t);
      await threeAlbums(h.db);
      await h.pump(t, const AlbumsScreen(), textScale: scale);
      await see(t, 'Bravo');
      await t.tap(find.byIcon(Icons.grid_view_rounded));
      await pumpUntil(t, () => find.byType(SliverGrid).evaluate().isNotEmpty, step: const Duration(milliseconds: 100), reason: 'grid');
      await t.pumpAndSettle();
      final covers = find.byType(CoverImage);
      // Alfa and Bravo share the first row, Carlo starts the second.
      expect(t.getTopLeft(covers.at(1)).dy, t.getTopLeft(covers.at(0)).dy);
      expect(t.getTopLeft(covers.at(2)).dy, greaterThan(t.getTopLeft(covers.at(0)).dy));
      expect(t.getSize(covers.at(0)).width, greaterThan(150));
      expect(t.widget<Text>(find.text('Alfa')).maxLines, lines);
      expect(t.takeException(), isNull);
      await h.dispose(t);
    });
  }

  testWidgets('Album subtitle: artist and year, only the artist without a year', (t) async {
    final h = await open(t, const AlbumsScreen(), seed: (db) async {
      await _album(db, 'Alfa');
      await _album(db, 'Bravo');
      await (db.update(db.tracks)..where((r) => r.album.equals('Alfa')))
          .write(const TracksCompanion(year: Value(1974)));
    });
    await see(t, 'By Alfa, 1974');
    expect(find.text('By Bravo'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('empty: icon, sentence and the action', (t) async {
    final h = await open(t, const PlaylistsScreen());
    await see(t, 'Crea playlist');
    expect(find.byType(EmptyState), findsOneWidget);
    await t.tap(find.text('Crea playlist'));
    await see(t, 'Nuova playlist intelligente');
    await h.dispose(t);
  });

  testWidgets('empty Album: «Aggiungi cartella»', (t) async {
    final h = await open(t, const AlbumsScreen());
    await see(t, 'Nessun album');
    expect(find.text('Aggiungi cartella'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a read error says so and offers «Riprova»', (t) async {
    final h = await open(t, const AlbumsScreen(),
        extra: [filteredAlbumsProvider.overrideWith((_) => Stream.error(StateError('boom')))]);
    await see(t, 'Riprova');
    expect(find.byType(ErrorState), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('loading shows the skeleton', (t) async {
    final never = StreamController<List<AlbumSummary>>();
    addTearDown(never.close);
    final h = await open(t, const AlbumsScreen(), extra: [filteredAlbumsProvider.overrideWith((_) => never.stream)]);
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(Skeleton), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('the sidebar lists normal and smart playlists, as many as the screen', (t) async {
    debugIsDesktopOverride = true;
    addTearDown(() => debugIsDesktopOverride = null);
    final h = await open(t, const AppShell(), seed: mixedPlaylists, size: const Size(1280, 900));
    final bar = find.byType(DesktopSidebar);
    Finder inBar(String s) => find.descendant(of: bar, matching: find.text(s));
    await pumpUntil(t, () => inBar('Alfa').evaluate().isNotEmpty, reason: 'sidebar');
    for (final s in names) {
      expect(inBar(s), findsOneWidget, reason: s);
    }
    expect(container(t, bar).read(playlistTotalProvider), 3);
    await h.dispose(t);
  });
}
