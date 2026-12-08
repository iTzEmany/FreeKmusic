import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/ui/screens/now_playing/queue_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('«Svuota» clears everything after the current track; «Annulla» restores it', (tester) async {
    // F-711 (D-865): flipped in phase 187.
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 95);
    final rows = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    final ids = [for (final t in rows) t.id];
    // Played from the whole library (no source list), plus two «Aggiungi in coda».
    await tester.runAsync(() => h.handler.playQueue([for (final i in ids.sublist(0, 93)) QueueId(i)], 0));
    h.handler.addToQueue(QueueId(ids[93]));
    h.handler.addToQueue(QueueId(ids[94]));
    expect(h.handler.queueIds.length, 95);
    await h.pump(tester, Scaffold(body: QueueSheet(scrollController: ScrollController())));
    await _settle(tester);

    final before = [...h.handler.queueIds];
    await tester.tap(find.text('Svuota'));
    await _settle(tester);

    final after = h.handler.queueIds;
    expect(after, [ids[0]], reason: 'everything after the playing track goes');
    expect(h.handler.currentTrack!.id, ids[0], reason: 'the playing track keeps playing');
    expect(find.text('Coda svuotata'), findsOneWidget);

    await tester.tap(find.text('Annulla'));
    await _settle(tester);
    expect(h.handler.queueIds, before, reason: 'undo: the exact queue is back');
    expect(h.handler.currentIndex, 0);
    await h.dispose(tester);
  });

  testWidgets('counts say «N brani» once and an adjacent repeat is marked', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    final rows = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    final ids = [for (final t in rows) t.id];
    // Playing a; upcoming: a again (a repeat of the playing one), b, b (repeat).
    await tester.runAsync(() => h.handler.playQueue([QueueId(ids[0]), QueueId(ids[0]), QueueId(ids[1]), QueueId(ids[1])], 0));
    await h.pump(tester, Scaffold(body: QueueSheet(scrollController: ScrollController())));
    await _settle(tester);

    expect(find.textContaining('3 brani'), findsOneWidget, reason: 'the upcoming count, once; the playing track is not in it');
    expect(find.text('Ripetuto: stesso brano della riga sopra'), findsNWidgets(2));
    await h.dispose(tester);
  });
}
