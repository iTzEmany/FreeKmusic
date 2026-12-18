import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/ui/screens/stats/stats_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('excluded tracks are listed with N; «Riammetti» removes the row', (tester) async {
    tester.view.physicalSize = const Size(400, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 3);
    final tracks = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    await tester.runAsync(
      () => PlayHistoryRepository(h.db).start(tracks[0].id, DateTime(2026, 10, 2, 21).millisecondsSinceEpoch, msPlayed: 21 * 60000),
    );
    await h.pump(tester, StatsScreen(now: DateTime(2026, 10, 16, 9)));
    await _settle(tester);
    expect(find.textContaining('Esclusi dalle statistiche'), findsNothing, reason: 'N = 0 hides the section');

    final ids = [tracks[1].id, tracks[2].id];
    await tester.runAsync(() => TrackWriteRepository(h.db).setExcludeFromStats(ids, true));
    await _settle(tester);
    expect(find.text('Esclusi dalle statistiche (2)'), findsOneWidget);
    expect(find.text('Riammetti'), findsNWidgets(2));
    expect(tester.getSize(find.widgetWithText(TextButton, 'Riammetti').first).height, greaterThanOrEqualTo(48));

    await tester.tap(find.text('Riammetti').first);
    await _settle(tester);
    expect(find.text('Esclusi dalle statistiche (1)'), findsOneWidget);
    final rows = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    expect(rows.where((Track t) => t.excludeFromStats), hasLength(1));
    await h.dispose(tester);
  });
}
