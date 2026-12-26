import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/providers/list_sort_providers.dart';
import 'package:codecore/ui/screens/library/all_tracks_screen.dart';
import 'package:codecore/ui/screens/library/favorites_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

// Phase 264: what every Library screen with search and «Ordina per» must keep.
Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120))); // fixed wait: the database answers on real time
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _title(Harness h, int id, TracksCompanion change) =>
    (h.db.update(h.db.tracks)..where((t) => t.id.equals(id))).write(change);

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump(const Duration(milliseconds: 400));
  await _settle(tester);
}

void main() {
  testWidgets('the search ignores accents', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester, tracks: 2);
    await tester.runAsync(() => _title(h, 1, const TracksCompanion(title: Value('Perché no'))));
    await h.pump(tester, const AllTracksScreen());
    await _settle(tester);
    await _type(tester, 'perche');
    expect(find.text('Perché no'), findsOneWidget);
    expect(find.text('Song 1'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('a track without its file or ignored is not listed', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester, tracks: 3);
    await tester.runAsync(() async {
      await _title(h, 1, const TracksCompanion(missing: Value(true)));
      await _title(h, 2, const TracksCompanion(ignored: Value(true)));
    });
    await h.pump(tester, const AllTracksScreen());
    await _settle(tester);
    expect(find.text('Song 0'), findsNothing);
    expect(find.text('Song 1'), findsNothing);
    expect(find.text('Song 2'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('All tracks: no tracks and no results say different things', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester, tracks: 2);
    await h.pump(tester, const AllTracksScreen());
    await _settle(tester);
    await _type(tester, 'zzz');
    expect(find.text('Nessun risultato per “zzz”'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('favourites: newest first by default, a chosen order wins', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester, tracks: 3);
    // Song 1 was hearted last, then Song 0, then Song 2.
    await tester.runAsync(() async {
      for (final (id, at) in const [(1, 200), (2, 300), (3, 100)]) {
        await _title(h, id, TracksCompanion(isFavorite: const Value(true), favoritedAt: Value(at)));
      }
    });
    await h.pump(tester, const FavoritesScreen());
    await _settle(tester);
    double y(String t) => tester.getTopLeft(find.text(t)).dy;
    expect(y('Song 1'), lessThan(y('Song 0')));
    expect(y('Song 0'), lessThan(y('Song 2')));
    final c = ProviderScope.containerOf(tester.element(find.byType(FavoritesScreen)));
    c.read(listSortProvider(ListScreen.favorites).notifier).set(SortSpec.title);
    await _settle(tester);
    expect(y('Song 0'), lessThan(y('Song 1')));
    expect(y('Song 1'), lessThan(y('Song 2')));
    // Ordering by «added to favourites» really reorders, both ways.
    c.read(listSortProvider(ListScreen.favorites).notifier).set(const SortSpec(SortKey.favorited, true));
    await _settle(tester);
    expect(y('Song 2'), lessThan(y('Song 0')));
    expect(y('Song 0'), lessThan(y('Song 1')));
    await h.dispose(tester);
  });

  testWidgets('favourites with nothing hearted say so, without «Ordina per»', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester, tracks: 2);
    await h.pump(tester, const FavoritesScreen());
    await _settle(tester);
    expect(find.text('Nessun preferito, per ora'), findsOneWidget);
    expect(find.byKey(const ValueKey('sort-button')), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('favourites: the search ignores accents and has its own empty state', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester, tracks: 2);
    // Written before the page: a write after it, inside runAsync, hangs.
    await tester.runAsync(() async {
      await _title(h, 1, const TracksCompanion(isFavorite: Value(true), title: Value('Perché no')));
      await _title(h, 2, const TracksCompanion(isFavorite: Value(true)));
    });
    await h.pump(tester, const FavoritesScreen());
    await _settle(tester);
    await _type(tester, 'perche');
    expect(find.text('Perché no'), findsOneWidget);
    expect(find.text('Song 1'), findsNothing);
    await _type(tester, 'zzz');
    expect(find.text('Nessun risultato per “zzz”'), findsOneWidget);
    expect(find.text('Nessun preferito, per ora'), findsNothing);
    await h.dispose(tester);
  });
}
