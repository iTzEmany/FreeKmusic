// Rows as in the mockup (270): the favourite heart leads the subtitle, the mark replaces the cloud, a radio row
// has the heart on its cover and ⋮ at the end; a row costs no widgets for its badge and is built once.
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/ui/screens/radio/radio_station_row.dart';
import 'package:codecore/ui/widgets/library_mark.dart';
import 'package:codecore/ui/widgets/track_row.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/mark_finder.dart';

void main() {
  Future<Harness> create(WidgetTester t, {int tracks = 1}) {
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    return Harness.create(t, tracks: tracks);
  }

  Future<Track> first(WidgetTester t, Harness h) async => (await t.runAsync(() => h.db.select(h.db.tracks).get()))!.first;

  testWidgets('a favourite song has a small heart before the artist, none at the end; both facts are spoken', (t) async {
    final sem = t.ensureSemantics();
    final h = await create(t);
    final track = (await first(t, h)).copyWith(isFavorite: true, kind: 2, saved: true, artist: const Value('Marta Riva'));
    await h.pump(t, Scaffold(body: ListView(children: [LiveTrackRow(track: track, onTap: () {})])));
    await t.pump();
    final heart = find.byIcon(Icons.favorite_rounded);
    expect(heart, findsOneWidget);
    final artist = find.text('Marta Riva');
    expect(t.getCenter(heart).dx, lessThan(t.getTopLeft(artist).dx));
    expect((t.getCenter(heart).dy - t.getCenter(artist).dy).abs(), lessThan(2));
    expect(t.widget<Icon>(heart).size, 14);
    expect(find.byIcon(Icons.cloud_outlined), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Marta Riva, nei preferiti, In streaming')), findsOneWidget);
    sem.dispose();
    await h.dispose(t);
  });

  testWidgets('a radio row: the heart on the cover toggles with «Annulla», ⋮ at the end', (t) async {
    final h = await create(t, tracks: 0);
    var more = 0, played = 0;
    const station = RadioStation(id: 's1', name: 'Onda', streamUrl: 'http://radio.invalid/s1');
    await h.pump(
      t,
      Scaffold(
        body: ListView(children: [RadioStationRow(station: station, onTap: () => played++, onMore: () => more++)]),
      ),
    );
    await t.pump();
    final cover = find.byKey(const ValueKey('radio-heart-s1'));
    expect(t.getSize(cover).width, greaterThanOrEqualTo(48));
    expect(find.descendant(of: cover, matching: markIcon(Icons.favorite_border_rounded)), findsOneWidget);
    await t.tap(cover);
    for (var i = 0; i < 4; i++) {
      await t.runAsync(() => pumpEventQueue(times: 50));
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.descendant(of: cover, matching: markIcon(Icons.favorite_rounded)), findsOneWidget);
    expect(find.text('Annulla'), findsOneWidget);
    await t.tap(find.byTooltip('Altre azioni'));
    expect([more, played], [1, 0]);
    await h.dispose(t);
  });

  testWidgets('scrolling builds each row and its mark once; the badge of a row is paint, not widgets', (t) async {
    final h = await create(t, tracks: 40);
    final tracks = (await t.runAsync(() => h.db.select(h.db.tracks).get()))!;
    await h.pump(
      t,
      Scaffold(
        body: ListView.builder(
          itemExtent: 64,
          itemCount: tracks.length,
          itemBuilder: (_, i) => LiveTrackRow(track: tracks[i], onTap: () {}),
        ),
      ),
    );
    await t.pumpAndSettle();
    // Only the cover's own placeholder is left under a mark.
    expect(
      find.descendant(
        of: find.byType(LibraryMark),
        matching: find.byWidgetPredicate((w) => w is Icon && w.icon != Icons.music_note_rounded),
      ),
      findsNothing,
    );
    expect(find.descendant(of: find.byType(TrackRow), matching: find.byType(LayoutBuilder)), findsNothing);

    final builds = <Type, int>{};
    debugOnRebuildDirtyWidget = (e, builtOnce) {
      if (e.widget case LiveTrackRow() || TrackRow() || LibraryMark()) {
        builds[e.widget.runtimeType] = (builds[e.widget.runtimeType] ?? 0) + 1;
      }
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    final before = tracks.indexed.where((x) => find.text(x.$2.title, skipOffstage: false).evaluate().isNotEmpty).length;
    await t.drag(find.byType(ListView), const Offset(0, -640));
    await t.pumpAndSettle();
    debugOnRebuildDirtyWidget = null;
    // Ten rows scrolled in: one build each, nothing again for the rows already there.
    expect(before, greaterThan(0));
    expect(builds[LiveTrackRow], lessThanOrEqualTo(10));
    expect(builds[TrackRow], builds[LiveTrackRow]);
    expect(builds[LibraryMark], builds[LiveTrackRow]);
    await h.dispose(t);
  });
}
