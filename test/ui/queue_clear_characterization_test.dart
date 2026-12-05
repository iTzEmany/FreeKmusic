import 'package:codecore/ui/screens/now_playing/queue_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('«Svuota» touches 2 of 95 tracks and leaves the rest', (tester) async {
    // CHAR-DEFECT F-711: flips on purpose in phase 187
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 95);
    final rows = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    final ids = [for (final t in rows) t.id];
    // Played from the whole library (no source list), plus two «Aggiungi in coda».
    await tester.runAsync(() => h.handler.playQueue(ids.sublist(0, 93), 0));
    h.handler.addToQueue(ids[93]);
    h.handler.addToQueue(ids[94]);
    expect(h.handler.queueIds.length, 95);
    await h.pump(tester, Scaffold(body: QueueSheet(scrollController: ScrollController())));
    await _settle(tester);

    await tester.tap(find.text('Svuota'));
    await _settle(tester);

    final after = h.handler.queueIds;
    expect(after, ids.sublist(0, 93), reason: 'only the 2 queued entries went: 95 -> 93, the rest stays');
    await h.dispose(tester);
  });
}
