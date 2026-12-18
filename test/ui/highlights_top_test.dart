import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/ui/screens/home/highlights_top.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150))); // fixed wait: drift streams emit on real time
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('ranked rows: position, listens, label and tap plays that row', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final handle = tester.ensureSemantics();
    final h = await Harness.create(tester, tracks: 4);
    await tester.runAsync(() async {
      for (final e in {'Song 3': 14, 'Song 1': 5, 'Song 0': 1}.entries) {
        await (h.db.update(h.db.tracks)..where((t) => t.title.equals(e.key)))
            .write(TracksCompanion(playCount: Value(e.value)));
      }
    });
    await h.pump(tester, const HighlightsTop());
    await _settle(tester);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('14 ascolti'), findsOneWidget);
    expect(find.text('1 ascolto'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^1, Song 3, .*, 14 ascolti$')), findsOneWidget);
    expect(tester.getSize(find.bySemanticsLabel(RegExp(r'^2, Song 1')).first).height, greaterThanOrEqualTo(48));
    final song1 = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!
        .firstWhere((t) => t.title == 'Song 1')
        .id;
    await tester.tap(find.text('Song 1'));
    await _settle(tester);
    expect(h.handler.queueIds[h.handler.currentIndex], song1);
    await h.dispose(tester);
    handle.dispose();
  });
}
