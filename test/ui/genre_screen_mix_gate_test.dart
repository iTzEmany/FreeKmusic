import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart';
import 'package:codecore/ui/screens/search/genre_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

// Phase 264: what the genre page lists of the saved tracks. The Casuale+ gate
// (F-1860) joins this file with its fix, in 264.5.
Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150))); // fixed wait: the database answers on real time
  await tester.pump(const Duration(milliseconds: 300));
}

Future<Harness> _open(WidgetTester tester, {required Map<int, TracksCompanion> changes}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester, tracks: 3);
  await tester.runAsync(() async {
    await h.db.update(h.db.tracks).write(const TracksCompanion(genre: Value('Rock')));
    for (final e in changes.entries) {
      await (h.db.update(h.db.tracks)..where((t) => t.id.equals(e.key))).write(e.value);
    }
  });
  await h.pump(
    tester,
    const GenreScreen(genre: 'Rock'),
    extraOverrides: [genreMixProvider.overrideWith((ref, genre) => const Stream.empty())],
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
      () async => searchTracks(await c.read(genreTracksProvider('Rock').future), 'perche'),
    );
    expect([for (final t in found!) t.title], ['Perché no']);
    await h.dispose(tester);
  });
}
