import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/ui/screens/home/highlights_month.dart';
import 'package:codecore/ui/screens/stats/stats_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150))); // fixed wait: drift streams emit on real time
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  late Harness h;

  Future<void> open(WidgetTester tester, {required int plays, int lastMonthMin = 0}) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 3);
    final tracks = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    final repo = PlayHistoryRepository(h.db);
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, 1, 12);
    await tester.runAsync(() async {
      // Ten-minute listens at noon of day 1, so they are always inside the month.
      for (var i = 0; i < plays; i++) {
        await repo.start(tracks[i % 3].id, first.add(Duration(minutes: i)).millisecondsSinceEpoch, msPlayed: 10 * 60000);
      }
      if (lastMonthMin > 0) {
        await repo.start(tracks[0].id, DateTime(now.year, now.month - 1, 15, 12).millisecondsSinceEpoch, msPlayed: lastMonthMin * 60000);
      }
    });
    await h.pump(tester, const Column(children: [HighlightsMonth(), HighlightsArtists()]));
    await _settle(tester);
  }

  testWidgets('big number, bars, delta text and one spoken sentence', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester, plays: 12, lastMonthMin: 20);
    expect(find.text('2 h 0 min'), findsOneWidget);
    expect(find.text('1 h 40 min in più del mese scorso'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is DayBarsPainter), findsOneWidget);
    expect(
      find.bySemanticsLabel('Questo mese hai ascoltato 2 h 0 min, 1 h 40 min in più del mese scorso'),
      findsOneWidget,
    );
    expect(find.text('Artisti del mese'), findsOneWidget);
    await tester.tap(find.text('2 h 0 min'));
    await _settle(tester);
    expect(find.byType(StatsScreen), findsOneWidget);
    await h.dispose(tester);
    handle.dispose();
  });

  testWidgets('under ten listens the block is not there', (tester) async {
    await open(tester, plays: 9);
    expect(find.text('Il tuo mese'), findsNothing);
    expect(find.text('Artisti del mese'), findsNothing);
    await h.dispose(tester);
  });
}
