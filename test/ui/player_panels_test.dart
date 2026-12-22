// Phase 248.2/248.3: the lyrics edge of the player and the panel sheet / docked column.
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/ui/screens/lyrics/lyrics_panel.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_controls.dart' show NpBottomRow;
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/screens/now_playing/player_panels.dart';
import 'package:codecore/ui/screens/now_playing/queue_sheet.dart';
import 'package:codecore/ui/widgets/panel_shell.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester t) async {
  // DB answers come in a few event-queue turns; the pumps run the sheet animation.
  for (var i = 0; i < 10; i++) {
    await t.runAsync(pumpEventQueue);
    await t.pump();
  }
  await t.pump(const Duration(milliseconds: 300));
  await t.pump(const Duration(milliseconds: 300));
}

Future<Harness> _open(
  WidgetTester t, {
  Size size = const Size(411, 800),
  double textScale = 1,
  bool? desktop,
}) async {
  // A phone by default: the host is Linux.
  debugIsDesktopOverride ??= desktop ?? false;
  addTearDown(() => debugIsDesktopOverride = null);
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final h = await Harness.create(t, tracks: 3);
  final rows = (await t.runAsync(() => h.db.select(h.db.tracks).get()))!;
  await t.runAsync(() => h.handler.playQueue([for (final r in rows) QueueId(r.id)], 0));
  await h.pump(t, NowPlayingScreen(desktop: desktop), textScale: textScale);
  await _settle(t);
  return h;
}

final _edge = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_LyricsEdge', skipOffstage: false);
final _queueButton = find.descendant(of: find.byType(NpBottomRow), matching: find.text('Coda'));
Finder _tab(String label) => find.descendant(of: find.byType(PanelShell), matching: find.text(label)).last;
PlayerPanel _selected(WidgetTester t) => t.widget<PlayerPanels>(find.byType(PlayerPanels)).panel;

Future<void> _tapEdge(WidgetTester t) async {
  // The visible strip is the lower part of the target.
  await t.tapAt(t.getRect(_edge).bottomCenter - const Offset(0, 10));
  await _settle(t);
}

void main() {
  testWidgets('the edge (tap and drag up) opens on «Testo», «Coda» on the queue', (t) async {
    final sem = t.ensureSemantics();
    final h = await _open(t);
    expect(
      t.getSemantics(_edge),
      isSemantics(isButton: true, label: 'Testo del brano', hint: 'Tocca o trascina in su per aprire', hasTapAction: true),
    );
    await _tapEdge(t);
    expect(_selected(t), PlayerPanel.lyrics);
    expect(find.byType(LyricsPanel), findsOneWidget);
    await t.tap(find.byTooltip('Chiudi'));
    await _settle(t);

    await t.drag(_edge, const Offset(0, -120));
    await _settle(t);
    expect(_selected(t), PlayerPanel.lyrics);
    await t.tap(find.byTooltip('Chiudi'));
    await _settle(t);

    await t.tap(_queueButton);
    await _settle(t);
    expect(_selected(t), PlayerPanel.queue);
    expect(find.byType(QueueSheet), findsOneWidget);
    sem.dispose();
    await h.dispose(t);
  });

  testWidgets('a tab change keeps the sheet; header, handle, outside tap, «Chiudi» and Back close it', (t) async {
    final h = await _open(t);
    final closers = <String, Future<void> Function()>{
      'header drag': () => t.drag(find.descendant(of: find.byType(PanelShell), matching: find.text('Curiosità')).first, const Offset(0, 700)),
      'handle drag': () => t.dragFrom(t.getRect(find.byType(PanelShell)).topCenter + const Offset(0, 16), const Offset(0, 700)),
      'outside tap': () => t.tapAt(const Offset(200, 10)),
      '«Chiudi»': () => t.tap(find.byTooltip('Chiudi')),
      'Back': () => t.binding.handlePopRoute(),
    };
    for (final close in closers.entries) {
      await _tapEdge(t);
      expect(t.getRect(find.byType(PanelShell)).top, 36, reason: 'player left above the sheet');
      for (final (label, panel) in [('Crediti', PlayerPanel.credits), ('Coda', PlayerPanel.queue), ('Curiosità', PlayerPanel.curiosity)]) {
        await t.tap(_tab(label));
        await _settle(t);
        expect(_selected(t), panel);
      }
      await close.value();
      await _settle(t);
      expect(find.byType(PlayerPanels), findsNothing, reason: close.key);
      expect(find.byType(NowPlayingScreen), findsOneWidget, reason: close.key);
    }
    await h.dispose(t);
  });

  for (final size in [const Size(360, 640), const Size(411, 800)]) {
    testWidgets('${size.width.toInt()}x${size.height.toInt()}: 26 dp of edge, its 48 dp target over no button', (t) async {
      final h = await _open(t, size: size);
      final edge = t.getRect(_edge);
      expect(edge.height, 48);
      expect(edge.bottom, size.height);
      for (final button in [find.bySubtype<ButtonStyleButton>(), find.byType(IconButton)]) {
        for (final e in find.descendant(of: find.byType(NpBottomRow), matching: button).evaluate()) {
          final r = t.getRect(find.byElementPredicate((x) => x == e));
          expect(r.bottom, lessThanOrEqualTo(edge.top), reason: '${e.widget} under the edge');
        }
      }
      await h.dispose(t);
    });
  }

  testWidgets('below 560 dp no edge on the first screen: it is reached by scrolling', (t) async {
    final h = await _open(t, size: const Size(360, 520));
    expect(t.getRect(_edge).top + 22, greaterThanOrEqualTo(520));
    await t.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await _settle(t);
    expect(t.getRect(_edge).bottom, lessThanOrEqualTo(520));
    await h.dispose(t);
  });

  for (final (width, column) in [(1280.0, 520.0), (1000.0, 400.0)]) {
    testWidgets('docked at ${width.toInt()}: a ${column.toInt()} dp column, «Coda» selects its tab', (t) async {
      // 520 is the desktop window's; a landscape tablet keeps 400.
      final h = await _open(t, size: Size(width, 800), desktop: width >= 1100);
      expect(_edge, findsNothing);
      expect(t.getSize(find.byType(PlayerPanels)).width, column);
      expect(_selected(t), PlayerPanel.lyrics);
      expect(find.byTooltip('Chiudi'), findsNothing);
      await t.tap(_queueButton);
      await _settle(t);
      expect(_selected(t), PlayerPanel.queue);
      expect(find.byType(QueueSheet), findsOneWidget);
      await h.dispose(t);
    });
  }

  testWidgets('a radio has no edge, and only the queue tab has content', (t) async {
    t.view.physicalSize = const Size(411, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, radio: true);
    await t.runAsync(() => h.handler.playStations(
      const [RadioStation(id: 'a', name: 'Radio Alfa', streamUrl: 'http://radio.test/a')],
      0,
    ));
    await h.pump(t, const NowPlayingScreen());
    await _settle(t);
    expect(_edge, findsNothing);
    await t.tap(_queueButton);
    await _settle(t);
    expect(find.byType(QueueSheet), findsOneWidget);
    for (final label in ['Testo', 'Curiosità', 'Crediti']) {
      await t.tap(_tab(label));
      await _settle(t);
      expect(find.text('La radio in diretta non ha testo, curiosità o crediti.'), findsOneWidget, reason: label);
    }
    await h.dispose(t);
  });

  testWidgets('the open sheet follows a track change', (t) async {
    final h = await _open(t);
    await _tapEdge(t);
    expect(t.widget<LyricsPanel>(find.byType(LyricsPanel)).track.title, 'Song 0');
    await t.runAsync(() => h.handler.skipToNext());
    await _settle(t);
    expect(t.widget<LyricsPanel>(find.byType(LyricsPanel)).track.title, 'Song 1');
    await h.dispose(t);
  });

  testWidgets('reduce motion: the sheet is there in one frame', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = await _open(t);
    await t.tap(_queueButton);
    await t.pump();
    await t.pump();
    expect(t.getRect(find.byType(PanelShell)).top, 36);
    await h.dispose(t);
  });

  for (final size in [const Size(360, 640), const Size(900, 420)]) {
    testWidgets('text 200 % at ${size.width.toInt()}x${size.height.toInt()}: every tab without overflow', (t) async {
      final h = await _open(t, size: size, textScale: 2);
      if (size.width < 900) {
        await t.scrollUntilVisible(_queueButton, 100, scrollable: find.byType(Scrollable).first);
        await t.tap(_queueButton);
        await _settle(t);
      }
      for (final label in ['Testo', 'Curiosità', 'Crediti', 'Coda']) {
        await t.tap(_tab(label));
        await _settle(t);
        expect(t.takeException(), isNull, reason: label);
      }
      await h.dispose(t);
    });
  }

  testWidgets('desktop: Esc closes the sheet first, not the player', (t) async {
    final h = await _open(t, size: const Size(700, 800), desktop: true);
    await _tapEdge(t);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settle(t);
    expect(find.byType(PlayerPanels), findsNothing);
    expect(find.byType(NowPlayingScreen), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('wide desktop window: the queue opens as a dialog that lays out', (t) async {
    debugIsDesktopOverride = true;
    final h = await _open(t, size: const Size(1280, 800), desktop: true);
    // As the search notice «Vedi coda» does.
    showPlayerPanels(t.element(find.byType(NowPlayingScreen)), PlayerPanel.queue).ignore();
    await _settle(t);
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.descendant(of: find.byType(Dialog), matching: find.byType(QueueSheet)), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.tap(find.byTooltip('Chiudi'));
    await _settle(t);
    expect(find.byType(Dialog), findsNothing);
    await h.dispose(t);
  });
}
