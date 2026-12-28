// Album rows at 200% text on a narrow phone. Its own file: it loads the real font, which lasts for the isolate.
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/ui/screens/library/album_detail_screen.dart';
import 'package:codecore/ui/screens/online/online_song_row.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/row_playback.dart';

const _title = 'Side 2 Part One Long';

const _album = AlbumSummary(
  albumKey: 'k',
  title: 'The record',
  artist: 'Ann',
  variousArtists: false,
  trackCount: 2,
  durationMs: 1000,
  year: 2000,
  coverKey: null,
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await (FontLoader('Figtree')..addFont(rootBundle.load('assets/fonts/Figtree-Variable.ttf'))).load();
  });

  void expectWhole(WidgetTester tester) {
    final titles = find.text(_title);
    expect(titles, findsWidgets);
    for (final e in titles.evaluate()) {
      final p = e.findRenderObject()! as RenderParagraph;
      expect(p.didExceedMaxLines, isFalse);
    }
    expect(tester.takeException(), isNull);
  }

  for (final discs in [1, 2]) {
    testWidgets('local album, $discs disc: the title is whole, the duration under it', (tester) async {
      phoneView(tester, const Size(360, 2400));
      final h = await Harness.create(tester, tracks: 2);
      final tracks = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
      final list = [
        for (final (i, t) in tracks.indexed)
          t.copyWith(
            title: _title,
            artist: Value(i == 0 ? 'Guest' : 'Ann'),
            durationMs: 229000,
            discNumber: Value(discs == 1 ? 1 : i + 1),
            albumKey: 'k',
          ),
      ];
      await h.pump(
        tester,
        const AlbumDetailScreen(album: _album),
        textScale: 2,
        extraOverrides: [albumTracksProvider('k').overrideWith((ref) => Stream<List<Track>>.value(list))],
      );
      await settle(tester);
      expectWhole(tester);
      expect(find.text('Guest, 3:49'), findsOneWidget);
      expect(find.text('3:49'), findsOneWidget);
      await h.dispose(tester);
    });
  }

  testWidgets('online album row: the title is whole', (tester) async {
    phoneView(tester, const Size(360, 800));
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      Scaffold(
        body: ListView(
          children: const [
            OnlineSongTile(
              result: YtResult(id: 'v', title: _title, channel: 'Ann', duration: Duration(seconds: 229), artists: ['Guest']),
              index: 0,
              selectionKey: 'k',
              number: 1,
              albumArtist: 'Ann',
            ),
          ],
        ),
      ),
      textScale: 2,
    );
    await settle(tester);
    expectWhole(tester);
    expect(find.text('Guest, 3:49'), findsOneWidget);
    await h.dispose(tester);
  });
}
