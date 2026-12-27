// «× N» is read exactly once in a history row at large text (270.18).
import 'package:codecore/ui/widgets/track_row.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

void main() {
  for (final (name, width, artist) in [
    ('phone, no artist tag', 360.0, null),
    ('phone, artist', 360.0, 'Artist'),
    ('wide, artist', 1400.0, 'Artist'),
  ]) {
    testWidgets('history row at 200% shows «× 3» exactly once: $name', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 1);
      final row = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!.single;
      final track = row.copyWith(artist: Value(artist));
      await h.pump(
        tester,
        Scaffold(body: Column(children: [TrackRow(track: track, onTap: () {}, subtitleSuffix: '10:00', keepSuffix: true, times: 3)])),
        textScale: 2,
      );
      await tester.pump(const Duration(seconds: 1));
      final found = find.textContaining('× 3', findRichText: true);
      expect(found.evaluate().length, 1);
      await h.dispose(tester);
    });
  }
}
