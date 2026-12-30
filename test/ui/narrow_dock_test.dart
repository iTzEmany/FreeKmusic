// B1 (D-1547): a computer window under 600 px has one row of transport over the tabs.
import 'dart:async';

import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/providers/player_streams.dart' show durationProvider, streamLoadingProvider;
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/shell/bottom_bar.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:codecore/ui/widgets/play_buttons.dart';
import 'package:codecore/ui/widgets/seek_bar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/radio_fixture.dart' show kFaro, kOnda;
import '../support/wait_until.dart';

void main() {
  Future<Harness> open(WidgetTester t, Size size, {double textScale = 1, bool radio = false, List<Override> extra = const []}) async {
    debugIsDesktopOverride = true;
    addTearDown(() => debugIsDesktopOverride = null);
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 3, radio: radio);
    final rows = await t.runAsync(() => h.db.select(h.db.tracks).get());
    await t.runAsync(() => radio
        ? h.handler.playStations(const [kOnda, kFaro], 0)
        : h.handler.playQueue([for (final r in rows!) QueueId(r.id)], 0));
    await h.pump(t, const AppShell(), textScale: textScale, extraOverrides: [
      durationProvider.overrideWith((ref) => Stream.value(const Duration(seconds: 100))),
      ...extra,
    ]);
    await pumpUntil(t, () => find.byTooltip('Brano successivo').evaluate().isNotEmpty);
    await t.pump(const Duration(milliseconds: 300));
    return h;
  }

  Finder inDock(Finder f) => find.descendant(of: find.byType(ShellDock), matching: f);
  Finder button(String tip) => inDock(tip == 'Pausa'
      ? find.byType(PlayCircleButton)
      : find.ancestor(of: find.byTooltip(tip), matching: find.byType(IconButton)));

  testWidgets('one row and the tabs in 120 px, every control at least 40 px', (t) async {
    final h = await open(t, const Size(500, 800));
    expect(t.getSize(find.byType(ShellDock)).height, lessThanOrEqualTo(121));
    for (final tip in ['Aggiungi ai preferiti', 'Brano precedente', 'Pausa', 'Brano successivo', 'Coda', 'Dispositivi', 'Volume']) {
      expect(button(tip), findsOneWidget, reason: tip);
      expect(t.getSize(button(tip)).shortestSide, greaterThanOrEqualTo(40), reason: tip);
    }
    expect(inDock(find.byType(SeekBar)), findsOneWidget);
    await t.tap(button('Brano successivo'));
    await pumpUntil(t, () => h.handler.currentIndex == 1);
    await t.tap(button('Brano precedente'));
    await pumpUntil(t, () => h.handler.currentIndex == 0);
    await t.tap(button('Pausa'));
    await pumpUntil(t, () => !h.backend.playing);
    await h.dispose(t);
  });

  testWidgets('the line seeks by pointer and by arrow keys', (t) async {
    final h = await open(t, const Size(500, 800));
    final line = inDock(find.byType(Slider)).first;
    expect(t.getSize(line).height, 20);
    final look = SliderTheme.of(t.element(line));
    expect(look.activeTrackColor, t.element(line).cc.accent);
    expect(look.tickMarkShape, SliderTickMarkShape.noTickMark);
    await t.tapAt(t.getCenter(line));
    await pumpUntil(t, () => h.backend.seeks.isNotEmpty);
    expect(h.backend.seeks.last.inSeconds, inInclusiveRange(45, 55));
    final before = h.backend.seeks.length;
    t.widget<FocusableActionDetector>(find.descendant(of: line, matching: find.byType(FocusableActionDetector))).focusNode!.requestFocus();
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await pumpUntil(t, () => h.backend.seeks.length > before);
    await h.dispose(t);
  });

  testWidgets('a starting stream keeps the same play button and its keyboard focus', (t) async {
    final loading = StreamController<bool>();
    final h = await open(t, const Size(500, 800), extra: [streamLoadingProvider.overrideWith((ref) => loading.stream)]);
    final play = inDock(find.byType(PlayCircleButton));
    Focus.of(t.element(find.descendant(of: play, matching: find.byType(Icon)))).requestFocus();
    await t.pump();
    final focused = FocusManager.instance.primaryFocus;
    loading.add(true);
    await pumpUntil(t, () => find.byKey(const ValueKey('mini-loading')).evaluate().isNotEmpty);
    expect(play, findsOneWidget);
    expect(FocusManager.instance.primaryFocus, same(focused));
    expect(focused!.context, isNotNull);
    await h.dispose(t);
    await t.runAsync(loading.close);
  });

  testWidgets('a radio has no seek line in the dock', (t) async {
    final h = await open(t, const Size(500, 800), radio: true);
    expect(inDock(find.byType(SeekBar)), findsNothing);
    expect(button('Brano successivo'), findsOneWidget);
    await h.dispose(t);
    // The listening stint's two minute timer.
    await t.pump(const Duration(minutes: 2));
  });

  // Window width, text size, devices shown, queue shown.
  for (final (width, scale, devices, queue) in const [
    (400.0, 1.0, false, false),
    (440.0, 1.0, false, true),
    (500.0, 1.0, true, true),
    (400.0, 1.3, false, false),
    (500.0, 1.3, true, true),
  ]) {
    testWidgets('$width x 480 at $scale: no overflow, devices then queue give way', (t) async {
      final h = await open(t, Size(width, 480), textScale: scale);
      expect(t.takeException(), isNull);
      expect(button('Dispositivi'), devices ? findsOneWidget : findsNothing);
      expect(button('Coda'), queue ? findsOneWidget : findsNothing);
      for (final tip in ['Brano precedente', 'Pausa', 'Brano successivo', 'Volume']) {
        expect(button(tip), findsOneWidget, reason: tip);
      }
      await h.dispose(t);
    });
  }
}
