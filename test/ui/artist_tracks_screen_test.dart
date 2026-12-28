import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/ui/screens/library/artist_tracks_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/row_playback.dart';

const _artist = ArtistSummary(key: 'artist', name: 'Artist', trackCount: 8, albumCount: 2);
const _screen = ArtistTracksScreen(artist: _artist);

/// Most played: Song 1 (9), then Song 3 and Song 6 (5 each, the title decides).
const _byPlays = ['Song 1', 'Song 3', 'Song 6', 'Song 0', 'Song 2', 'Song 4', 'Song 5', 'Song 7'];
const _byTitle = ['Song 0', 'Song 1', 'Song 2', 'Song 3', 'Song 4', 'Song 5', 'Song 6', 'Song 7'];

Future<Harness> _open(WidgetTester tester, {Size size = const Size(400, 1400), double textScale = 1}) async {
  phoneView(tester, size);
  final h = await Harness.create(tester, tracks: 8);
  await tester.runAsync(() async {
    for (final (title, plays) in [('Song 6', 5), ('Song 1', 9), ('Song 3', 5)]) {
      await (h.db.update(h.db.tracks)..where((t) => t.title.equals(title))).write(TracksCompanion(playCount: Value(plays)));
    }
  });
  await h.pump(tester, _screen, textScale: textScale);
  await settle(tester);
  return h;
}

void main() {
  testWidgets('every track of the artist, most played first, title as tie-break', (tester) async {
    final h = await _open(tester);
    expect(shownSongs(), _byPlays);
    expect(find.text('Tutti i brani'), findsOneWidget);
    expect(find.textContaining('Artist, 8 brani, '), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('«Titolo» reorders the list and is remembered', (tester) async {
    final h = await _open(tester);
    await tester.tap(find.byKey(const ValueKey('sort-button')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey(SortKey.title)));
    await settle(tester);
    expect(shownSongs(), _byTitle);
    expect(h.store.readSettings().listSorts['artistTracks'], 'title:asc');
    await tester.pumpWidget(const SizedBox());
    await h.pump(tester, _screen);
    await settle(tester);
    expect(shownSongs(), _byTitle);
    await h.dispose(tester);
  });

  testWidgets('tapping a row plays the shown order from there', (tester) async {
    final h = await _open(tester);
    await tapAndExpect(tester, h, _byPlays, 2);
    await h.dispose(tester);
  });

  for (final (name, stream, text) in [
    ('empty', () => Stream.value(const <Track>[]), 'Nessun brano'),
    ('error', () => Stream<List<Track>>.error(StateError('x')), 'Riprova'),
  ]) {
    testWidgets('$name state', (tester) async {
      phoneView(tester);
      final h = await Harness.create(tester);
      await h.pump(tester, _screen, extraOverrides: [artistTracksProvider('artist').overrideWith((ref) => stream())]);
      await settle(tester);
      expect(find.text(text), findsOneWidget);
      await h.dispose(tester);
    });
  }

  testWidgets('no overflow at 360 dp with text at 200 %', (tester) async {
    final h = await _open(tester, size: const Size(360, 800), textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Artist, 8 brani, '), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a wide window shows the table', (tester) async {
    final h = await _open(tester, size: const Size(1400, 900));
    expect(tester.takeException(), isNull);
    expect(find.text('#'), findsOneWidget);
    await h.dispose(tester);
  });
}
