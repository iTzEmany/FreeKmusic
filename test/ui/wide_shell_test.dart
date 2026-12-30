import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/ui/screens/home/home_screen.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/shell/desktop_player_bar.dart';
import 'package:codecore/ui/shell/desktop_sidebar.dart';
import 'package:codecore/ui/shell/player_bar_parts.dart';
import 'package:codecore/ui/shell/side_panel.dart';
import 'package:codecore/ui/shell/shell_layout.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester t) async {
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
  for (var i = 0; i < 3; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

Future<Harness> _open(WidgetTester t, double w, {double h = 800}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final hs = await Harness.create(t, tracks: 4);
  await t.runAsync(() => hs.handler.playQueue([for (var i = 1; i <= 4; i++) QueueId(i)], 0));
  await hs.pump(t, const AppShell());
  await _settle(t);
  return hs;
}

ProviderContainer _c(WidgetTester t) => ProviderScope.containerOf(t.element(find.byType(AppShell)));

Future<void> _chord(WidgetTester t, LogicalKeyboardKey key) async {
  await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await t.sendKeyEvent(key);
  await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await _settle(t);
}

void main() {
  test('the page keeps its minimum: first the labels go, then the panel covers it', () {
    for (var w = 600.0; w <= 2000; w += 20) {
      for (final p in [SidePanel.none, SidePanel.queue]) {
        for (final c in [false, true]) {
          final l = shellLayout(w, p, collapsed: c);
          if (p != SidePanel.none && !l.panelOver) expect(l.page, greaterThanOrEqualTo(CcDims.pageMin), reason: '$w');
          if (c || !l.canExpand) expect(l.rail, isTrue, reason: '$w');
        }
      }
    }
    final wide = shellLayout(1280, SidePanel.queue, collapsed: false);
    expect((wide.rail, wide.panelOver), (false, false));
    final mid = shellLayout(1024, SidePanel.queue, collapsed: false);
    expect((mid.rail, mid.panelOver), (true, false));
    final small = shellLayout(860, SidePanel.queue, collapsed: false);
    expect((small.rail, small.panelOver), (true, true));
  });

  for (final w in [400.0, 600.0, 700.0, 840.0, 900.0, 1024.0, 1280.0]) {
    testWidgets('${w.round()} px, queue open: no overflow in any tab', (t) async {
      final h = await _open(t, w, h: 480);
      if (w >= CcDims.shellBreakpoint) {
        await t.tap(find.byTooltip('Coda'));
      } else {
        _c(t).read(sidePanelProvider.notifier).toggle(SidePanel.queue);
      }
      await _settle(t);
      expect(find.byType(SidePanelView), w >= CcDims.shellBreakpoint ? findsOneWidget : findsNothing);
      for (final tab in NavTab.values) {
        _c(t).read(navIndexProvider.notifier).set(tab.index);
        await _settle(t);
        expect(t.takeException(), isNull, reason: tab.name);
      }
      await h.dispose(t);
    });
  }

  testWidgets('700 px: sidebar and bar with every control, not the phone dock', (t) async {
    final h = await _open(t, 700);
    expect(find.byType(DesktopSidebar), findsOneWidget);
    expect(find.descendant(of: find.byType(DesktopPlayerBar), matching: find.byType(BarSeek)), findsOneWidget);
    for (final tip in ['Brano precedente', 'Pausa', 'Brano successivo', 'Coda', 'Volume']) {
      expect(find.byTooltip(tip), findsOneWidget, reason: tip);
    }
    await h.dispose(t);
  });

  testWidgets('440 px on a computer: the dock has previous, next, queue and volume', (t) async {
    final h = await _open(t, 440);
    for (final tip in ['Brano precedente', 'Brano successivo', 'Coda', 'Volume']) {
      expect(find.byTooltip(tip), findsOneWidget, reason: tip);
    }
    await h.dispose(t);
  });

  testWidgets('860 px: the queue covers the page; Esc and a click beside it close it', (t) async {
    final h = await _open(t, 860);
    final page = t.getSize(find.byType(HomeScreen).first).width;
    await _chord(t, LogicalKeyboardKey.keyJ);
    expect(find.byType(SidePanelView), findsOneWidget);
    expect(t.getSize(find.byType(HomeScreen).first).width, page, reason: 'the page is not squeezed');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settle(t);
    expect(find.byType(SidePanelView), findsNothing);
    await _chord(t, LogicalKeyboardKey.keyJ);
    await t.tapAt(const Offset(200, 300));
    await _settle(t);
    expect(find.byType(SidePanelView), findsNothing);
    await h.dispose(t);
  });

  testWidgets('Ctrl+B and the button collapse the sidebar, and it is remembered', (t) async {
    final h = await _open(t, 1280);
    double side() => t.getSize(find.byType(DesktopSidebar)).width;
    expect(side(), CcDims.sidebarWidth);
    await _chord(t, LogicalKeyboardKey.keyB);
    expect(side(), CcDims.sidebarCollapsedWidth);
    expect(h.store.readSidebarCollapsed(), isTrue);
    await t.tap(find.byTooltip('Allarga la barra laterale'));
    await _settle(t);
    expect(side(), CcDims.sidebarWidth);
    await h.dispose(t);
  });

  testWidgets('Ctrl+4 and Ctrl+1 change tab, M mutes, the wheel moves the volume', (t) async {
    final h = await _open(t, 1280);
    await _chord(t, LogicalKeyboardKey.digit4);
    expect(find.byType(SettingsScreen), findsOneWidget);
    await _chord(t, LogicalKeyboardKey.digit1);
    expect(_c(t).read(navIndexProvider), NavTab.home.index);
    _c(t).read(volumeProvider.notifier).set(0.5);
    await t.pump();
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    mouse.hover(t.getCenter(find.byType(VolumeControl)));
    await t.sendEventToBinding(mouse.scroll(const Offset(0, 53)));
    expect(_c(t).read(volumeProvider), closeTo(0.45, 0.001));
    await t.sendKeyEvent(LogicalKeyboardKey.keyM);
    await _settle(t);
    expect(_c(t).read(volumeProvider), 0);
    await h.dispose(t);
  });

  testWidgets('a covering panel closes on Back and on every way to another page', (t) async {
    final h = await _open(t, 860);
    Future<void> closedBy(String way, Future<void> Function() act) async {
      await _chord(t, LogicalKeyboardKey.keyJ);
      expect(find.byType(SidePanelView), findsOneWidget, reason: way);
      await act();
      await _settle(t);
      expect(find.byType(SidePanelView), findsNothing, reason: way);
    }

    await _chord(t, LogicalKeyboardKey.digit3);
    await closedBy('Back', () => t.binding.handlePopRoute());
    expect(_c(t).read(navIndexProvider), NavTab.library.index, reason: 'Back only closed the panel');
    await closedBy('tab', () => _chord(t, LogicalKeyboardKey.digit1));
    await closedBy('same tab', () => _chord(t, LogicalKeyboardKey.digit1));
    await closedBy('sidebar, same tab', () => t.tap(find.descendant(of: find.byType(DesktopSidebar), matching: find.byIcon(Icons.home_rounded))));
    await closedBy('Ctrl+F', () => _chord(t, LogicalKeyboardKey.keyF));
    await closedBy('page', () async {
      final nav = _c(t).read(tabNavigatorKeysProvider)[_c(t).read(navIndexProvider)].currentState!;
      nav.push(MaterialPageRoute<void>(builder: (_) => const SizedBox())).ignore();
    });
    await h.dispose(t);
  });

  for (final w in [600.0, 720.0]) {
    for (final playing in [false, true]) {
      testWidgets('${w.round()} px at 200% text, track $playing: the small bar does not overflow', (t) async {
        t.view.physicalSize = Size(w, 800);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final hs = await Harness.create(t, tracks: 4);
        if (playing) await t.runAsync(() => hs.handler.playQueue([QueueId(1)], 0));
        await hs.pump(t, const Scaffold(body: Align(alignment: Alignment.bottomCenter, child: DesktopPlayerBar())), textScale: 2);
        await _settle(t);
        expect(t.takeException(), isNull);
        await hs.dispose(t);
      });
    }
  }

  Future<void> resize(WidgetTester t, double w) async {
    t.view.physicalSize = Size(w, 800);
    await _settle(t);
  }

  testWidgets('a saved docked queue without room hides, keeps the choice and comes back', (t) async {
    t.view.physicalSize = const Size(900, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final hs = await Harness.create(t, tracks: 4);
    await t.runAsync(() => hs.store.writeSidePanel('queue'));
    await hs.pump(t, const AppShell());
    await _settle(t);
    expect(find.byType(SidePanelView), findsNothing, reason: 'startup does not cover the page');
    expect(hs.store.readSidePanel(), 'queue');
    await resize(t, 1280);
    expect(find.byType(SidePanelView), findsOneWidget, reason: 'docked again');
    await resize(t, 900);
    expect(find.byType(SidePanelView), findsNothing, reason: 'losing room does not cover');
    await _chord(t, LogicalKeyboardKey.keyJ);
    expect(find.byType(SidePanelView), findsOneWidget, reason: 'asked for: covers');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settle(t);
    expect(find.byType(SidePanelView), findsNothing);
    expect(hs.store.readSidePanel(), 'queue');
    await resize(t, 1280);
    expect(find.byType(SidePanelView), findsOneWidget);
    await _chord(t, LogicalKeyboardKey.keyJ);
    expect(hs.store.readSidePanel(), 'none', reason: 'closing a docked panel is a choice');
    await hs.dispose(t);
  });

  testWidgets('a covering panel docks when room comes, and hides without covering when it goes', (t) async {
    final h = await _open(t, 900);
    await _chord(t, LogicalKeyboardKey.keyJ);
    await resize(t, 1280);
    expect(find.byType(SidePanelView), findsOneWidget);
    await resize(t, 900);
    expect(find.byType(SidePanelView), findsNothing);
    expect(h.store.readSidePanel(), isNull);
    await _chord(t, LogicalKeyboardKey.keyJ);
    expect(find.byType(SidePanelView), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('small wheel deltas add up in proportion, never more than 5% each', (t) async {
    final h = await _open(t, 1280);
    _c(t).read(volumeProvider.notifier).set(0.5);
    await t.pump();
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    mouse.hover(t.getCenter(find.byType(VolumeControl)));
    for (var i = 0; i < 10; i++) {
      await t.sendEventToBinding(mouse.scroll(const Offset(0, 2)));
    }
    expect(_c(t).read(volumeProvider), closeTo(0.48, 0.001));
    await t.sendEventToBinding(mouse.scroll(const Offset(0, -500)));
    expect(_c(t).read(volumeProvider), closeTo(0.53, 0.001));
    await h.dispose(t);
  });

  testWidgets('Ctrl+B changes nothing where the labels cannot fit', (t) async {
    final h = await _open(t, 700);
    await _chord(t, LogicalKeyboardKey.keyB);
    expect(h.store.readSidebarCollapsed(), isFalse);
    await h.dispose(t);
  });

  testWidgets('the wheel moves the volume over the popup slider too', (t) async {
    final h = await _open(t, 400);
    _c(t).read(volumeProvider.notifier).set(0.5);
    await t.tap(find.byTooltip('Volume'));
    await _settle(t);
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    mouse.hover(t.getCenter(find.byType(Slider).last));
    await t.sendEventToBinding(mouse.scroll(const Offset(0, 53)));
    expect(_c(t).read(volumeProvider), closeTo(0.45, 0.001));
    await h.dispose(t);
  });
}
