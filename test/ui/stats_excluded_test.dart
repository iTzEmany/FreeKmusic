import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/providers/track_ops.dart';
import 'package:codecore/ui/screens/stats/stats_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  // fixed wait: db write then stream emit, no observable signal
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
    await tester.tap(find.text('Esclusi dalle statistiche (2)'));
    await _settle(tester);
    expect(find.textContaining('Questi brani non contano'), findsOneWidget);
    expect(find.text('Riammetti'), findsNWidgets(2));
    expect(tester.getSize(find.widgetWithText(TextButton, 'Riammetti').first).height, greaterThanOrEqualTo(48));
    final label = find.bySemanticsLabel('Riammetti ${tracks[1].title} nelle statistiche');
    expect(label, findsOneWidget);
    expect(tester.getSemantics(label).getSemanticsData().hasAction(SemanticsAction.tap), isTrue);

    await tester.tap(find.text('Riammetti').first);
    await _settle(tester);
    expect(find.text('Riammetti'), findsOneWidget);
    await tester.tap(find.text('Riammetti'));
    await _settle(tester);
    expect(find.textContaining('Nessun brano escluso'), findsOneWidget);
    final rows = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    expect(rows.where((Track t) => t.excludeFromStats), isEmpty);
    await h.dispose(tester);
  });

  testWidgets('the entry stays reachable when the period has no listens', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    final t = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    await tester.runAsync(() => TrackWriteRepository(h.db).setExcludeFromStats([t[0].id], true));
    await h.pump(tester, StatsScreen(now: DateTime(2026, 10, 16, 9)));
    await _settle(tester);
    expect(find.text('Esclusi dalle statistiche (1)'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('undo restores each track\'s previous flag (mixed selection)', (tester) async {
    final h = await Harness.create(tester, tracks: 2);
    final t = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    final r = (await tester.runAsync(() async {
      final repo = TrackWriteRepository(h.db);
      await repo.setExcludeFromStats([t[0].id], true);
      final c = ProviderContainer(overrides: h.overrides);
      addTearDown(c.dispose);
      final res = await c.read(trackOpsProvider).setExcludeFromStats([t[0].id, t[1].id], true);
      expect(res.count, 1);
      await res.undo();
      return [for (final x in await h.db.select(h.db.tracks).get()) x.excludeFromStats];
    }))!;
    expect(r, [true, false]);
    await h.dispose(tester);
  });
}
