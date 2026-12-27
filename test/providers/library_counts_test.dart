import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/ui/screens/home/home_screen.dart';
import 'package:codecore/ui/screens/library/library_shortcuts_section.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

/// 6 library songs (3 min each): 1 hidden and 1 with its file gone, so 4 are listed.
Future<Harness> _open(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester, tracks: 6);
  await tester.runAsync(() async {
    await (h.db.update(h.db.tracks)..where((t) => t.id.equals(1))).write(const TracksCompanion(ignored: Value(true)));
    await (h.db.update(h.db.tracks)..where((t) => t.id.equals(2))).write(const TracksCompanion(missing: Value(true)));
  });
  await h.pump(tester, screen);
  return h;
}

void main() {
  testWidgets('one definition: Home, Libreria and the providers give the same number, with the hidden note', (tester) async {
    final h = await _open(tester, const HomeScreen());
    await pumpUntil(tester, () => find.textContaining('4 brani').evaluate().isNotEmpty, reason: 'Home count');
    expect(find.textContaining('(escluso 1 nascosto)'), findsOneWidget);
    final c = ProviderScope.containerOf(tester.element(find.byType(HomeScreen)));
    expect(c.read(libraryCountsProvider).value, (visible: 4, hidden: 1, durationMs: 4 * 185000));
    expect(c.read(trackCountProvider).value, 4);
    await h.dispose(tester);
  });

  testWidgets('Libreria «Tutti i brani» says the same count and the same note', (tester) async {
    final h = await _open(tester, const Scaffold(body: SingleChildScrollView(child: LibraryShortcutsSection())));
    await pumpUntil(tester, () => find.textContaining('4 brani').evaluate().isNotEmpty, reason: 'Libreria count');
    expect(find.text('4 brani (escluso 1 nascosto)'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('Libreria «Generi» counts the genres of the page, not the raw texts', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 3);
    await tester.runAsync(() async {
      for (final (i, genre) in ['Hip-Hop/Rap', 'Hip Hop', 'Trap'].indexed) {
        await (h.db.update(h.db.tracks)..where((t) => t.id.equals(i + 1))).write(TracksCompanion(genre: Value(genre)));
      }
      await GenrePickRepository(h.db).refresh();
    });
    await h.pump(tester, const Scaffold(body: SingleChildScrollView(child: LibraryShortcutsSection())));
    await pumpUntil(tester, () => find.text('1 genere').evaluate().isNotEmpty, reason: 'computed genres');
    await h.dispose(tester);
  });

  testWidgets('no hidden track: no note', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 3);
    await h.pump(tester, const Scaffold(body: SingleChildScrollView(child: LibraryShortcutsSection())));
    await pumpUntil(tester, () => find.text('3 brani').evaluate().isNotEmpty, reason: 'Libreria count');
    expect(find.textContaining('nascost'), findsNothing);
    await h.dispose(tester);
  });
}
