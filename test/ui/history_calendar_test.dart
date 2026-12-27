import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/screens/history/history_calendar.dart';
import 'package:codecore/ui/theme/app_theme.dart' show buildThemeFromColors;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final today = DateTime(2028, 12, 31);
  final picked = <DateTime>[];
  final months = <DateTime>[];

  Future<void> pump(WidgetTester tester, DateTime month,
      {Locale locale = const Locale('it'), DateTime? first, double scale = 1, Map<DateTime, int> plays = const {}}) async {
    picked.clear();
    months.clear();
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildThemeFromColors(CcColors.notte, false),
      locale: locale,
      supportedLocales: const [Locale('it'), Locale('en', 'US')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (c, w) =>
          MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)), child: w!),
      home: Scaffold(
        body: SingleChildScrollView(
          child: Builder(
            builder: (context) => HistoryCalendar(
              month: month,
              today: today,
              first: first ?? DateTime(2020),
              totals: {for (final e in plays.entries) e.key: (plays: e.value, ms: 0)},
              selected: null,
              titleHeight: CalendarSizes.title(context, 360, HistoryCalendar.titleOf(context, month)),
              onDay: picked.add,
              onMonth: months.add,
              onTitle: () {},
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  // The column (0-6) of a day's number.
  int column(WidgetTester tester, int day) => (tester.getCenter(find.byKey(ValueKey('day-$day'))).dx / (356 / 7)).floor();

  for (final (year, month, days) in [(2027, 2, 28), (2028, 2, 29), (2027, 4, 30), (2027, 3, 31)]) {
    testWidgets('$year-$month has $days days', (tester) async {
      await pump(tester, DateTime(year, month));
      expect(find.byType(DayCell), findsNWidgets(days));
    });
  }

  testWidgets('the week starts on Monday in Italian and on Sunday in en-US', (tester) async {
    // 1 February 2027 is a Monday, 1 November 2026 a Sunday: first and last day of the Italian week.
    await pump(tester, DateTime(2027, 2));
    expect(column(tester, 1), 0);
    await pump(tester, DateTime(2026, 11));
    expect(column(tester, 1), 6);
    await pump(tester, DateTime(2026, 11), locale: const Locale('en', 'US'));
    expect(column(tester, 1), 0);
    await pump(tester, DateTime(2027, 2), locale: const Locale('en', 'US'));
    expect(column(tester, 1), 1);
  });

  test('heat levels', () {
    expect([0, 1, 8, 9, 14, 15, 20, 21].map(heatLevel), [0, 1, 1, 2, 2, 3, 3, 4]);
  });

  testWidgets('a day is read with its date and listens, is at least 48 dp and can be picked', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, DateTime(2028, 12), plays: {DateTime(2028, 12, 5): 12});
    expect(find.bySemanticsLabel('martedì 5 dicembre, 12 ascolti'), findsOneWidget);
    final size = tester.getSize(find.byKey(const ValueKey('day-5')));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    await tester.tap(find.byKey(const ValueKey('day-5')));
    expect(picked, [DateTime(2028, 12, 5)]);
    semantics.dispose();
  });

  /// The number of the day the keyboard is on (null: on none).
  int? focusedDay() => FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<DayCell>()?.day.day;

  testWidgets('keyboard: arrows move, Enter picks, PageUp and PageDown change the month and keep the day', (tester) async {
    final first = DateTime(2028, 11, 3);
    await pump(tester, DateTime(2028, 12), first: first);
    Focus.of(tester.element(find.text('5'))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(picked, [DateTime(2028, 12, 13)]);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    expect(months, isEmpty, reason: 'no month after today');
    await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
    expect(months, [DateTime(2028, 11)]);

    await pump(tester, DateTime(2028, 11), first: first);
    expect(focusedDay(), 13);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
    expect(months, isEmpty, reason: 'no month before the first listen');
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    expect(months, [DateTime(2028, 12)]);
  });

  testWidgets('keyboard: a shorter month takes the focus to its last day', (tester) async {
    await pump(tester, DateTime(2028, 12));
    Focus.of(tester.element(find.text('31'))).requestFocus();
    await tester.pump();
    await pump(tester, DateTime(2028, 11));
    expect(focusedDay(), 30);
  });

  testWidgets('days after today are off', (tester) async {
    await pump(tester, DateTime(2029, 1));
    await tester.tap(find.byKey(const ValueKey('day-2')), warnIfMissed: false);
    expect(picked, isEmpty);
  });

  testWidgets('at 200% the cells grow and nothing overflows', (tester) async {
    await pump(tester, DateTime(2028, 12), scale: 2, plays: {DateTime(2028, 12, 31): 25});
    expect(tester.getSize(find.byKey(const ValueKey('day-31'))).height, greaterThan(48));
    expect(tester.takeException(), isNull);
  });
}
