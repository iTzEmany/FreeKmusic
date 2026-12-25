import 'package:codecore/data/repositories/stats_queries.dart';
import 'package:codecore/ui/screens/stats/stats_podium.dart';
import 'package:codecore/ui/widgets/ranking/album_grid.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

RankedItem _album(int i) => RankedItem(key: 'k$i', name: 'Album $i', artist: 'A', plays: 10 - i, playedMs: 600000);

void main() {
  // A wide page whose right column has no room for five in a row, and one that has.
  for (final (width, shown, button) in [(800.0, 4, true), (1200.0, 5, false)]) {
    testWidgets('five albums on a $width dp body: none is out of reach', (tester) async {
      tester.view.physicalSize = Size(width, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 1);
      final stats = PeriodStats(
        period: StatsPeriod.month(2026, 10),
        plays: 40,
        playedMs: 2400000,
        distinctTracks: 5,
        topTracks: const [],
        topArtists: const [],
        topAlbums: [for (var i = 0; i < 5; i++) _album(i)],
        msPerBucket: List.filled(31, 0),
        perHour: List.filled(24, 0),
      );
      await h.pump(tester, Scaffold(body: StatsPodium(stats: stats, now: DateTime(2026, 10, 16), wide: true, width: width)));
      expect(find.descendant(of: find.byType(AlbumGrid), matching: find.textContaining('Album ')), findsNWidgets(shown));
      expect(find.text('Mostra tutti'), button ? findsOneWidget : findsNothing);
      await h.dispose(tester);
    });
  }
}
