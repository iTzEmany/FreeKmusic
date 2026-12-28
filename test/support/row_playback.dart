import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';
import 'wait_until.dart';

void phoneView(WidgetTester tester, [Size size = const Size(400, 900)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(() => pumpEventQueue(times: 100));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

/// «Song N» titles on the page, in list (widget tree) order.
List<String> shownSongs() => [
      for (final e in find.textContaining(RegExp(r'^Song \d+$')).evaluate()) (e.widget as Text).data!,
    ];

/// Taps `shown[i]`: the queue must be [shown], playing from [i].
Future<void> tapAndExpect(WidgetTester tester, Harness h, List<String> shown, int i) async {
  await tester.runAsync(() async {
    await tester.tap(find.text(shown[i]));
    await waitUntil(() => h.handler.currentIndex == i && h.handler.queueIds.length == shown.length,
        reason: 'the row plays from there');
  });
  final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
  final byId = {for (final r in rows!) r.id: r.title};
  expect([for (final id in h.handler.queueIds) byId[id]], shown);
  expect(h.handler.currentIndex, i);
  await tester.pump(const Duration(milliseconds: 100));
}
