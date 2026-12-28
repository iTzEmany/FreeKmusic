import 'package:codecore/core/clock.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/history_queries.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/history_providers.dart';
import 'package:codecore/ui/screens/history/history_calendar.dart';
import 'package:codecore/ui/screens/history/history_list.dart' show HistoryDayHeader;
import 'package:codecore/ui/screens/history/history_screen.dart';
import 'package:codecore/ui/screens/history/history_week_strip.dart';
import 'package:codecore/ui/screens/library/all_tracks_screen.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/ui/screens/stats/stats_screen.dart';
import 'package:codecore/ui/widgets/alpha_scroller.dart' show alphaScrollerMinItems;
import 'package:codecore/ui/widgets/track_row.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderParagraph, RenderSliver;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

/// The pieces that read the database each run on real time.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

final _now = DateTime(2026, 12, 20, 23);

int _ms(int day, int hour, [int minute = 0, int month = 12]) =>
    DateTime(2026, month, day, hour, minute).millisecondsSinceEpoch;

/// Fails the first block, or every block after it.
class _Broken extends HistoryQueries {
  _Broken(super.db, {required this.failFirst});

  bool failFirst;
  bool failMore = true;

  @override
  Future<List<HistoryEntry>> page({HistoryCursor? before, List<int>? trackIds, int limit = kHistoryBlock}) async {
    // An [Exception], as the database's own: Riverpod reads those again before it gives up.
    if (failFirst || (before != null && failMore)) throw Exception('no database');
    return super.page(before: before, trackIds: trackIds, limit: limit);
  }
}

// Changed by 270.8: names and texts of the glossary.
void main() {
  late Harness h;
  late List<Track> tracks;

  /// Today: Song 0 three times in a row, then Song 1. Yesterday: Song 2. The 14th: Song 0.
  Future<void> open(
    WidgetTester tester, {
    bool withData = true,
    bool recordHistory = true,
    int extra = 0,
    Size size = const Size(400, 900),
    double textScale = 1,
    Widget home = const HistoryScreen(),
    HistoryQueries Function(AppDatabase db)? queries,
    Duration debounce = Duration.zero,
    DateTime? now,
  }) async {
    nowMsOverride = () => (now ?? _now).millisecondsSinceEpoch;
    addTearDown(() => nowMsOverride = null);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 3);
    tracks = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    if (withData) {
      final repo = PlayHistoryRepository(h.db);
      await tester.runAsync(() async {
        Future<void> add(int track, int at) => repo.start(tracks[track].id, at, msPlayed: 60000);
        await add(0, _ms(20, 21, 48));
        await add(0, _ms(20, 21, 44));
        await add(0, _ms(20, 21, 40));
        await add(1, _ms(20, 21, 20));
        await add(2, _ms(19, 23, 12));
        await add(0, _ms(14, 9));
        for (var i = 0; i < extra; i++) {
          // Alternating tracks, so that no two make one row.
          await add(i.isEven ? 1 : 2, _ms(10, 0) - i * 60000);
        }
      });
    }
    await h.store.writeSettings(AppSettings(recordHistory: recordHistory));
    await h.pump(tester, home, textScale: textScale, extraOverrides: [
      historyDebounceProvider.overrideWithValue(debounce),
      if (queries != null) historyQueriesProvider.overrideWithValue(queries(h.db)),
    ]);
    await _settle(tester);
  }

  Finder day(String label) => find.bySemanticsLabel(RegExp(label));

  Future<void> menuOf(WidgetTester tester, String song) async {
    await tester.longPress(find.text(song).first);
    await _settle(tester);
  }

  testWidgets('days with their totals, newest first; listens in a row make one row «× 3»', (tester) async {
    await open(tester);
    expect(find.text('Cronologia'), findsOneWidget);
    expect(find.text('Oggi'), findsOneWidget);
    expect(find.text('4 ascolti, 4 min'), findsOneWidget);
    expect(find.text('Ieri'), findsOneWidget);
    expect(find.text('1 ascolto, 1 min'), findsWidgets);
    expect(find.text('× 3'), findsOneWidget);
    expect(find.textContaining('21:48'), findsOneWidget);
    expect(find.textContaining('21:44'), findsNothing);
    expect(tester.getTopLeft(find.text('Oggi')).dy, lessThan(tester.getTopLeft(find.text('Ieri')).dy));
    expect(find.text('Vedi statistiche di dicembre'), findsOneWidget);
    expect(find.byKey(const ValueKey('scroller-handle')), findsNothing, reason: 'few entries');
    await h.dispose(tester);
  });

  testWidgets('over a page backdrop what scrolls is clipped under the week strip and the day title', (tester) async {
    await open(tester, extra: 30, home: Builder(
      builder: (context) => Theme(
        data: Theme.of(context).copyWith(scaffoldBackgroundColor: Colors.transparent),
        child: const HistoryScreen(),
      ),
    ));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await _settle(tester);
    final strip = tester.getRect(find.byType(HistoryWeekStrip)).bottom;
    final title = tester.getRect(find.byType(HistoryDayHeader).hitTestable().first).bottom;
    final clip = find.ancestor(of: find.byType(LiveTrackRow).hitTestable().first, matching: find.byType(SliverClipRect)).first;
    final rows = tester.renderObject<RenderSliver>(clip);
    // The rows' own clip starts at the lower edge of the title, itself under the strip.
    expect(title, greaterThan(strip));
    expect(rows.constraints.overlap, greaterThan(0));
    expect(rows, paints..something((method, args) =>
        method == #clipRect && ((args.first as Rect).top - rows.constraints.overlap).abs() < 0.5));
    await h.dispose(tester);
  });

  testWidgets('tapping a listen plays from there, one queue entry per row', (tester) async {
    await open(tester);
    await tester.tap(find.text('Song 1'));
    await _settle(tester);
    expect(h.handler.currentTrack?.title, 'Song 1');
    await tester.tap(find.text('Song 2'));
    await _settle(tester);
    expect(h.handler.currentTrack?.title, 'Song 2', reason: 'the second day counts the rows of the first');
    await h.dispose(tester);
  });

  testWidgets('a row «× 3»: remove one, undo, remove all; the day header goes with its last listen', (tester) async {
    await open(tester);
    await menuOf(tester, 'Song 0');
    expect(find.text('Rimuovi un ascolto'), findsOneWidget);
    expect(find.text('Rimuovi tutti e 3 gli ascolti'), findsOneWidget);
    expect(find.text('Escono anche dalle statistiche'), findsOneWidget);
    await tester.ensureVisible(find.text('Rimuovi un ascolto'));
    await tester.tap(find.text('Rimuovi un ascolto'));
    await _settle(tester);
    expect(find.text('Ascolto rimosso dalla cronologia'), findsOneWidget);
    expect(find.text('× 2'), findsOneWidget);
    expect(find.textContaining('21:44'), findsOneWidget, reason: 'the newest one went');
    expect(find.text('3 ascolti, 3 min'), findsOneWidget);
    await tester.tap(find.text('Annulla'));
    await _settle(tester);
    expect(find.text('× 3'), findsOneWidget);
    expect(find.text('4 ascolti, 4 min'), findsOneWidget);

    await menuOf(tester, 'Song 0');
    await tester.ensureVisible(find.text('Rimuovi tutti e 3 gli ascolti'));
    await tester.tap(find.text('Rimuovi tutti e 3 gli ascolti'));
    await _settle(tester);
    final left = (await tester.runAsync(() => h.db.select(h.db.plays).get()))!;
    expect({for (final p in left) p.playedAt}, {_ms(20, 21, 20), _ms(19, 23, 12), _ms(14, 9)});

    await menuOf(tester, 'Song 2');
    expect(find.text('Esce anche dalle statistiche'), findsOneWidget);
    await tester.ensureVisible(find.text('Rimuovi dalla cronologia'));
    await tester.tap(find.text('Rimuovi dalla cronologia'));
    await _settle(tester);
    expect(find.text('Ieri'), findsNothing);
    expect(find.text('Oggi'), findsOneWidget);
    expect(day('19 dicembre, nessun ascolto'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('«Annulla» works after the screen is gone', (tester) async {
    await open(tester,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const HistoryScreen())),
              child: const Text('apri'),
            ),
          ),
        ));
    await tester.tap(find.text('apri'));
    await _settle(tester);
    await menuOf(tester, 'Song 2');
    await tester.ensureVisible(find.text('Rimuovi dalla cronologia'));
    await tester.tap(find.text('Rimuovi dalla cronologia'));
    await _settle(tester);
    await tester.tap(find.byType(BackButton));
    await _settle(tester);
    expect(find.byType(HistoryScreen), findsNothing);
    await tester.tap(find.text('Annulla'));
    await _settle(tester);
    final plays = await tester.runAsync(() => h.db.select(h.db.plays).get());
    expect(plays, hasLength(6));
    await h.dispose(tester);
  });

  testWidgets('at 200% on 360 dp nothing overflows: calendar, strip, menu', (tester) async {
    await open(tester, size: const Size(360, 800), textScale: 2, extra: 30);
    expect(tester.takeException(), isNull);
    tester.widget<CustomScrollView>(find.byType(CustomScrollView)).controller!.jumpTo(1500);
    await _settle(tester);
    expect(find.byType(HistoryWeekStrip), findsOneWidget);
    // Below the strip and the pinned day title.
    await tester.longPressAt(const Offset(180, 660));
    await _settle(tester);
    await _settle(tester);
    expect(find.text('Rimuovi dalla cronologia'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('a day of the calendar restarts the list from it, and an empty one says so', (tester) async {
    await open(tester, size: const Size(400, 1400));
    await tester.tap(day('17 dicembre'));
    await _settle(tester);
    expect(find.text('Quel giorno non hai ascoltato niente.'), findsOneWidget);
    expect(find.text('Oggi'), findsNothing);
    expect(find.textContaining('09:00'), findsOneWidget);
    await h.dispose(tester);
  });

  for (final width in [360.0, 320.0]) {
    testWidgets('at 200% on ${width.round()} dp the time of a listen is never cut, «× 3» too (270.18)', (tester) async {
      await open(tester, size: Size(width, 1600), textScale: 2); // tall: the calendar fills a short page
      // The time leads the line, so the ellipsis eats the artist; «× 3» follows it.
      final lines = find.textContaining(RegExp(r'^\d\d:\d\d, '), findRichText: true);
      expect(lines, findsWidgets);
      expect(find.textContaining(RegExp(r'^\d\d:\d\d, × 3, '), findRichText: true), findsOneWidget);
      for (var i = 0; i < lines.evaluate().length; i++) {
        final p = tester.renderObject<RenderParagraph>(lines.at(i));
        final time = TextPainter(
          text: TextSpan(text: '00:00…', style: p.text.style),
          textScaler: p.textScaler,
          textDirection: TextDirection.ltr,
        )..layout();
        expect(p.size.width, greaterThanOrEqualTo(time.width));
        time.dispose();
      }
      expect(tester.takeException(), isNull);
      await h.dispose(tester);
    });
  }

  testWidgets('«Vai a un mese» and the arrows change the month; no month before the first listen', (tester) async {
    await open(tester);
    expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.chevron_left_rounded)).onPressed, isNull);
    await tester.tap(find.bySemanticsLabel('Dicembre 2026, Vai a un mese'));
    await _settle(tester);
    expect(find.bySemanticsLabel('dicembre 2026, 6 ascolti'), findsOneWidget);
    expect(tester.getSemantics(find.bySemanticsLabel('novembre 2026, nessun ascolto')).flagsCollection.isEnabled.toBoolOrNull(), isFalse);
    await tester.tap(find.bySemanticsLabel('dicembre 2026, 6 ascolti'));
    await _settle(tester);
    expect(find.text('Dicembre 2026'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('«Vedi statistiche» opens the statistics on the shown month', (tester) async {
    await open(tester);
    await tester.tap(find.text('Vedi statistiche di dicembre'));
    await _settle(tester);
    expect(tester.widget<StatsScreen>(find.byType(StatsScreen)).month, DateTime(2026, 12));
    await h.dispose(tester);
  });

  testWidgets('search hides the calendar, counts the matches of each day and can come up empty', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'song 0');
    await _settle(tester);
    expect(find.byType(HistoryCalendar), findsNothing);
    expect(find.text('3 trovati'), findsOneWidget);
    expect(find.text('1 trovato'), findsOneWidget);
    expect(find.text('Song 1'), findsNothing);

    await tester.enterText(find.byType(TextField), 'xyzq');
    await _settle(tester);
    expect(find.text('Nessun ascolto con «xyzq»'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancella ricerca'));
    await _settle(tester);
    expect(find.byType(HistoryCalendar), findsOneWidget);
    expect(find.text('Song 1'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('scrolling shrinks the calendar into the week; loading a block keeps the position', (tester) async {
    await open(tester, extra: 450);
    expect(find.byType(HistoryWeekStrip), findsNothing);
    final controller = tester.widget<CustomScrollView>(find.byType(CustomScrollView)).controller!;
    controller.jumpTo(2000);
    await _settle(tester);
    expect(find.byType(HistoryWeekStrip), findsOneWidget);
    expect(find.text('7 dic – 13 dic'), findsOneWidget, reason: 'the week of the day on top, the 10th');
    final before = controller.position.maxScrollExtent;
    controller.jumpTo(before - 300);
    await _settle(tester);
    expect(controller.offset, before - 300);
    expect(controller.position.maxScrollExtent, greaterThan(before), reason: 'the next block is in');
    await tester.tap(find.byTooltip('Apri il calendario'));
    await _settle(tester);
    expect(controller.offset, 0);
    expect(find.byType(HistoryCalendar), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a failed block keeps the list, with «Riprova» at the bottom', (tester) async {
    late _Broken broken;
    await open(tester, extra: 450, queries: (db) => broken = _Broken(db, failFirst: false));
    final controller = tester.widget<CustomScrollView>(find.byType(CustomScrollView)).controller!;
    controller.jumpTo(controller.position.maxScrollExtent);
    await _settle(tester);
    controller.jumpTo(controller.position.maxScrollExtent);
    await _settle(tester);
    expect(find.text('Non riesco a leggere altri ascolti.'), findsOneWidget);
    final extent = controller.position.maxScrollExtent;
    broken.failMore = false;
    await tester.tap(find.widgetWithText(OutlinedButton, 'Riprova'));
    await _settle(tester);
    expect(controller.position.maxScrollExtent, greaterThan(extent));
    await h.dispose(tester);
  });

  testWidgets('a failed first read offers «Riprova» and the Registro', (tester) async {
    late _Broken broken;
    await open(tester, queries: (db) => broken = _Broken(db, failFirst: true));
    await _settle(tester); // the three quick new tries
    expect(find.text('Non riesco a leggere la cronologia'), findsOneWidget);
    expect(find.text('Il database non risponde. Il problema è stato annotato nel File di diagnostica.'), findsOneWidget);
    expect(find.text('Apri il Registro'), findsNothing); // «Esporta diagnostica» is release only
    broken.failFirst = false;
    await tester.tap(find.widgetWithText(FilledButton, 'Riprova'));
    await _settle(tester);
    expect(find.text('Oggi'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('clearing after a jump shows the empty state, and the listens made after', (tester) async {
    await open(tester, size: const Size(400, 1400));
    await tester.tap(find.byKey(const ValueKey('day-14')));
    await _settle(tester);
    await tester.tap(find.byTooltip('Svuota cronologia'));
    await _settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Svuota cronologia'));
    await _settle(tester);
    expect(find.text('La cronologia è vuota'), findsOneWidget);
    await tester.runAsync(() => PlayHistoryRepository(h.db).start(tracks[1].id, _ms(20, 22, 59)));
    await _settle(tester);
    expect(find.text('Song 1'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('after a jump a search finds the later listens; erased at once, the list is back to today',
      (tester) async {
    await open(tester, size: const Size(400, 1400), debounce: const Duration(milliseconds: 250));
    await tester.tap(find.byKey(const ValueKey('day-14')));
    await _settle(tester);
    expect(find.text('Oggi'), findsNothing);
    await tester.enterText(find.byType(TextField), 'x');
    // The answer of the jump to today comes in while the letter is there: fake time stands, so the search waits.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50))); // negative wait: that answer must be dropped
    await tester.enterText(find.byType(TextField), '');
    await _settle(tester);
    expect(find.text('Oggi'), findsOneWidget);
    expect(day('scelto'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('day-14')));
    await _settle(tester);
    await tester.enterText(find.byType(TextField), 'song 1');
    await _settle(tester);
    expect(find.text('Oggi'), findsOneWidget);
    expect(find.text('1 trovato'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('at 200% a week whose title takes more lines than the first one fits', (tester) async {
    // «1 giu – 7 giu» on top at first, then «25 mag – 31 mag».
    await open(tester,
        size: const Size(360, 800),
        textScale: 2,
        withData: false,
        now: DateTime(2026, 6, 7, 23));
    await tester.runAsync(() async {
      for (var i = 0; i < 40; i++) {
        await PlayHistoryRepository(h.db)
            .start(tracks[i % 2].id, DateTime(2026, 5, 31, 22).millisecondsSinceEpoch - i * 60000, msPlayed: 60000);
      }
    });
    await _settle(tester);
    tester.widget<CustomScrollView>(find.byType(CustomScrollView)).controller!.jumpTo(1500);
    await _settle(tester);
    expect(find.text('25 mag – 31 mag'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final title = tester.getRect(find.text('25 mag – 31 mag'));
    final box = tester.getRect(find.ancestor(of: find.text('25 mag – 31 mag'), matching: find.byType(CalendarTitle)));
    expect(title.height, lessThanOrEqualTo(box.height));
    final painter = TextPainter(
        text: tester.renderObject<RenderParagraph>(find.text('25 mag – 31 mag')).text,
        textDirection: TextDirection.ltr,
        textScaler: const TextScaler.linear(2))
      ..layout(maxWidth: title.width);
    expect(box.height, greaterThanOrEqualTo(painter.height));
    painter.dispose();
    await h.dispose(tester);
  });

  testWidgets('on a short page a tapped day ends right under the strip', (tester) async {
    await open(tester, size: const Size(700, 280), extra: 60);
    final controller = tester.widget<CustomScrollView>(find.byType(CustomScrollView)).controller!;
    controller.jumpTo(1200);
    await _settle(tester);
    await tester.tap(find.descendant(of: find.byType(HistoryWeekStrip), matching: day('10 dicembre')));
    await _settle(tester);
    final strip = tester.getRect(find.byType(HistoryWeekStrip));
    final title = tester.getRect(find.byWidgetPredicate((w) => w is HistoryDayHeader && w.selected));
    expect(title.top, moreOrLessEquals(strip.bottom, epsilon: 1));
    await h.dispose(tester);
  });

  testWidgets('from alphaScrollerMinItems listens on the scroll strip shows', (tester) async {
    await open(tester, extra: alphaScrollerMinItems);
    expect(find.byKey(const ValueKey('scroller-handle')), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('on a computer the calendar stays on the left and the right click removes', (tester) async {
    await open(tester, size: const Size(1280, 800));
    final calendar = tester.getRect(find.byType(HistoryCalendar));
    expect(calendar.width, lessThanOrEqualTo(340));
    expect(tester.getTopLeft(find.text('Oggi')).dx, greaterThan(calendar.right));
    await tester.tap(find.text('Song 2'), buttons: kSecondaryMouseButton);
    await _settle(tester);
    expect(find.text('Rimuovi dalla cronologia'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('clearing asks first, empties the list and keeps the play counts', (tester) async {
    await open(tester);
    await tester.runAsync(() => h.db.customUpdate('UPDATE tracks SET play_count = 4'));
    await tester.tap(find.byTooltip('Svuota cronologia'));
    await _settle(tester);
    expect(find.text('Svuotare la cronologia di questo dispositivo?'), findsOneWidget);
    await tester.tap(find.text('Annulla'));
    await _settle(tester);
    expect(find.text('Song 1'), findsOneWidget, reason: 'cancelled');

    await tester.tap(find.byTooltip('Svuota cronologia'));
    await _settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Svuota cronologia'));
    await _settle(tester);
    expect(find.text('La cronologia è vuota'), findsOneWidget);
    expect(find.byIcon(Icons.history_rounded), findsOneWidget);
    expect(find.text('Cronologia svuotata'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Apri tutti i brani'));
    await _settle(tester);
    expect(find.byType(AllTracksScreen), findsOneWidget);
    final rows = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    expect(rows.map((t) => t.playCount), [4, 4, 4]);
    await h.dispose(tester);
  });

  testWidgets('an empty history says so, and says why when it is switched off', (tester) async {
    await open(tester, withData: false);
    expect(find.text('La cronologia è vuota'), findsOneWidget);
    await h.dispose(tester);

    await open(tester, withData: false, recordHistory: false);
    expect(find.textContaining('cronologia è spenta'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('history off: button opens the playback page', (tester) async {
    await open(tester, withData: false, recordHistory: false);
    await tester.tap(find.widgetWithText(FilledButton, 'Apri Riproduzione'));
    await tester.pumpAndSettle();
    // «Riproduzione: altre opzioni» (AV2), where the history switch is.
    expect(tester.widget<SettingsPageView>(find.byType(SettingsPageView)).advanced, SettingsAdvanced.av2);
    expect(find.text('Ricorda cosa ascolto'), findsOneWidget);
    await h.dispose(tester);
  });
}
