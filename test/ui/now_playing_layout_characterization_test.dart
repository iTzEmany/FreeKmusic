// Characterization test (phase 243.4): pins the layout of the full player today.
// - the «Testo» card peeks under the first screen by (c.maxHeight - max(c.maxHeight - peek, 560)),
//   with peek = 0 below 560 dp and 14 % of the height (88..132) above (F-1573/F-1574);
// - the phone cover is capped at min(460, height * 0.36) but on 800 and 640 dp the room left binds first (280, 152);
// - the panels Testo, Curiosità, Prossimi (and Crediti e dettagli once it has something) are not semantics headers;
// - «Cerca testo» takes two taps (card button, then the button of the lyrics page) (F-1582);
// - the rows of «Prossimi» have no tap of their own: a tap only opens the queue (F-1583);
// - «Mostra tutto» is measured at text scale 1 (F-1579).
// Golden `desktop_*_now_playing*` are not touched.
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/ui/screens/lyrics/lyrics_screen.dart';
import 'package:codecore/ui/screens/now_playing/credits_card.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_cards.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/screens/now_playing/queue_sheet.dart';
import 'package:codecore/ui/widgets/ring_progress.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<Harness> _open(
  WidgetTester tester,
  Size size, {
  double textScale = 1,
  String? curiosities,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester, tracks: 3);
  if (curiosities != null) {
    await tester.runAsync(
      () => h.db.update(h.db.tracks).write(TracksCompanion(curiosities: Value('$curiosities\nhttps://it.wikipedia.org/wiki/X'))),
    );
  }
  final rows = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
  await tester.runAsync(() => h.handler.playQueue([for (final t in rows) QueueId(t.id)], 0));
  await h.pump(tester, const NowPlayingScreen(), textScale: textScale);
  await pumpUntil(tester, () => find.byType(LyricsCard, skipOffstage: false).evaluate().isNotEmpty, reason: 'cards built');
  await _settle(tester);
  return h;
}

void main() {
  /// How much of the «Testo» card shows under the player on the first screen.
  double peek(WidgetTester tester, double viewHeight) =>
      (viewHeight - tester.getTopLeft(find.byType(LyricsCard, skipOffstage: false)).dy).clamp(0.0, double.infinity);

  // Flipped by F-1573/F-1574 (fase 248): constant peek, none below 560.
  for (final (size, expected) in [(const Size(411, 800), 112.0), (const Size(360, 640), 80.0), (const Size(360, 500), 0.0)]) {
    testWidgets('peek of the lyrics card at ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      final h = await _open(tester, size);
      expect(peek(tester, size.height), closeTo(expected, 1));
      await h.dispose(tester);
    });
  }

  testWidgets('the phone cover: 280 on 800 dp, 152 on 640, capped at 460 on a tall screen', (tester) async {
    final sizes = <double, double>{};
    for (final s in [const Size(411, 800), const Size(360, 640), const Size(700, 1400)]) {
      final h = await _open(tester, s);
      sizes[s.height] = tester.getSize(find.descendant(of: find.byType(NowPlayingScreen), matching: find.byType(RingProgress)).first).width;
      await h.dispose(tester);
    }
    // Short screens are bound by the room the page leaves, a tall one by the cap.
    expect(sizes, {800.0: 280.0, 640.0: 152.0, 1400.0: 460.0});
  });

  // Flipped by F-1573 (fase 248): the panels get a header node.
  testWidgets('the panels are there, none of them a semantics header', (tester) async {
    final sem = tester.ensureSemantics();
    final h = await _open(tester, const Size(411, 800));
    expect(find.byType(LyricsCard, skipOffstage: false), findsOneWidget);
    expect(find.byType(InfoCard, skipOffstage: false), findsOneWidget);
    expect(find.byType(CreditsCard, skipOffstage: false), findsOneWidget);
    expect(find.byType(UpNextCard, skipOffstage: false), findsOneWidget);
    // The credits panel draws nothing while there is nothing to show or to refresh.
    expect(find.text('Crediti e dettagli', skipOffstage: false), findsNothing);
    for (final title in ['Testo', 'Curiosità', 'Prossimi']) {
      final f = find.text(title, skipOffstage: false);
      expect(f, findsOneWidget, reason: title);
      await tester.ensureVisible(f);
      await tester.pump();
      expect(tester.getSemantics(f).flagsCollection.isHeader, isFalse, reason: title);
    }
    await h.dispose(tester);
    sem.dispose();
  });

  // Flipped by F-1582 (fase 248): «Cerca testo» in one tap.
  testWidgets('«Cerca testo» takes two taps: the card, then the lyrics page', (tester) async {
    final h = await _open(tester, const Size(411, 800));
    final first = find.widgetWithText(OutlinedButton, 'Cerca testo', skipOffstage: false);
    await tester.ensureVisible(first);
    await tester.tap(first);
    await _settle(tester);
    expect(find.byType(LyricsScreen), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Cerca testo'), findsOneWidget); // the second tap starts the search
    await h.dispose(tester);
  });

  // Flipped by F-1583 (fase 248): a tap on a row jumps to it.
  testWidgets('a row of «Prossimi» does not jump: it opens the queue', (tester) async {
    final h = await _open(tester, const Size(411, 800));
    final handler = h.handler;
    expect(handler.currentIndex, 0);
    final row = find.descendant(of: find.byType(UpNextCard, skipOffstage: false), matching: find.text('Song 1'));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -700)); // scroll the page up to the panels
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(row);
    await _settle(tester);
    expect(handler.currentIndex, 0);
    expect(find.byType(QueueSheet), findsOneWidget);
    await h.dispose(tester);
  });

  // Flipped by F-1579 (fase 248): «Mostra tutto» follows the text scale.
  testWidgets('«Mostra tutto» is decided at text scale 1: at 2.0 a cut text has no button', (tester) async {
    final text = List.generate(3, (i) => 'Frase numero $i del brano.').join(' ');
    final h1 = await _open(tester, const Size(411, 800), curiosities: text);
    final p1 = tester.renderObject<RenderParagraph>(find.textContaining('Frase numero 0', skipOffstage: false));
    expect(p1.didExceedMaxLines, isFalse);
    expect(find.text('Mostra tutto', skipOffstage: false), findsNothing);
    await h1.dispose(tester);
    final h2 = await _open(tester, const Size(411, 800), textScale: 2, curiosities: text);
    final p2 = tester.renderObject<RenderParagraph>(find.textContaining('Frase numero 0', skipOffstage: false));
    expect(p2.didExceedMaxLines, isTrue); // cut at 5 lines...
    expect(find.text('Mostra tutto', skipOffstage: false), findsNothing); // ...and nothing to open it
    await h2.dispose(tester);
  });
}
