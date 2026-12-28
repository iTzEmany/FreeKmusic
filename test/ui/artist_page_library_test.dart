import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/online/catalog/ytm_catalog.dart';
import 'package:codecore/ui/screens/online/artist_page_screen.dart';
import 'package:codecore/ui/widgets/track_row.dart';
import 'package:codecore/ui/widgets/track_table.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/row_playback.dart';

// The library has songs of «Artist», so the page shows «Nella tua libreria».
const _ref = YtmArtistRef(id: 'UCpf', name: 'Artist');

void main() {
  Future<Harness> open(WidgetTester tester, {Size size = const Size(600, 2600)}) async {
    phoneView(tester, size);
    final h = await Harness.create(tester, tracks: 3);
    await h.pump(
      tester,
      const ArtistPageScreen(artist: _ref),
      extraOverrides: [
        artistPageProvider.overrideWith(
          (ref, id) async => CatalogResult(YtmArtistPage(ref: _ref, shelves: const []), DateTime(2026, 10, 22)),
        ),
      ],
    );
    await settle(tester);
    return h;
  }

  testWidgets('«Nella tua libreria»: a row plays the library songs from it', (tester) async {
    final h = await open(tester);
    expect(find.text('Nella tua libreria'), findsOneWidget);
    final shown = shownSongs();
    expect(shown, hasLength(3));
    for (final i in [1, 2]) {
      await tapAndExpect(tester, h, shown, i);
    }
    await h.dispose(tester);
  });

  testWidgets('wide: «Nella tua libreria» is the table of the local page, the album named once per row', (tester) async {
    final h = await open(tester, size: const Size(1280, 2600));
    expect(find.byType(TrackTable), findsOneWidget);
    expect(find.descendant(of: find.widgetWithText(LiveTrackRow, 'Song 0'), matching: find.text('Album 0')), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('«Nella tua libreria»: the ⋮ of a row opens the track menu', (tester) async {
    final h = await open(tester);
    await tester.tap(find.descendant(
      of: find.widgetWithText(LiveTrackRow, 'Song 1'),
      matching: find.byTooltip('Altre azioni'),
    ));
    await settle(tester);
    expect(find.text('Aggiungi in coda'), findsOneWidget);
    expect(find.text('Aggiungi a playlist…'), findsOneWidget);
    await h.dispose(tester);
  });
}
