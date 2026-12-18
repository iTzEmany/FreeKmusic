import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/ui/widgets/bulk_actions.dart';
import 'package:codecore/ui/widgets/track_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('bulk «Escludi»: mixed pick excludes, counts what changed; every-excluded offers «Riammetti»', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 3);
    final repo = TrackRepository(h.db);
    var picked = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    await tester.runAsync(() => TrackWriteRepository(h.db).setExcludeFromStats([picked[0].id], true));
    picked = (await tester.runAsync(() => repo.getByIds([for (final t in picked) t.id])))!;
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
    Future<void> act(String label) async {
      [for (final g in groups) ...g.actions].firstWhere((a) => a.label == label).run();
      // fixed wait: db write chain, no observable signal
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(const Duration(seconds: 1));
    }

    Future<List<bool>> flags() async => [
      for (final t in (await tester.runAsync(() => repo.getByIds([for (final t in picked) t.id])))!) t.excludeFromStats,
    ];

    await act('Escludi dalle statistiche');
    expect(await flags(), [true, true, true]);
    expect(find.text('2 brani esclusi dalle statistiche'), findsOneWidget, reason: 'only the 2 that changed');

    picked = (await tester.runAsync(() => repo.getByIds([for (final t in picked) t.id])))!;
    await tester.tap(find.text('open'));
    await tester.pump();
    await act('Riammetti nelle statistiche');
    expect(await flags(), [false, false, false]);
    await h.dispose(tester);
  });
}
