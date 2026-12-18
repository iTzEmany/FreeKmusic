import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/ui/widgets/bulk_actions.dart';
import 'package:codecore/ui/widgets/track_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('bulk «Salta inizio/fine…» trims what stays over 5 s and says how many; «Togli taglio» restores', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 3);
    final repo = TrackRepository(h.db);
    // 185 s, 185 s, and a third made 20 s long: 20 - 15 - 10 leaves nothing.
    await tester.runAsync(() => h.db.customStatement('UPDATE tracks SET duration_ms = 20000 WHERE title = ?', ['Song 2']));
    final picked = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    var groups = <TrackActionGroup>[];
    await h.pump(
      tester,
      Consumer(
        builder: (c, ref, _) => Scaffold(
          body: TextButton(
            onPressed: () => groups = bulkActions(c, ref, picked, const BulkContext(), done: () {}),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    expect([for (final g in groups) ...g.actions].where((a) => a.label == 'Togli taglio'), isEmpty);

    [for (final g in groups) ...g.actions].firstWhere((a) => a.label == 'Salta inizio/fine…').run();
    await tester.pumpAndSettle();
    FilledButton apply() => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Applica'));
    expect(apply().onPressed, isNull, reason: 'both fields 0');
    await tester.enterText(find.byType(TextField).at(0), '15');
    await tester.pump();
    expect(apply().onPressed, isNotNull);
    await tester.enterText(find.byType(TextField).at(1), '10');
    await tester.tap(find.text('Applica'));
    // fixed wait: db write chain, no observable signal
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('2 tagliati, 1 saltato'), findsOneWidget);

    final rows = (await tester.runAsync(() => repo.getByIds([for (final t in picked) t.id])))!;
    expect([for (final t in rows) (t.trimStartMs, t.trimEndMs)], [(15000, 175000), (15000, 175000), (null, null)]);

    final trimmed = rows;
    await tester.tap(find.text('open'));
    await tester.pump();
    groups = [];
    await h.pump(
      tester,
      Consumer(
        builder: (c, ref, _) => Scaffold(
          body: TextButton(
            onPressed: () => groups = bulkActions(c, ref, trimmed, const BulkContext(), done: () {}),
            child: const Text('open2'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open2'));
    await tester.pump();
    [for (final g in groups) ...g.actions].firstWhere((a) => a.label == 'Togli taglio').run();
    // fixed wait: db write chain, no observable signal
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(seconds: 1));
    final after = (await tester.runAsync(() => repo.getByIds([for (final t in picked) t.id])))!;
    expect([for (final t in after) (t.trimStartMs, t.trimEndMs)], [(null, null), (null, null), (null, null)]);
    await h.dispose(tester);
  });
}
