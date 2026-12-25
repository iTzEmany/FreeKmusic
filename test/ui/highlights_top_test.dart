import 'package:codecore/core/clock.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/history_providers.dart';
import 'package:codecore/ui/screens/home/highlights_top.dart';
import 'package:codecore/ui/widgets/ranking/ranking_row.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

void main() {
  setUp(() => nowMsOverride = null);
  tearDown(() => nowMsOverride = null);

  /// This month's listens per title (on the 1st at noon); the clock is fixed on
  /// the 15th. Song 2 has a huge all-time count and nothing this month.
  Future<Harness> open(WidgetTester tester, Map<String, int> plays) async {
    nowMsOverride = () => DateTime(2026, 12, 15, 9).millisecondsSinceEpoch;
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    await tester.runAsync(() async {
      await (h.db.update(h.db.tracks)..where((t) => t.title.equals('Song 2')))
          .write(const TracksCompanion(playCount: Value(500)));
      final rows = await h.db.select(h.db.tracks).get();
      final repo = PlayHistoryRepository(h.db);
      var n = 0;
      for (final e in plays.entries) {
        final id = rows.firstWhere((t) => t.title == e.key).id;
        for (var k = 0; k < e.value; k++) {
          await repo.start(id, DateTime(2026, 12, 1, 12, n++).millisecondsSinceEpoch, msPlayed: 60000);
        }
      }
    });
    await h.pump(tester, const HighlightsTop());
    final c = ProviderScope.containerOf(tester.element(find.byType(HighlightsTop)));
    await pumpUntil(tester, () => c.read(monthPlaysProvider).hasValue);
    if (plays.values.fold(0, (a, b) => a + b) >= 10) {
      await pumpUntil(
        tester,
        () => c.read(periodStatsProvider((year: false, y: 2026, m: 12))).hasValue,
      );
    }
    await tester.pump();
    return h;
  }

  Future<int> idOf(WidgetTester tester, Harness h, String title) async =>
      (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!
          .firstWhere((t) => t.title == title)
          .id;

  testWidgets('ranks this month, not all time; header, listens, label and tap', (tester) async {
    final handle = tester.ensureSemantics();
    final h = await open(tester, {'Song 3': 6, 'Song 1': 4, 'Song 0': 1});
    expect(find.text('I più ascoltati  Dicembre', findRichText: true), findsOneWidget);
    expect(find.text('Song 2'), findsNothing); // 500 all-time, none this month
    expect(find.text('6'), findsOneWidget);
    expect(find.text('ascolti'), findsNWidgets(2));
    expect(find.text('ascolto'), findsOneWidget);
    expect(tester.getSize(find.byType(RankingRow).first).height, greaterThanOrEqualTo(56));
    expect(find.bySemanticsLabel(RegExp(r'^1, Song 3, .*, 6 ascolti$')), findsOneWidget);
    expect(tester.getSize(find.bySemanticsLabel(RegExp(r'^2, Song 1')).first).height, greaterThanOrEqualTo(48));
    final ids = [for (final t in ['Song 3', 'Song 1', 'Song 0']) await idOf(tester, h, t)];
    await tester.tap(find.text('Song 1'));
    await pumpUntil(tester, () => h.handler.queueIds.isNotEmpty);
    expect(h.handler.queueIds, ids); // ranking order
    expect(h.handler.queueIds[h.handler.currentIndex], ids[1]);
    await h.dispose(tester);
    handle.dispose();
  });

  testWidgets('hidden under ten listens this month', (tester) async {
    final h = await open(tester, {'Song 3': 6, 'Song 1': 3});
    expect(find.text('Song 3'), findsNothing);
    expect(find.text('I più ascoltati', findRichText: true), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('a listed track that is gone does not start another one', (tester) async {
    final h = await open(tester, {'Song 3': 6, 'Song 1': 4, 'Song 0': 1});
    final gone = await idOf(tester, h, 'Song 1');
    final other = await idOf(tester, h, 'Song 3');
    await tester.runAsync(
      () => (h.db.update(h.db.tracks)..where((t) => t.id.equals(gone)))
          .write(const TracksCompanion(missing: Value(true))),
    );
    await tester.tap(find.text('Song 1'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200))); // negative wait
    await tester.pump();
    expect(h.handler.queueIds, isEmpty);
    // The others still play, without the missing one.
    await tester.tap(find.text('Song 3'));
    await pumpUntil(tester, () => h.handler.queueIds.isNotEmpty);
    expect(h.handler.queueIds.contains(gone), isFalse);
    expect(h.handler.queueIds[h.handler.currentIndex], other);
    await h.dispose(tester);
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
