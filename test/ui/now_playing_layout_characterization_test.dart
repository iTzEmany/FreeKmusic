// Characterization test (phase 243.4, flipped by phase 248): pins the layout of the full player.
// - 26 dp of the lyrics edge show under the first screen, none below 560 dp (F-1573/F-1574);
// - the phone cover is capped at min(460, height * 0.42): it binds on 800 dp, the room left on 640 (F-1575);
// - the panel titles are semantics headers (F-1578);
// - «Cerca testo» takes one tap inside the panel (F-1582);
// - a tap on a queue row jumps to it (F-1583);
// - «Mostra tutto» follows the text scale (F-1579).
// Golden `desktop_*_now_playing*` are not touched.
import 'dart:async';

import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/online_providers.dart' show lyricsChainProvider;
import 'package:codecore/services/online/catalog/lyrics_chain.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_controls.dart' show NpBottomRow;
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/screens/now_playing/queue_sheet.dart';
import 'package:codecore/ui/widgets/panel_shell.dart';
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
  LyricsChain? chain,
}) async {
  // The phone layout: the host is Linux.
  debugIsDesktopOverride = false;
  addTearDown(() => debugIsDesktopOverride = null);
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
  await h.pump(
    tester,
    const NowPlayingScreen(),
    textScale: textScale,
    extraOverrides: [if (chain != null) lyricsChainProvider.overrideWithValue(chain)],
  );
  await pumpUntil(tester, () => find.byType(RingProgress).evaluate().isNotEmpty, reason: 'player built');
  await _settle(tester);
  return h;
}

final _edge = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_LyricsEdge', skipOffstage: false);
Finder _tab(String label) => find.descendant(of: find.byType(PanelShell), matching: find.text(label)).last;

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.descendant(of: find.byType(NpBottomRow, skipOffstage: false), matching: find.text('Coda')));
  await _settle(tester);
}

class _Chain extends Fake implements LyricsChain {
  int calls = 0;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #find) return super.noSuchMethod(invocation);
    calls++;
    return Completer<Never>().future; // never answers: the panel stays searching
  }
}

void main() {
  // The 26 dp strip starts 22 dp under the top of the edge's 48 dp target.
  double peek(WidgetTester tester, double viewHeight) =>
      (viewHeight - tester.getTopLeft(_edge).dy - 22).clamp(0.0, double.infinity);

  for (final (size, expected) in [(const Size(411, 800), 26.0), (const Size(360, 640), 26.0), (const Size(360, 500), 0.0)]) {
    testWidgets('peek of the lyrics edge at ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      final h = await _open(tester, size);
      expect(peek(tester, size.height), closeTo(expected, 1));
      await h.dispose(tester);
    });
  }

  testWidgets('the phone cover: 336 on 800 dp (the 0.42 cap), 228 on 640, 460 on a tall screen', (tester) async {
    final sizes = <double, double>{};
    for (final s in [const Size(411, 800), const Size(360, 640), const Size(700, 1400)]) {
      final h = await _open(tester, s);
      sizes[s.height] = tester.getSize(find.descendant(of: find.byType(NowPlayingScreen), matching: find.byType(RingProgress)).first).width;
      await h.dispose(tester);
    }
    // A short screen is bound by the room the page leaves, the others by the cap.
    expect(sizes, {800.0: 336.0, 640.0: 228.0, 1400.0: 460.0});
  });

  testWidgets('every panel title is a semantics header', (tester) async {
    final sem = tester.ensureSemantics();
    final h = await _open(tester, const Size(411, 800));
    await _openSheet(tester);
    for (final title in ['Testo', 'Curiosità', 'Crediti', 'Coda']) {
      await tester.tap(_tab(title));
      await _settle(tester);
      final f = find.descendant(of: find.byType(PanelShell), matching: find.text(title)).first;
      expect(tester.getSemantics(f).flagsCollection.isHeader, isTrue, reason: title);
    }
    await h.dispose(tester);
    sem.dispose();
  });

  testWidgets('«Cerca testo» takes one tap in the panel', (tester) async {
    final chain = _Chain();
    final h = await _open(tester, const Size(411, 800), chain: chain);
    await _openSheet(tester);
    await tester.tap(_tab('Testo'));
    await _settle(tester);
    await tester.tap(find.text('Cerca testo'));
    await pumpUntil(tester, () => chain.calls == 1, reason: 'search started');
    await tester.pump();
    expect(find.text('Cerco il testo…'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a tap on a queue row jumps to it', (tester) async {
    final h = await _open(tester, const Size(411, 800));
    expect(h.handler.currentIndex, 0);
    await _openSheet(tester);
    await tester.tap(find.descendant(of: find.byType(QueueSheet), matching: find.text('Song 1')));
    await _settle(tester);
    expect(h.handler.currentIndex, 1);
    await h.dispose(tester);
  });

  testWidgets('«Mostra tutto» follows the text scale: at 2.0 a cut text has its button', (tester) async {
    final text = List.generate(3, (i) => 'Frase numero $i del brano.').join(' ');
    for (final scale in [1.0, 2.0]) {
      final h = await _open(tester, const Size(411, 800), textScale: scale, curiosities: text);
      await tester.scrollUntilVisible(find.byType(NpBottomRow), 100, scrollable: find.byType(Scrollable).first);
      await _openSheet(tester);
      await tester.tap(_tab('Curiosità'));
      await _settle(tester);
      final p = tester.renderObject<RenderParagraph>(find.textContaining('Frase numero 0', skipOffstage: false));
      expect(p.didExceedMaxLines, scale == 2.0);
      expect(find.text('Mostra tutto', skipOffstage: false), scale == 2.0 ? findsOneWidget : findsNothing);
      await h.dispose(tester);
    }
  });
}
