import 'package:codecore/data/repositories/memory_queries.dart';
import 'package:codecore/ui/screens/memory/folder_labels.dart';
import 'package:codecore/ui/screens/memory/memory_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

SizeGroup _g(String name, String path) =>
    SizeGroup(name: name, path: path, totals: const SizeTotals());

void main() {
  test('folders with the same name get the shortest distinguishing path', () {
    final labels = folderLabels([
      _g('Music', '/storage/emulated/0/Music'),
      _g(
        'Music',
        '/storage/emulated/0/Android/data/com.freekmusic.player/files/Music',
      ),
      _g('Podcasts', '/storage/emulated/0/Podcasts'),
    ]);
    expect(labels['/storage/emulated/0/Music'], 'Music');
    expect(
      labels['/storage/emulated/0/Android/data/com.freekmusic.player/files/Music'],
      'com.freekmusic.player/Music',
    );
    expect(labels['/storage/emulated/0/Podcasts'], 'Podcasts');
  });

  testWidgets('bars of rows with different size labels have the same width', (
    tester,
  ) async {
    final h = await Harness.create(tester, tracks: 1);
    await h.pump(
      tester,
      const Scaffold(
        body: Column(
          children: [
            WeightRow(title: 'a', bytes: 5, fraction: 1),
            WeightRow(title: 'b', bytes: 123456789012, fraction: 1),
          ],
        ),
      ),
    );
    final bars = tester.widgetList<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bars.length, 2);
    final widths = [
      for (final e in find.byType(LinearProgressIndicator).evaluate())
        tester.getSize(find.byWidget(e.widget)).width,
    ];
    expect(widths[0], widths[1]);
  });

  testWidgets('every size ends on the same edge, with the action under it', (
    tester,
  ) async {
    final h = await Harness.create(tester, tracks: 1);
    await h.pump(
      tester,
      Scaffold(
        body: Column(
          children: [
            const WeightRow(title: 'a', bytes: 5),
            WeightRow(
              title: 'b',
              bytes: 5,
              trailing: TextButton(onPressed: () {}, child: const Text('Svuota')),
            ),
          ],
        ),
      ),
    );
    final sizes = find.text('5 B');
    expect(sizes, findsNWidgets(2));
    expect(tester.getTopRight(sizes.at(0)).dx, tester.getTopRight(sizes.at(1)).dx);
    expect(
      tester.getTopLeft(find.byType(TextButton)).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(sizes.at(1)).dy),
    );
  });
}
