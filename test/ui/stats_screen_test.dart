import 'dart:ui' show Tristate;

import 'package:codecore/core/clock.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/data/repositories/stats_queries.dart';
import 'package:codecore/providers/history_providers.dart';
import 'package:codecore/ui/screens/home/home_screen.dart';
import 'package:codecore/ui/screens/stats/stats_charts.dart';
import 'package:codecore/ui/screens/stats/stats_screen.dart';
import 'package:codecore/ui/widgets/ranking/artist_hero.dart';
import 'package:codecore/ui/widgets/ranking/ranking_row.dart';
import 'package:codecore/ui/widgets/segmented_blocks.dart';
import 'package:codecore/ui/widgets/skeleton.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/wait_until.dart';
import '../support/app_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

int _ms(int y, int m, int d, [int h = 21]) => DateTime(y, m, d, h, 10).millisecondsSinceEpoch;

void main() {
  late Harness h;
  late List<Track> tracks;
  final now = DateTime(2026, 10, 16, 9);

  Future<void> open(WidgetTester tester, {bool withData = true}) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 3);
    tracks = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    if (withData) {
      final repo = PlayHistoryRepository(h.db);
      await tester.runAsync(() async {
        // October: 3 listens of 21 minutes (63 min); September: one of 10.
        await repo.start(tracks[0].id, _ms(2026, 10, 2), msPlayed: 21 * 60000);
        await repo.start(tracks[0].id, _ms(2026, 10, 3), msPlayed: 21 * 60000);
        await repo.start(tracks[1].id, _ms(2026, 10, 9), msPlayed: 21 * 60000);
        await repo.start(tracks[2].id, _ms(2026, 9, 20), msPlayed: 10 * 60000);
      });
    }
    await h.pump(tester, StatsScreen(now: now));
    await _settle(tester);
  }

  testWidgets('a month: total time, listens, the bars and the rankings', (tester) async {
    await open(tester);
    expect(find.text('Statistiche'), findsOneWidget);
    expect(find.text('ottobre 2026'), findsOneWidget);
    expect(find.text('1 h 3 min'), findsOneWidget);
    expect(find.textContaining('3 ascolti'), findsWidgets);
    expect(find.textContaining('2 brani diversi'), findsOneWidget);
    expect(find.byType(StatsBars), findsOneWidget);
    expect(find.text('Brani ascoltati'), findsOneWidget);
    expect(find.byType(ArtistHero), findsNothing, reason: 'under ten listens');
    expect(find.text('Artisti più ascoltati'), findsNothing);
    expect(find.text('Album più ascoltati'), findsNothing);
    expect(find.textContaining('rispetto a'), findsNothing);
    expect(find.text('Song 0'), findsOneWidget);
    expect(find.text('Con meno di 10 ascolti si vedono solo il tempo e i brani. Artisti, album e ore compaiono da 10 ascolti in su.'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a given month is the one shown first', (tester) async {
    await open(tester);
    await h.pump(tester, StatsScreen(key: const ValueKey('september'), now: now, month: DateTime(now.year, now.month - 1)));
    final label = DateFormat.yMMMM('it').format(DateTime(now.year, now.month - 1));
    await pumpUntil(tester, () => find.textContaining(label).evaluate().isNotEmpty, reason: label);
    expect(find.textContaining(label), findsWidgets);
    await h.dispose(tester);
  });

  testWidgets('the arrows move between months and the next one stops at today', (tester) async {
    await open(tester);
    final next = tester.widget<IconButton>(
      find.ancestor(of: find.byTooltip('Periodo successivo'), matching: find.byType(IconButton)),
    );
    expect(next.onPressed, isNull, reason: 'October is the current month');
    await tester.tap(find.byTooltip('Periodo precedente'));
    await _settle(tester);
    expect(find.text('settembre 2026'), findsOneWidget);
    expect(find.text('10 min'), findsWidgets);
    expect(find.text('Song 2'), findsWidgets);
    await tester.tap(find.byTooltip('Periodo precedente'));
    await _settle(tester);
    expect(find.text('agosto 2026'), findsOneWidget);
    expect(find.text('Nessun ascolto in questo periodo.'), findsOneWidget);
    await tester.tap(find.byTooltip('Periodo successivo'));
    await _settle(tester);
    expect(find.text('settembre 2026'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the year view sums the months', (tester) async {
    await open(tester);
    await tester.tap(find.text('Anno'));
    await _settle(tester);
    expect(find.text('2026'), findsOneWidget);
    expect(find.text('1 h 13 min'), findsOneWidget);
    expect(find.textContaining('4 ascolti'), findsWidgets);
    await h.dispose(tester);
  });

  testWidgets('stats blocks switch period and the arrows keep working', (tester) async {
    await open(tester);
    expect(find.byType(SegmentedButton<bool>), findsNothing);
    expect(find.byType(SegmentedBlocks<bool>), findsOneWidget);
    await tester.tap(find.text('Anno'));
    await _settle(tester);
    await tester.tap(find.byTooltip('Periodo precedente'));
    await _settle(tester);
    expect(find.text('2025'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('no history at all: zero, an empty chart and the invitation', (tester) async {
    await open(tester, withData: false);
    expect(find.text('Nessun ascolto in questo periodo.'), findsOneWidget);
    expect(find.text('Ascolta un brano e torna qui.'), findsOneWidget);
    expect(find.text('0 min'), findsOneWidget);
    expect(find.byType(RankingRow), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the stats follow a new listen while the screen is open', (tester) async {
    await open(tester);
    await tester.runAsync(() => PlayHistoryRepository(h.db)
        .start(tracks[2].id, _ms(2026, 10, 12), msPlayed: 10 * 60000));
    await _settle(tester);
    expect(find.text('1 h 13 min'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('Anno then Mese comes back to the last month seen', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Periodo precedente'));
    await _settle(tester);
    await tester.tap(find.text('Anno'));
    await _settle(tester);
    await tester.tap(find.text('Mese'));
    await _settle(tester);
    expect(find.text('settembre 2026'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('with no month seen, a past year opens on the same month number', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 1);
    await h.pump(tester, StatsScreen(now: DateTime(2026, 11, 4)));
    await _settle(tester);
    await tester.tap(find.text('Anno'));
    await _settle(tester);
    await tester.tap(find.byTooltip('Periodo precedente'));
    await _settle(tester);
    await tester.tap(find.text('Mese'));
    await _settle(tester);
    expect(find.text('novembre 2025'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a remembered month in the future falls back to the current month', (tester) async {
    await open(tester);
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byTooltip('Periodo precedente'));
      await tester.pump();
    }
    await _settle(tester);
    expect(find.text('dicembre 2025'), findsOneWidget);
    await tester.tap(find.text('Anno'));
    await _settle(tester);
    await tester.tap(find.byTooltip('Periodo successivo'));
    await _settle(tester);
    expect(find.text('2026'), findsOneWidget);
    await tester.tap(find.text('Mese'));
    await _settle(tester);
    expect(find.text('ottobre 2026'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('selector and period scroll with the page; a new period starts at the top', (tester) async {
    await open(tester);
    tester.view.physicalSize = const Size(400, 500);
    await tester.pump();
    final top = tester.getTopLeft(find.byType(SegmentedBlocks<bool>)).dy;
    await tester.drag(find.byType(ListView), const Offset(0, -60));
    await tester.pump();
    expect(tester.getTopLeft(find.byType(SegmentedBlocks<bool>)).dy, lessThan(top));
    await tester.tap(find.byTooltip('Periodo precedente'));
    await _settle(tester);
    expect(tester.getTopLeft(find.byType(SegmentedBlocks<bool>)).dy, top);
    await h.dispose(tester);
  });

  for (final resume in [false, true]) {
    testWidgets('the current month follows the day (${resume ? 'on resume' : 'at midnight'})', (tester) async {
      var clock = DateTime(2026, 10, 31, 23, 59);
      nowMsOverride = () => clock.millisecondsSinceEpoch;
      addTearDown(() => nowMsOverride = null);
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      h = await Harness.create(tester, tracks: 1);
      await h.pump(tester, const StatsScreen());
      await _settle(tester);
      expect(find.text('ottobre 2026'), findsOneWidget);
      clock = DateTime(2026, 11, 1, 0, 0, 30);
      if (resume) {
        for (final s in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(s);
        }
      } else {
        await tester.pump(const Duration(minutes: 1));
      }
      await _settle(tester);
      expect(find.text('novembre 2026'), findsOneWidget);
      await h.dispose(tester);
    });
  }

  testWidgets('first load shows the bars skeleton', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 1);
    await h.pump(tester, StatsScreen(now: now), extraOverrides: [
      periodStatsProvider.overrideWith((ref, k) => const Stream<PeriodStats>.empty()),
    ]);
    expect(find.byType(Skeleton), findsWidgets);
    await h.dispose(tester);
  });

  testWidgets('touching a bar selects it for TalkBack, and a future day cannot be selected',
      (tester) async {
    final sem = tester.ensureSemantics();
    await open(tester);
    // The plot, right of the scale labels.
    final box = tester.getRect(find.descendant(of: find.byType(StatsBars), matching: find.byType(CustomPaint)).first);
    final slot = box.width / 31;
    bool picked(String day) => find.semantics
        .byLabel(RegExp('^$day\\sott'))
        .evaluate()
        .any((n) => n.getSemanticsData().flagsCollection.isSelected == Tristate.isTrue);
    // A future day (20 Oct) does nothing: no bar is selected.
    await tester.tapAt(Offset(box.left + slot * 19.5, box.center.dy));
    await tester.pump();
    expect(picked('20'), isFalse);
    expect(picked('2'), isFalse);
    // 1.6 slots in: floor gives day 2, round would give day 3.
    await tester.tapAt(Offset(box.left + slot * 1.6, box.center.dy));
    await tester.pump();
    expect(find.text('2 ott, 21 min'), findsOneWidget, reason: 'the line under the chart');
    expect(picked('2'), isTrue);
    expect(picked('3'), isFalse);
    expect(picked('1'), isFalse);
    // Drag over a future day (25 October): the selection stays on the last valid bar.
    await tester.dragFrom(
      Offset(box.left + slot * 1.5, box.center.dy),
      Offset(slot * 23, 0),
    );
    await tester.pump();
    expect(find.textContaining(' ott, '), findsOneWidget);
    expect(find.textContaining('25 ott'), findsNothing);
    sem.dispose();
    await h.dispose(tester);
  });

  testWidgets('changing period keeps the old stats dimmed, no spinner', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Periodo precedente'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('1 h 3 min'), findsOneWidget, reason: 'the previous month, dimmed');
    await _settle(tester);
    await h.dispose(tester);
  });

  testWidgets('a data period, an empty one, then a loading one: the dimmed body is the data one',
      (tester) async {
    await open(tester);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Periodo precedente'));
      await _settle(tester);
    }
    expect(find.text('agosto 2026'), findsOneWidget);
    expect(find.text('Nessun ascolto in questo periodo.'), findsOneWidget);
    await tester.tap(find.byTooltip('Periodo precedente'));
    await tester.pump();
    expect(find.text('10 min'), findsWidgets, reason: 'September, not an empty state');
    expect(find.text('Nessun ascolto in questo periodo.'), findsNothing);
    await _settle(tester);
    await h.dispose(tester);
  });

  /// [n] ten-minute listens in October over the three tracks (track 0 the most)
  /// and one of five hours on 2 September.
  Future<void> openFull(WidgetTester tester, {int n = 12, Size size = const Size(400, 3200), double textScale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // The comparison range follows the app clock.
    nowMsOverride = () => now.millisecondsSinceEpoch;
    addTearDown(() => nowMsOverride = null);
    h = await Harness.create(tester, tracks: 3);
    tracks = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    final repo = PlayHistoryRepository(h.db);
    await tester.runAsync(() async {
      for (var i = 0; i < n; i++) {
        await repo.start(tracks[i % 4 == 1 ? 1 : i % 4 == 3 ? 2 : 0].id, _ms(2026, 10, 1 + i % 9), msPlayed: 10 * 60000);
      }
      await repo.start(tracks[0].id, _ms(2026, 9, 2), msPlayed: 300 * 60000);
    });
    await h.pump(tester, StatsScreen(now: now), textScale: textScale);
    await _settle(tester);
  }

  testWidgets('ten listens: hero, facts, rankings and hours; less than before says «−»', (tester) async {
    final sem = tester.ensureSemantics();
    await openFull(tester);
    expect(find.byType(ArtistHero), findsOneWidget);
    expect(find.text('2 h 0 min'), findsWidgets);
    expect(find.textContaining('−3 h 0 min rispetto a 1–16 settembre (5 h 0 min)', findRichText: true), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('3 h 0 min in meno rispetto a 1–16 settembre')), findsOneWidget);
    expect(find.text('Giorno più lungo'), findsOneWidget);
    expect(find.text('21:00–22:00, 12 ascolti, più di ogni altra ora'), findsOneWidget);
    expect(find.text('Brani più ascoltati'), findsOneWidget);
    expect(find.text('Album più ascoltati'), findsOneWidget);
    expect(find.text('Artisti più ascoltati'), findsNothing, reason: 'only the hero: one artist');
    expect(find.text('Mostra tutti'), findsNothing, reason: 'nothing is left out');
    expect(
      tester.getSemantics(find.text('Brani più ascoltati')).getSemanticsData().flagsCollection.isHeader,
      isTrue,
    );
    await tester.ensureVisible(find.text('Vedi i dati come tabella'));
    await tester.tap(find.text('Vedi i dati come tabella'));
    await _settle(tester);
    expect(find.text('1 ott, 20 min'), findsOneWidget);
    expect(find.text('16 ott (oggi), 0 min'), findsNWidgets(2), reason: 'the table and the line under the chart');
    expect(find.textContaining('17 ott'), findsNothing);
    sem.dispose();
    await h.dispose(tester);
  });

  test('the scale: round steps, at most three lines above zero, the top over the peak', () {
    const min = 60000, h = 60 * min;
    for (final (peak, step, lines) in [
      (0, h, 3),
      (40000, min, 1),
      (12 * min, 5 * min, 3),
      (h, 20 * min, 3),
      (148 * min, h, 3),
      (5 * h, 2 * h, 3),
      (45 * h, 20 * h, 3),
      (700 * h, 300 * h, 3),
    ]) {
      expect(statsScale(peak), (step: step, lines: lines), reason: '$peak');
    }
  });

  testWidgets('the two buttons move along the bars, up to today', (tester) async {
    await openFull(tester);
    final next = find.byTooltip('Valore successivo');
    expect(tester.widget<IconButton>(find.ancestor(of: next, matching: find.byType(IconButton))).onPressed, isNull);
    await tester.tap(find.byTooltip('Valore precedente'));
    await tester.pump();
    expect(find.text('15 ott, 0 min'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a year says month and compares months', (tester) async {
    await openFull(tester);
    await tester.tap(find.text('Anno'));
    await _settle(tester);
    expect(find.text('Mese più lungo'), findsOneWidget);
    expect(find.text('Giorno più lungo'), findsNothing);
    expect(find.textContaining('rispetto a', findRichText: true), findsNothing, reason: 'nothing in 2025');
    await h.dispose(tester);
  });

  testWidgets('wide window: two columns, the hero as tall as its column allows', (tester) async {
    await openFull(tester, size: const Size(1200, 1400));
    final hero = tester.getRect(find.byType(ArtistHero));
    expect(hero.width, lessThanOrEqualTo(400));
    expect(hero.height, greaterThanOrEqualTo(hero.width - 1), reason: 'no flat band');
    expect(tester.getTopLeft(find.byType(StatsBars)).dx, greaterThan(hero.right));
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('text at 200 % on a narrow phone: no overflow, down to the last section', (tester) async {
    await openFull(tester, size: const Size(320, 640), textScale: 2);
    await tester.scrollUntilVisible(find.text('A che ora ascolti'), 300, scrollable: find.byType(Scrollable).first);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  group('Home «Il tuo mese»', () {
    Future<void> openHome(WidgetTester tester, int listens) async {
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      h = await Harness.create(tester, tracks: 3);
      tracks = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
      final repo = PlayHistoryRepository(h.db);
      final at = DateTime.now().subtract(const Duration(seconds: 5));
      await tester.runAsync(() async {
        for (var i = 0; i < listens; i++) {
          await repo.start(tracks[i % 3].id, at.millisecondsSinceEpoch - i, msPlayed: 3 * 60000);
        }
      });
      await h.pump(tester, const HomeScreen());
      await _settle(tester);
    }

    testWidgets('appears with ten listens in the month and opens the stats', (tester) async {
      await openHome(tester, 10);
      expect(find.textContaining('Il tuo mese', findRichText: true), findsOneWidget);
      expect(find.text('30 min'), findsOneWidget);
      await tester.tap(find.text('Tutti').last); // the month block is the lowest on Home
      await _settle(tester);
      expect(find.text('Statistiche'), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('stays hidden with fewer', (tester) async {
      await openHome(tester, 9);
      expect(find.textContaining('Il tuo mese', findRichText: true), findsNothing);
      await h.dispose(tester);
    });
  });
}
