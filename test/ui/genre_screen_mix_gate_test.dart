import 'dart:async';

import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart';
import 'package:codecore/services/shuffle_plus/genre_mix.dart';
import 'package:codecore/ui/screens/search/genre_screen.dart';
import 'package:codecore/ui/widgets/shuffle_button.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

// Phase 264: what the genre page lists of the saved tracks, and the Casuale+
// gate of the online suggestions (F-1860, D-1130).
Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150))); // fixed wait: the database answers on real time
  await tester.pump(const Duration(milliseconds: 300));
}

const _song = YtResult(id: 'a', title: 'Online a', channel: 'Chan', duration: Duration(minutes: 3), artists: ['Chan']);

Future<void> _tapPill(WidgetTester tester) async {
  await tester.tap(find.byType(ShufflePill));
  await _settle(tester);
}

Future<Harness> _open(
  WidgetTester tester, {
  Map<int, TracksCompanion> changes = const {},
  Stream<GenreMixState> Function()? mix,
  int tracks = 3,
}) async {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester, tracks: tracks, radio: true);
  await tester.runAsync(() async {
    await h.db.update(h.db.tracks).write(const TracksCompanion(genre: Value('Rock')));
    for (final e in changes.entries) {
      await (h.db.update(h.db.tracks)..where((t) => t.id.equals(e.key))).write(e.value);
    }
    await GenrePickRepository(h.db).refresh();
  });
  await h.pump(
    tester,
    const GenreScreen(genre: 'rock'),
    extraOverrides: [
      genreMixProvider.overrideWith((ref, genre) => mix?.call() ?? const Stream.empty()),
    ],
  );
  await _settle(tester);
  return h;
}

void main() {
  testWidgets('genre: a track without its file or ignored is not listed', (tester) async {
    final h = await _open(tester, changes: const {
      1: TracksCompanion(missing: Value(true)),
      2: TracksCompanion(ignored: Value(true)),
    });
    expect(find.text('Song 0'), findsNothing);
    expect(find.text('Song 1'), findsNothing);
    expect(find.text('Song 2'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('genre: searching its tracks ignores accents', (tester) async {
    final h = await _open(tester, changes: const {1: TracksCompanion(title: Value('Perché no'))});
    final c = ProviderScope.containerOf(tester.element(find.byType(GenreScreen)));
    final found = await tester.runAsync(
      () async => searchTracks(await c.read(genreTracksProvider((genre: 'rock', style: null)).future), 'perche'),
    );
    expect([for (final t in found!) t.title], ['Perché no']);
    await h.dispose(tester);
  });

  testWidgets('genre: with Casuale+ off the mix is never read; on shows it; off removes it', (tester) async {
    var reads = 0;
    final answer = StreamController<GenreMixState>.broadcast();
    addTearDown(answer.close);
    final h = await _open(tester, tracks: 6, mix: () {
      reads++;
      return answer.stream;
    });
    expect(reads, 0);
    expect(find.text('Suggerito'), findsNothing);

    // The page's own pill: off, shuffle, Casuale+.
    await _tapPill(tester);
    expect(reads, 0);
    await _tapPill(tester);
    expect(reads, 1);
    final rows = tester.element(find.text('Song 0'));

    // Off before the answer: it must not show up.
    await _tapPill(tester);
    answer.add(GenreMixState(suggested: [(result: _song, seedTitle: 's')]));
    await _settle(tester);
    expect(find.text('Suggerito'), findsNothing);
    expect(find.text('Online a'), findsNothing);

    await _tapPill(tester);
    await _tapPill(tester);
    answer.add(GenreMixState(suggested: [(result: _song, seedTitle: 's')]));
    await _settle(tester);
    expect(find.text('Suggerito'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Online a')).dy, greaterThan(tester.getTopLeft(find.text('Song 5')).dy));

    await _tapPill(tester);
    expect(find.text('Suggerito'), findsNothing);
    // The saved rows were never rebuilt from a reload.
    expect(tester.element(find.text('Song 0')), same(rows));
    await h.dispose(tester);
  });
}
