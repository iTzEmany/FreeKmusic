// Fase 263.2: the buttons of the Library page, their order, counts and layout.
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/ui/screens/library/library_screen.dart';
import 'package:codecore/ui/screens/library/library_shortcuts.dart';
import 'package:codecore/ui/widgets/cover_image.dart';
import 'package:codecore/ui/widgets/page_frame.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

const _order = [
  'Playlist', 'Album', 'Artisti', //
  'Preferiti', 'Tutti i brani', 'Generi', 'Podcast', 'Radio', 'Cronologia', 'Scaricati senza playlist',
];

void main() {
  Future<Harness> open(WidgetTester t, {double width = 400, int tracks = 4, double textScale = 1, Locale? locale,
      Future<void> Function(AppDatabase db)? seed}) async {
    t.view.physicalSize = Size(width, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: tracks);
    // In the test's own zone, where the database was opened: under runAsync a write never completes.
    if (seed != null) await seed(h.db);
    await h.pump(t, const LibraryScreen(), textScale: textScale, locale: locale ?? const Locale('it'));
    return h;
  }

  /// The button holding [label]: its count is read inside it.
  Finder button(String label) => find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first;
  Finder inButton(String label, String s) => find.descendant(of: button(label), matching: find.text(s));

  Future<void> loaded(WidgetTester t, String label, String count) =>
      pumpUntil(t, () => inButton(label, count).evaluate().isNotEmpty, reason: '$label: $count');

  testWidgets('order and counts; no «Tutto», no «Cestino»; followed artists absent with none', (t) async {
    final h = await open(t, seed: (db) async {
      await db.into(db.playlists).insert(PlaylistsCompanion.insert(name: 'Rock', createdAt: 1));
      // An unknown artist: listed nowhere in the count.
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/u.mp3', title: 'U', albumKey: '|u', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 9,
          album: const Value('U')));
    });
    await loaded(t, 'Playlist', '1');
    await loaded(t, 'Album', '3');
    await loaded(t, 'Artisti', '1');
    await loaded(t, 'Tutti i brani', '5 brani');
    await loaded(t, 'Preferiti', '0 brani');
    expect(inButton('Cronologia', 'Ultimi ascolti'), findsOneWidget);
    await loaded(t, 'Podcast', '0 seguiti');
    await loaded(t, 'Radio', '0 salvate');
    final at = [for (final s in _order) t.getRect(button(s))];
    for (var i = 1; i < at.length; i++) {
      final (a, b) = (at[i - 1], at[i]);
      expect(b.top > a.top || (b.top == a.top && b.left > a.left), isTrue, reason: '${_order[i - 1]} then ${_order[i]}');
    }
    for (final s in ['Tutto', 'Cestino', 'Artisti seguiti', 'Statistiche']) {
      expect(find.text(s), findsNothing, reason: s);
    }
    await h.dispose(t);
  });

  testWidgets('empty library with a folder: every button stays at 0, the big ones show an icon', (t) async {
    final h = await open(t, tracks: 0,
        seed: (db) => db.into(db.folders).insert(FoldersCompanion.insert(path: '/m', addedAt: 1)));
    await loaded(t, 'Playlist', '0');
    await loaded(t, 'Album', '0');
    await loaded(t, 'Artisti', '0');
    for (final s in _order) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
    expect(find.byType(CoverImage), findsNothing);
    expect(find.byIcon(Icons.album_rounded), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('phone: three big buttons in a row, the others in two columns', (t) async {
    final h = await open(t, width: 360);
    await loaded(t, 'Album', '2');
    final (pl, al, ar) = (t.getRect(button('Playlist')), t.getRect(button('Album')), t.getRect(button('Artisti')));
    expect((al.top, ar.top), (pl.top, pl.top));
    final (fav, all) = (t.getRect(button('Preferiti')), t.getRect(button('Tutti i brani')));
    expect(all.top, fav.top);
    expect(all.left, greaterThan(fav.right));
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('360 dp at 200%: one column, nothing cut, targets 48 dp', (t) async {
    final h = await open(t, width: 360, textScale: 2);
    await loaded(t, 'Album', '2');
    final rects = [for (final s in _order) t.getRect(button(s))];
    for (var i = 1; i < rects.length; i++) {
      expect(rects[i].left, rects.first.left, reason: _order[i]);
      expect(rects[i].top, greaterThanOrEqualTo(rects[i - 1].bottom), reason: _order[i]);
      expect(rects[i].height, greaterThanOrEqualTo(48));
    }
    for (final s in _order) {
      expect(t.renderObject<RenderParagraph>(find.text(s)).didExceedMaxLines, isFalse, reason: s);
    }
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('wide: inside the 1136 frame, four compact buttons a row', (t) async {
    final h = await open(t, width: 1600);
    await loaded(t, 'Album', '2');
    final first = t.getRect(button('Preferiti'));
    expect(t.getRect(button('Podcast')).top, first.top);
    expect(t.getRect(button('Radio')).top, greaterThan(first.top));
    expect(t.getRect(button('Artisti')).right - t.getRect(button('Playlist')).left, lessThanOrEqualTo(PageFrame.maxWidth));
    await h.dispose(t);
  });

  testWidgets('German desktop: no overflow', (t) async {
    final h = await open(t, width: 1000, locale: const Locale('de'));
    await pumpUntil(t, () => find.text('Alben').evaluate().isNotEmpty, reason: 'page loaded');
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('each big button opens its screen', (t) async {
    final h = await open(t);
    await loaded(t, 'Album', '2');
    for (final (label, row) in [('Album', 'Album 0'), ('Artisti', 'Artist')]) {
      await t.tap(button(label));
      await pumpUntil(t, () => find.text(row).evaluate().isNotEmpty, step: const Duration(milliseconds: 100), reason: label);
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
    }
    await h.dispose(t);
  });

  testWidgets('shortcuts with icons (Memoria) keep four per row on a wide screen', (t) async {
    t.view.physicalSize = const Size(1200, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t);
    await h.pump(
      t,
      Scaffold(
        body: LibraryShortcuts(
          items: [for (var i = 0; i < 5; i++) LibraryShortcut(label: 'S$i', icon: Icons.star, onTap: () {})],
        ),
      ),
    );
    expect(t.getRect(find.text('S3')).top, t.getRect(find.text('S0')).top);
    expect(t.getRect(find.text('S4')).top, greaterThan(t.getRect(find.text('S0')).top));
    await h.dispose(t);
  });
}
