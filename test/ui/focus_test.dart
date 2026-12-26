import 'dart:ui' as ui;
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/data/repositories/library_entries.dart';
import 'package:codecore/data/repositories/library_queries.dart' show ArtistSummary;
import 'package:codecore/ui/screens/library/library_grid.dart';
import 'package:codecore/ui/screens/library/library_list.dart';
import 'package:codecore/ui/screens/radio/radio_station_row.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/podcast_discover_providers.dart';
import 'package:codecore/ui/screens/library/library_shortcuts.dart';
import 'package:codecore/ui/screens/podcast/podcast_discover_widgets.dart';
import 'package:codecore/ui/widgets/card_shelf.dart';
import 'package:codecore/ui/widgets/focus_ring_button.dart';
import 'package:codecore/ui/widgets/segmented_blocks.dart';
import 'package:flutter/services.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('keyboard focus on an icon button draws an accent outline', (t) async {
    final colors = CcColors.notte;
    final key = GlobalKey();
    await t.pumpWidget(MaterialApp(
      theme: buildThemeFromColors(colors, false),
      home: Material(
        child: IconButton(
          key: key,
          onPressed: () {},
          icon: const Icon(Icons.play_arrow_rounded),
        ),
      ),
    ));
    BorderSide? side() {
      final m = t.widget<Material>(find.descendant(
          of: find.byKey(key), matching: find.byType(Material)).first);
      return (m.shape as OutlinedBorder?)?.side;
    }
    expect(side()?.width ?? 0, 0);
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    Focus.of(t.element(find.byIcon(Icons.play_arrow_rounded))).requestFocus();
    await t.pumpAndSettle();
    expect(side()?.width, 2);
    expect(side()?.color, colors.accent);
  });

  testWidgets('keyboard focus on the player-bar cover draws a ring over it', (t) async {
    final colors = CcColors.notte;
    await t.pumpWidget(MaterialApp(
      theme: buildThemeFromColors(colors, false),
      home: Material(
        child: FocusRingButton(
          onTap: () {},
          child: const SizedBox(width: 56, height: 56),
        ),
      ),
    ));
    Finder ring() => find.byWidgetPredicate((w) =>
        w is DecoratedBox &&
        w.position == DecorationPosition.foreground &&
        (w.decoration as BoxDecoration).border != null);
    expect(ring(), findsNothing);
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    Focus.of(t.element(find.byType(SizedBox).first)).requestFocus();
    await t.pumpAndSettle();
    expect(ring(), findsOneWidget);
  });

  // 157.6: the ring marks focus only, never selection (F-115).
  testWidgets('after 3 Tabs the focused block has the ring and is not the selected one', (t) async {
    final colors = CcColors.notte;
    var selected = 0;
    await t.pumpWidget(MaterialApp(
      theme: buildThemeFromColors(colors, false),
      home: Material(
        child: StatefulBuilder(
          builder: (_, set) => SegmentedBlocks<int>(
            items: [for (var i = 0; i < 4; i++) BlockItem(value: i, label: 'B$i')],
            selected: selected,
            onChanged: (v) => set(() => selected = v),
          ),
        ),
      ),
    ));
    Finder ring() => find.byWidgetPredicate((w) =>
        w is DecoratedBox &&
        w.position == DecorationPosition.foreground &&
        (w.decoration as BoxDecoration).border != null);
    // Selected (block 0) but not focused: no ring.
    expect(ring(), findsNothing);
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    for (var i = 0; i < 3; i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
    }
    // Focus is on block 2 (third Tab): it has the ring, the selection is still block 0.
    expect(ring(), findsOneWidget);
    expect(find.descendant(of: ring(), matching: find.text('B2')), findsOneWidget);
    expect(selected, 0);
    final nodes = t.getSemantics(find.text('B2'));
    expect(nodes.flagsCollection.isSelected, isNot(ui.Tristate.isTrue));
  });

  // Fase 262.5: with Tab the ring shows on the tiles and listed rows of Libreria, Podcast and Radio.
  final tiles = <String, Widget>{
    'library shortcut': LibraryShortcuts(items: [LibraryShortcut(label: 'Voce', onTap: () {})]),
    'shelf card': CardShelf(
      title: 'S',
      itemCount: 1,
      itemBuilder: (_, _) => ShelfCard(cover: const SizedBox.square(dimension: 128), title: 'Voce', onTap: () {}),
    ),
    'podcast row': PodcastListingRow(
      item: const PodcastListing(origin: PodcastOrigin.apple, title: 'Voce', appleId: '1'),
      subscribed: true,
      busy: false,
      onSubscribe: () {},
      onOpen: () {},
    ),
  };
  for (final e in tiles.entries) {
    testWidgets('Tab draws the accent ring on a ${e.key}', (t) async {
      FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
      addTearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);
      await t.pumpWidget(MaterialApp(
        theme: buildThemeFromColors(CcColors.notte, false),
        locale: const Locale('it'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: e.value),
      ));
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pumpAndSettle();
      final ring = find.byWidgetPredicate((w) =>
          w is DecoratedBox &&
          w.position == DecorationPosition.foreground &&
          (w.decoration as BoxDecoration).border?.top.color == CcColors.notte.accent);
      expect(find.descendant(of: ring, matching: find.text('Voce')), findsOneWidget);
    });
  }

  const artist = ArtistEntry(ArtistSummary(key: 'voce', name: 'Voce', trackCount: 1, albumCount: 1));
  final rows = <String, Widget>{
    'radio row': Column(children: [
      RadioStationRow(
        station: const RadioStation(id: 'r', name: 'Voce', streamUrl: 'http://radio.test/r'),
        onTap: () {},
        onMore: () {},
      ),
    ]),
    'library list row': LibraryList(
      header: null, topInset: 0, entries: const [artist], onOpen: (_) {}, onMenu: (_, _) {}, showLetters: false),
    'library grid tile': LibraryGrid(
      header: null, topInset: 0, entries: const [artist], onOpen: (_) {}, onMenu: (_, _) {}, density: 1, alphabetical: false),
  };
  for (final e in rows.entries) {
    testWidgets('Tab draws the accent ring on a ${e.key}', (t) async {
      FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
      addTearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);
      final h = await Harness.create(t);
      await h.pump(t, Scaffold(body: e.value));
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump(const Duration(seconds: 1));
      final ring = find.byWidgetPredicate((w) =>
          w is DecoratedBox &&
          w.position == DecorationPosition.foreground &&
          (w.decoration as BoxDecoration).border?.top.color == CcColors.notte.accent);
      expect(find.descendant(of: ring, matching: find.text('Voce')), findsOneWidget);
      await h.dispose(t);
    });
  }
}
