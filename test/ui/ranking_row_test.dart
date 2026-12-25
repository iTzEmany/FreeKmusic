// The shared ranking components (F-1611, F-1612, F-1614): one node per entry, 48 dp, 200 % text, contrast.
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/core/theme/palette.dart';
import 'package:codecore/data/repositories/stats_queries.dart';
import 'package:codecore/ui/widgets/ranking/album_grid.dart';
import 'package:codecore/ui/widgets/ranking/artist_hero.dart';
import 'package:codecore/ui/widgets/ranking/ranking_row.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

const _artist = RankedItem(key: 'ada', name: 'Ada Lovelace', plays: 52, playedMs: 3840000, distinctTracks: 11);
const _track = RankedItem(key: '1', name: 'A long track title that does not fit on one line', artist: 'Ada Lovelace', plays: 18, playedMs: 3780000);
final _albums = [
  for (var i = 0; i < 6; i++)
    RankedItem(key: 'a$i', name: 'Album $i with a long title', artist: 'Ada Lovelace', plays: 44 - i, playedMs: 9300000, distinctTracks: 3),
];

Widget _page({VoidCallback? onTap}) => Scaffold(
  body: ListView(
    padding: const EdgeInsets.all(16),
    children: [
      ArtistHero(item: _artist, year: false, onTap: onTap),
      ArtistHero(item: _artist, year: true, small: true, onTap: onTap),
      RankingRow(rank: 2, item: _artist, isArtist: true, max: 61, onTap: onTap),
      RankingRow(rank: 1, item: _track, lead: true, max: 18, onTap: onTap),
      RankingRow(rank: 3, item: _track, size: RankingSize.s, max: 18, onTap: onTap),
      AlbumGrid(items: _albums, onTap: onTap == null ? null : (_) => onTap),
    ],
  ),
);

void _phone(WidgetTester t, [Size size = const Size(360, 2400)]) {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('each entry is one node with everything it shows', (t) async {
    _phone(t);
    final sem = t.ensureSemantics();
    var taps = 0;
    final h = await Harness.create(t);
    await h.pump(t, _page(onTap: () => taps++));
    for (final label in [
      '2, Ada Lovelace, 11 brani diversi, 52 ascolti, 1 h 4 min',
      '1, ${_track.name}, Ada Lovelace, 18 ascolti, 1 h 3 min',
      '3, ${_track.name}, Ada Lovelace, 18 ascolti',
      '1, Ada Lovelace, Artista del mese, 52 ascolti, 1 h 4 min',
      'Ada Lovelace, Artista dell’anno, 52 ascolti',
      '4, Album 3 with a long title, Ada Lovelace, 41 ascolti, 2 h 35 min',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      t.semantics.tap(find.semantics.byLabel(label));
    }
    expect(taps, 6);
    expect(find.bySemanticsLabel(RegExp('Album 4')), findsNothing, reason: '2×2 on a phone');
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    await h.dispose(t);
    sem.dispose();
  });

  testWidgets('without onTap nothing is tappable and there is no ink', (t) async {
    _phone(t);
    final sem = t.ensureSemantics();
    final h = await Harness.create(t);
    await h.pump(t, _page());
    expect(find.byType(InkWell), findsNothing);
    final node = t.getSemantics(find.bySemanticsLabel(RegExp(r'^2, Ada Lovelace')));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
    expect(node.getSemanticsData().flagsCollection.isButton, isFalse);
    await h.dispose(t);
    sem.dispose();
  });

  testWidgets('five albums in a row where there is room', (t) async {
    _phone(t, const Size(900, 800));
    final h = await Harness.create(t);
    await h.pump(t, Scaffold(body: AlbumGrid(items: _albums)));
    expect(find.text('Album 4 with a long title'), findsOneWidget);
    expect(find.text('Album 5 with a long title'), findsNothing);
    await h.dispose(t);
  });

  for (final width in [360.0, 1440.0]) {
    testWidgets('no overflow at 200 % text, $width wide', (t) async {
      _phone(t, Size(width, 3200));
      final h = await Harness.create(t);
      await h.pump(t, _page(onTap: () {}), textScale: 2);
      expect(t.takeException(), isNull);
      await h.dispose(t);
    });
  }

  for (final theme in AppThemeId.values) {
    testWidgets('text contrast on ${theme.name}', (t) async {
      _phone(t);
      final sem = t.ensureSemantics();
      final h = await Harness.create(t);
      final CcColors colors = buildPalette(theme, CcAccent.viola);
      await h.pump(t, _page(), colors: colors);
      await expectLater(t, meetsGuideline(textContrastGuideline));
      await h.dispose(t);
      sem.dispose();
    });
  }
}
