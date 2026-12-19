import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/screens/home/highlights_top.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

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
    await pumpUntil(tester, () => find.text('14').evaluate().isNotEmpty);
    expect(find.text('1'), findsNWidgets(2)); // rank 1 and Song 0's one listen
    expect(find.text('14'), findsOneWidget);
    expect(find.text('ascolti'), findsNWidgets(2));
    expect(find.text('ascolto'), findsOneWidget);
    expect(tester.getSize(find.byType(InkWell).first).height, greaterThanOrEqualTo(56));
    expect(find.bySemanticsLabel(RegExp(r'^1, Song 3, .*, 14 ascolti$')), findsOneWidget);
    expect(tester.getSize(find.bySemanticsLabel(RegExp(r'^2, Song 1')).first).height, greaterThanOrEqualTo(48));
    final song1 = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!
        .firstWhere((t) => t.title == 'Song 1')
        .id;
    await tester.tap(find.text('Song 1'));
    await pumpUntil(tester, () => h.handler.queueIds.isNotEmpty);
    expect(h.handler.queueIds[h.handler.currentIndex], song1);
    await h.dispose(tester);
    handle.dispose();
  });

  test('the listens word stands alone in every language', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l = lookupAppLocalizations(locale);
      for (final n in [1, 14, 1234]) {
        final word = l.statsPlays(n).replaceFirst('$n', '').trim();
        expect(word, matches(RegExp(r'^\D+$')), reason: '$locale $n');
      }
    }
  });
}
