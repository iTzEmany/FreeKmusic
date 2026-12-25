import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/ui/screens/library/album_detail_screen.dart';
import 'package:codecore/ui/screens/library/artist_screen.dart';
import 'package:codecore/ui/screens/stats/stats_full_list_screen.dart';
import 'package:codecore/ui/screens/stats/stats_screen.dart';
import 'package:codecore/ui/widgets/ranking/album_grid.dart';
import 'package:codecore/ui/widgets/ranking/artist_hero.dart';
import 'package:codecore/ui/widgets/ranking/ranking_row.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

void main() {
  late Harness h;
  late List<Track> tracks;

  Future<void> settle(WidgetTester tester) async {
    // fixed wait: db write then stream emit, no observable signal
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Six tracks in two albums; track i gets 8 - i listens, so the ranking is 0..5.
  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 6);
    tracks = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    final repo = PlayHistoryRepository(h.db);
    await tester.runAsync(() async {
      for (var i = 0; i < 6; i++) {
        for (var k = 0; k < 8 - i; k++) {
          // The first listen of the month is track 2's.
          await repo.start(tracks[i].id, DateTime(2026, 10, i == 2 ? 1 : 3, 10, i * 10 + k).millisecondsSinceEpoch, msPlayed: 60000);
        }
      }
    });
    await h.pump(tester, StatsScreen(now: DateTime(2026, 10, 16, 9)));
    await settle(tester);
  }

  Finder row(String title) => find.widgetWithText(RankingRow, title);

  testWidgets('a track plays the ranking from there; one gone is skipped', (tester) async {
    await open(tester);
    await tester.runAsync(
      () => (h.db.update(h.db.tracks)..where((t) => t.id.equals(tracks[3].id)))
          .write(const TracksCompanion(missing: Value(true))),
    );
    await settle(tester);
    expect(tester.widget<RankingRow>(row('Song 3')).onTap, isNull, reason: 'no longer in the library');
    await tester.tap(row('Song 3'), warnIfMissed: false);
    await tester.pump();
    expect(h.handler.queueIds, isEmpty);
    await tester.tap(row('Song 1'));
    await pumpUntil(tester, () => h.handler.queueIds.isNotEmpty);
    expect(h.handler.queueIds, [for (final i in [0, 1, 2, 4, 5]) tracks[i].id]);
    expect(h.handler.queueIds[h.handler.currentIndex], tracks[1].id);
    await h.dispose(tester);
  });

  testWidgets('«Primo ascolto» plays that track', (tester) async {
    await open(tester);
    await tester.tap(find.text('Primo ascolto'));
    await pumpUntil(tester, () => h.handler.queueIds.isNotEmpty);
    expect(h.handler.queueIds, [tracks[2].id]);
    await h.dispose(tester);
  });

  testWidgets('the hero opens the artist page, a double tap once', (tester) async {
    await open(tester);
    await tester.tap(find.byType(ArtistHero));
    await tester.tap(find.byType(ArtistHero), warnIfMissed: false);
    await settle(tester);
    expect(find.byType(ArtistDetailScreen, skipOffstage: false), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('an album opens the album page', (tester) async {
    await open(tester);
    await tester.tap(find.descendant(of: find.byType(AlbumGrid), matching: find.text('Album 1')));
    await settle(tester);
    expect(tester.widget<AlbumDetailScreen>(find.byType(AlbumDetailScreen)).album.title, 'Album 1');
    await h.dispose(tester);
  });

  testWidgets('«Mostra tutti» lists the whole ranking', (tester) async {
    final sem = tester.ensureSemantics();
    await open(tester);
    expect(row('Song 5'), findsNothing, reason: 'five on the page');
    await tester.tap(find.bySemanticsLabel('Mostra tutti i brani'));
    await settle(tester);
    expect(find.byType(StatsFullListScreen), findsOneWidget);
    final rows = tester.widgetList<RankingRow>(
      find.descendant(of: find.byType(StatsFullListScreen), matching: find.byType(RankingRow)),
    );
    expect(rows.map((r) => r.item.name), [for (var i = 0; i < 6; i++) 'Song $i']);
    expect(rows.every((r) => r.max == 8 && r.onTap != null), isTrue);
    sem.dispose();
    await h.dispose(tester);
  });
}
