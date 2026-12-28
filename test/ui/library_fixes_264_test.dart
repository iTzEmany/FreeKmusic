import 'dart:async';

import 'package:audio_service/audio_service.dart' show AudioServiceShuffleMode;
import 'package:codecore/providers/genre_list_providers.dart';
import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/list_shuffle_providers.dart';
import 'package:codecore/providers/list_sort_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart';
import 'package:codecore/services/shuffle_plus/genre_mix.dart';
import 'package:codecore/ui/screens/library/all_tracks_screen.dart';
import 'package:codecore/ui/screens/library/favorites_screen.dart';
import 'package:codecore/ui/screens/library/library_genres_screen.dart';
import 'package:codecore/ui/screens/search/genre_screen.dart';
import 'package:codecore/ui/widgets/shuffle_button.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

// Phase 264, fix round 1.
Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150))); // fixed wait: the database answers on real time
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

const _song = YtResult(id: 'a', title: 'Online a', channel: 'Chan', duration: Duration(minutes: 3), artists: ['Chan']);
const _mix = GenreMixState(suggested: [(result: _song, seedTitle: 'Song 0')]);

void _size(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<Harness> _open(
  WidgetTester tester,
  Widget screen, {
  int tracks = 6,
  Size size = const Size(400, 1600),
  List<Override> overrides = const [],
}) async {
  _size(tester, size);
  final h = await Harness.create(tester, tracks: tracks, radio: true);
  await tester.runAsync(
    () async {
      await h.db.update(h.db.tracks).write(const TracksCompanion(genre: Value('Rock'), isFavorite: Value(true)));
      await GenrePickRepository(h.db).refresh();
    },
  );
  await h.pump(tester, screen, extraOverrides: overrides);
  await _settle(tester);
  return h;
}

var _reads = 0;

Future<Harness> _genre(WidgetTester tester, {GenreMixState mix = _mix, Size size = const Size(400, 1600), int tracks = 6}) {
  _reads = 0;
  return _open(
    tester,
    const GenreScreen(genre: 'rock'),
    tracks: tracks,
    size: size,
    overrides: [
      genreMixProvider.overrideWith((ref, genre) {
        _reads++;
        return Stream.value(mix);
      }),
    ],
  );
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

ShuffleMode _own(WidgetTester tester) => _container(tester).read(listShuffleProvider(GenreShuffleKey('rock')));

/// The page's pill: off, shuffle, Casuale+.
Future<void> _tapPill(WidgetTester tester) async {
  await tester.tap(find.byType(ShufflePill));
  await _settle(tester);
}

Future<void> _plus(WidgetTester tester) async {
  await _tapPill(tester);
  await _tapPill(tester);
  expect(_own(tester), ShuffleMode.plus);
}

Future<void> _play(WidgetTester tester, Harness h, Finder f) async {
  await tester.tap(f);
  await pumpUntil(tester, () => h.handler.queueIds.isNotEmpty);
  await _settle(tester);
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump(const Duration(milliseconds: 400));
  await _settle(tester);
}

final _badge = find.byKey(const ValueKey('shuffle-plus-badge'));
List<int> _queue(Harness h) => [for (final id in h.handler.queueIds) id.value];

void main() {
  testWidgets('genre: Casuale+, Play: button and page agree; shuffle off from the system ends both', (tester) async {
    final h = await _genre(tester);
    await _plus(tester);
    await _play(tester, h, find.text('Riproduci'));
    expect(_badge, findsOneWidget);
    expect(find.text('Suggerito'), findsOneWidget);
    expect(find.text('Casuale+ attivo'), findsOneWidget);
    final reads = _reads;

    await tester.runAsync(() => h.handler.setShuffleMode(AudioServiceShuffleMode.none));
    await _settle(tester);
    expect(_own(tester), ShuffleMode.off);
    expect(_badge, findsNothing);
    expect(find.text('Suggerito'), findsNothing);
    expect(find.text('Casuale+ attivo'), findsNothing);
    expect(_reads, reads);

    // Plain shuffle from the system is the page's choice too.
    await tester.runAsync(() => h.handler.setShuffleMode(AudioServiceShuffleMode.all));
    await _settle(tester);
    expect(_own(tester), ShuffleMode.shuffle);
    await h.dispose(tester);
  });

  testWidgets('genre: with its queue playing without shuffle, the page button turns Casuale+ off', (tester) async {
    final h = await _genre(tester);
    await _plus(tester);
    await _play(tester, h, find.text('Song 1'));
    expect(h.handler.shuffleEnabled, isFalse);
    expect(_badge, findsOneWidget);
    await _tapPill(tester);
    expect(_own(tester), ShuffleMode.off);
    expect(h.handler.shuffleEnabled, isFalse);
    expect(find.text('Suggerito'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('genre: searching narrows the rows and the tapped queue, not what Play queues', (tester) async {
    final h = await _genre(tester);
    await _plus(tester);
    await tester.tap(find.byKey(const ValueKey('genre-search')));
    await _settle(tester);
    await _type(tester, 'song 1');
    expect(find.text('Song 1'), findsOneWidget);
    expect(find.text('Song 0'), findsNothing);
    expect(find.text('Suggerito'), findsNothing);
    expect(find.text('Casuale+ attivo'), findsNothing);
    await _play(tester, h, find.text('Riproduci'));
    expect(_queue(h).where((id) => QueueId(id).isOnline), hasLength(1));
    expect(_queue(h), hasLength(7));
    await tester.tap(find.text('Song 1'));
    await pumpUntil(tester, () => h.handler.queueIds.length == 1);
    expect(_queue(h), [2]);
    await h.dispose(tester);
  });

  testWidgets('genre: Casuale+ survives a track leaving the genre', (tester) async {
    final h = await _genre(tester);
    await _plus(tester);
    unawaited((h.db.update(h.db.tracks)..where((t) => t.id.equals(1))).write(const TracksCompanion(missing: Value(true))));
    await _settle(tester);
    expect(find.text('Song 0'), findsNothing);
    expect(_badge, findsOneWidget);
    expect(find.text('Suggerito'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('genre: a mix that ends with nothing says so', (tester) async {
    final h = await _genre(tester, mix: const GenreMixState());
    await _plus(tester);
    expect(find.text('Nessun suggerimento trovato per questo genere'), findsOneWidget);
    expect(find.text('Casuale+ attivo'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('genre: «Ordina per» reorders the rows', (tester) async {
    final h = await _genre(tester);
    double y(String t) => tester.getTopLeft(find.text(t)).dy;
    final c = _container(tester);
    c.read(listSortProvider(ListScreen.genre).notifier).set(SortSpec.title);
    await _settle(tester);
    expect(y('Song 0'), lessThan(y('Song 5')));
    c.read(listSortProvider(ListScreen.genre).notifier).set(const SortSpec(SortKey.title, false));
    await _settle(tester);
    expect(y('Song 5'), lessThan(y('Song 0')));
    await h.dispose(tester);
  });

  for (final (name, screen) in <(String, Widget)>[
    ('genre', const GenreScreen(genre: 'rock')),
    ('favorites', const FavoritesScreen()),
  ]) {
    testWidgets('$name: the search field stays under the title while the rows scroll', (tester) async {
      final h = await _open(tester, screen, tracks: 30, size: const Size(400, 700), overrides: [
        genreMixProvider.overrideWith((ref, genre) => const Stream.empty()),
      ]);
      // The genre page keeps its field behind the lens of the app bar.
      if (name == 'genre') {
        await tester.tap(find.byKey(const ValueKey('genre-search')));
        await _settle(tester);
      }
      // Not a drag: a row is draggable on the desktop the tests run on.
      tester.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(900);
      await _settle(tester);
      if (name == 'favorites') expect(find.byKey(const ValueKey('collection-name')).hitTestable(), findsNothing);
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      await h.dispose(tester);
    });
  }

  testWidgets('downloaded saves its own order, not the one of All tracks', (tester) async {
    _size(tester, const Size(400, 900));
    final h = await Harness.create(tester, tracks: 2);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await h.pump(tester, const AllTracksScreen(downloadedNoPlaylist: true), extraOverrides: [
      downloadedNoPlaylistProvider.overrideWith((ref, q) => Stream.value(rows!)),
    ]);
    await _settle(tester);
    final before = _container(tester).read(listSortProvider(ListScreen.tracks));
    await tester.tap(find.byKey(const ValueKey('sort-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Durata').last);
    await tester.pumpAndSettle();
    expect(_container(tester).read(listSortProvider(ListScreen.downloaded)).key, SortKey.duration);
    expect(_container(tester).read(listSortProvider(ListScreen.tracks)), before);
    await h.dispose(tester);
  });

  for (final width in const [400.0, 1200.0]) {
    testWidgets('favorites $width: a row tap while searching queues the list shown', (tester) async {
      final h = await _open(tester, const FavoritesScreen(), size: Size(width, 1000));
      await _type(tester, 'song 3');
      await _play(tester, h, find.text('Song 3'));
      expect(_queue(h), [4]);
      await h.dispose(tester);
    });
  }

  testWidgets('genres: search ignores accents; both orders, ties by name', (tester) async {
    final h = await _open(tester, const LibraryGenresScreen(), overrides: [
      genreListProvider.overrideWith((ref) => Stream.value([(id: 'reggae', count: 2, coverKey: null, styles: const <({String id, int count})>[]), (id: 'electronic', count: 2, coverKey: null, styles: const <({String id, int count})>[]), (id: 'blues', count: 5, coverKey: null, styles: const <({String id, int count})>[])])),
      genreRulesProvider.overrideWith((ref) => Stream.value(const {
            'reggae': GenreRule(id: 'reggae', name: 'Zouk'),
            'electronic': GenreRule(id: 'electronic', name: 'Électro'),
          })),
    ]);
    List<String> names() {
      final found = [
        for (final n in ['Blues', 'Électro', 'Zouk'])
          if (find.text(n).evaluate().isNotEmpty) n,
      ];
      Offset at(String n) => tester.getTopLeft(find.text(n));
      return found..sort((a, b) => at(a).dy == at(b).dy ? at(a).dx.compareTo(at(b).dx) : at(a).dy.compareTo(at(b).dy));
    }

    expect(names(), ['Blues', 'Électro', 'Zouk']);
    final sort = _container(tester).read(listSortProvider(ListScreen.genres).notifier);
    sort.set(const SortSpec(SortKey.trackCount, true));
    await _settle(tester);
    expect(names(), ['Électro', 'Zouk', 'Blues']);
    sort.set(SortSpec.title);
    await _settle(tester);
    expect(names(), ['Blues', 'Électro', 'Zouk']);
    sort.set(const SortSpec(SortKey.title, false));
    await _settle(tester);
    expect(names(), ['Zouk', 'Électro', 'Blues']);
    await _type(tester, 'electro');
    expect(names(), ['Électro']);
    await h.dispose(tester);
  });
}
