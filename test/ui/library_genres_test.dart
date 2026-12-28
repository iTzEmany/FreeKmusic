import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/providers/genre_search_progress.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart';
import 'package:codecore/ui/screens/library/library_genres_screen.dart';
import 'package:codecore/ui/screens/search/genre_screen.dart';
import 'package:codecore/ui/widgets/genre_edit_sheet.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

// Phase 273: the tiles, the genre page with its styles, rename, merge and the choice by hand.

// Songs 1-3 trap, 4 drill (too few for a row), 5 plain hip hop, 6 jazz, 7 none.
const _genres = ['Trap', 'Trap', 'Trap', 'Drill', 'Hip-Hop', 'Jazz', null];

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 2; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100))); // fixed wait: the database answers on real time
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<Harness> _open(WidgetTester tester, Widget screen, {Size size = const Size(400, 1600), List<Override> extra = const []}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester, tracks: _genres.length);
  await tester.runAsync(() async {
    for (final (i, g) in _genres.indexed) {
      await (h.db.update(h.db.tracks)..where((t) => t.id.equals(i + 1))).write(TracksCompanion(genre: Value(g)));
    }
    await GenrePickRepository(h.db).refresh();
  });
  await h.pump(tester, screen, extraOverrides: [genreMixProvider.overrideWith((ref, f) => const Stream.empty()), ...extra]);
  await _settle(tester);
  return h;
}

Finder _key(String key) => find.byKey(ValueKey(key));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await _settle(tester);
}

void main() {
  testWidgets('tiles: count, main styles, biggest first, «Senza genere» last; a style found opens chosen', (tester) async {
    final semantics = tester.ensureSemantics();
    final h = await _open(tester, const LibraryGenresScreen());
    expect(find.text('2 generi, 7 brani'), findsOneWidget);
    expect(find.bySemanticsLabel('Hip hop, 5 brani, Trap'), findsOneWidget);
    expect(tester.getTopLeft(_key('genre-none')).dy, greaterThan(tester.getTopLeft(_key('genre-jazz')).dy));
    await tester.enterText(find.byType(TextField), 'trap');
    await _settle(tester);
    expect(_key('genre-jazz'), findsNothing);
    await _tap(tester, _key('genre-hiphop'));
    expect(find.byType(GenreScreen), findsOneWidget);
    expect(find.text('3 brani'), findsOneWidget);
    semantics.dispose();
    await h.dispose(tester);
  });

  testWidgets('the search progress line shows while a search runs', (tester) async {
    final h = await _open(tester, const LibraryGenresScreen(),
        extra: [genreSearchProgressProvider.overrideWithValue((done: 3, total: 7))]);
    expect(find.text('Sto cercando generi più precisi, 3 di 7'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('styles: a row filters the songs, «Altro» holds the rest, closed it stays, and is remembered',
      (tester) async {
    final semantics = tester.ensureSemantics();
    final h = await _open(tester, const GenreScreen(genre: 'hiphop'));
    expect(find.text('5 brani, 71% della Libreria'), findsOneWidget);
    expect(find.bySemanticsLabel('Trap, 3 brani su 5'), findsOneWidget);
    expect(find.bySemanticsLabel('Altro, 2 brani su 5'), findsOneWidget);
    await _tap(tester, _key('genre-style-hiphop.trap'));
    expect(find.text('3 brani'), findsOneWidget);
    expect(find.text('Song 3'), findsNothing);
    await _tap(tester, _key('genre-styles-header'));
    expect(find.text('Trap, 3 brani'), findsOneWidget);
    expect(h.store.genreStylesOpen, isFalse);
    await _tap(tester, _key('genre-styles-clear'));
    expect(find.text('Stili, 2'), findsOneWidget);
    expect(find.text('Song 3'), findsOneWidget);
    await _tap(tester, _key('genre-styles-header'));
    await _tap(tester, _key('genre-style-+rest'));
    expect(find.text('Song 0'), findsNothing);
    expect(find.text('Song 3'), findsOneWidget);
    expect(find.text('Song 4'), findsOneWidget);
    semantics.dispose();
    await h.dispose(tester);
  });

  testWidgets('scrolled past, the chosen style stays under the title', (tester) async {
    final h = await _open(tester, const GenreScreen(genre: 'hiphop', style: 'hiphop.trap'), size: const Size(400, 260));
    expect(_key('genre-styles-pinned'), findsNothing);
    final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    position.jumpTo(position.maxScrollExtent);
    await _settle(tester);
    expect(find.descendant(of: _key('genre-styles-pinned'), matching: find.text('Trap, 3 brani')), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('three dots: rename and merge the genre, the page follows, both undone', (tester) async {
    final h = await _open(tester, const GenreScreen(genre: 'jazz'));
    await _tap(tester, _key('genre-more'));
    await _tap(tester, find.text('Rinomina'));
    await tester.enterText(find.byType(TextField), 'Swing mio');
    await _tap(tester, find.text('Salva'));
    expect(find.widgetWithText(AppBar, 'Swing mio'), findsOneWidget);

    await _tap(tester, _key('genre-more'));
    await _tap(tester, find.text('Unisci a un altro genere'));
    await _tap(tester, _key('merge-hiphop'));
    expect(find.text('Il brano passa in Hip hop, anche quelli che arriveranno. I file non cambiano.'), findsOneWidget);
    await _tap(tester, find.widgetWithText(FilledButton, 'Unisci'));
    expect(find.widgetWithText(AppBar, 'Hip hop'), findsOneWidget);
    expect(find.text('6 brani, 86% della Libreria'), findsOneWidget);

    await _tap(tester, _key('genre-more'));
    await _tap(tester, find.text('Separa Swing mio'));
    expect(find.widgetWithText(AppBar, 'Swing mio'), findsOneWidget);
    await _tap(tester, _key('genre-more'));
    await _tap(tester, find.text('Torna al nome originale'));
    expect(find.widgetWithText(AppBar, 'Jazz'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('«Genere» of a song: genre, a new style, then back to the automatic choice', (tester) async {
    late BuildContext context;
    final h = await _open(tester, Scaffold(body: Builder(builder: (c) {
      context = c;
      return const SizedBox();
    })));
    final repo = GenrePickRepository(h.db);
    Future<TrackGenrePick?> pick() => tester.runAsync<TrackGenrePick?>(() => repo.pickOf(6));
    final track = (await tester.runAsync(() => (h.db.select(h.db.tracks)..where((t) => t.id.equals(6))).getSingle()))!;
    showGenreSheet(context, [track]).ignore();
    await _settle(tester);
    expect(find.text('Genere di «Song 5»'), findsOneWidget);
    await _tap(tester, _key('pick-genre-rock'));
    await _tap(tester, _key('pick-style-new'));
    await tester.enterText(find.byType(TextField), 'Stoner mio');
    await _tap(tester, find.text('Salva').last);
    await _tap(tester, find.widgetWithText(FilledButton, 'Salva'));
    expect(await pick(), (genre: 'rock', style: 'rock.u:Stoner mio', byHand: true));

    showGenreSheet(context, [track]).ignore();
    await _settle(tester);
    await _tap(tester, _key('pick-auto'));
    expect(await pick(), (genre: 'jazz', style: null, byHand: false));
    await h.dispose(tester);
  });

  testWidgets('«Genere» saved as it was writes nothing', (tester) async {
    late BuildContext context;
    final h = await _open(tester, Scaffold(body: Builder(builder: (c) {
      context = c;
      return const SizedBox();
    })));
    final track = (await tester.runAsync(() => (h.db.select(h.db.tracks)..where((t) => t.id.equals(6))).getSingle()))!;
    showGenreSheet(context, [track]).ignore();
    await _settle(tester);
    await _tap(tester, find.widgetWithText(FilledButton, 'Salva'));
    final pick = await tester.runAsync<TrackGenrePick?>(() => GenrePickRepository(h.db).pickOf(6));
    expect(pick, (genre: 'jazz', style: null, byHand: false));
    await h.dispose(tester);
  });
}
