// «Riprendi» as a carousel that grows (D-1446, mockup B): sizes, snap, keyboard, wheel,
// screen reader and what must not rebuild.
import 'dart:async';

import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/player_streams.dart' show durationProvider, positionProvider;
import 'package:codecore/ui/screens/home/resume_carousel.dart';
import 'package:codecore/ui/screens/home/resume_progress.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import '../support/resume_card.dart';

const _long = 'A very long title that cannot fit on one line';

Finder _card(String id) => resumeCard('card-$id');

void main() {
  late List<String> tapped;
  setUp(() => tapped = []);

  Future<void> pump(
    WidgetTester tester, {
    List<String>? ids,
    bool reduce = true,
    double scale = 1,
    double width = 360,
    String? playing,
    Stream<Duration>? position,
    Map<String, String> keys = const {},
  }) async {
    ids ??= [for (var i = 0; i < 8; i++) 'i$i'];
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          positionProvider.overrideWith((ref) => position ?? const Stream.empty()),
          durationProvider.overrideWith((ref) => Stream.value(const Duration(seconds: 100))),
        ],
        child: MaterialApp(
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c).copyWith(
              disableAnimations: reduce,
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: ListView(
              children: [
                ResumeCarousel(
                  slots: [
                    for (final id in ids)
                      ResumeSlot(
                        key: keys[id] ?? 'card-$id',
                        id: id,
                        title: id == 'i1' ? _long : 'Title $id',
                        meta: 'Album, Artist $id',
                        short: 'Album',
                        label: 'Album, Title $id',
                        cover: const SizedBox.square(dimension: kResumeLead),
                        onTap: () => tapped.add(id),
                        progress: id == 'i0' ? .36 : null,
                        live: id == playing ? (0, 2) : null,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  ScrollPosition position(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(of: find.byType(ResumeCarousel), matching: find.byType(Scrollable)),
      )
      .position;

  double left(WidgetTester tester, String id) => tester.getTopLeft(_card(id)).dx;
  double side(WidgetTester tester, String id) => tester.getSize(_card(id)).width;

  testWidgets('at rest: 196 at the 16 px margin, then 116, the third peeks', (tester) async {
    await pump(tester);
    expect([side(tester, 'i0'), side(tester, 'i1'), side(tester, 'i2')], [196, 116, 116]);
    expect([left(tester, 'i0'), left(tester, 'i1'), left(tester, 'i2')], [16, 224, 352]);
  });

  testWidgets('halfway the two leading items are in between', (tester) async {
    await pump(tester);
    position(tester).correctPixels(kResumeStride / 2);
    position(tester).notifyListeners();
    await tester.pump();
    expect(side(tester, 'i0'), 196);
    expect(side(tester, 'i1'), 156);
    expect(left(tester, 'i0'), 16 - 104 - 2.5);
  });

  testWidgets('a drag snaps to an item, a flick goes further, the last can lead', (tester) async {
    await pump(tester, reduce: false);
    await tester.timedDrag(_card('i0'), const Offset(-150, 0), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(position(tester).pixels, closeTo(kResumeStride, .5));
    expect(side(tester, 'i1'), closeTo(196, .5));
    expect(left(tester, 'i1'), closeTo(16, .5));
    await tester.fling(_card('i1'), const Offset(-200, 0), 1500);
    await tester.pumpAndSettle();
    expect(position(tester).pixels / kResumeStride, greaterThan(2));
    expect((position(tester).pixels / kResumeStride) % 1, closeTo(0, .01));
    await tester.fling(find.byType(ResumeCarousel), const Offset(-300, 0), 20000);
    await tester.pumpAndSettle();
    expect(left(tester, 'i7'), closeTo(16, .5));
    expect(side(tester, 'i7'), closeTo(196, .5));
  });

  testWidgets('reduced motion: the release lands on its item at once', (tester) async {
    await pump(tester);
    await tester.timedDrag(_card('i0'), const Offset(-150, 0), const Duration(seconds: 1));
    await tester.pump();
    await tester.pump();
    expect(position(tester).pixels, kResumeStride);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('every item has its title under it, at 200% text on 360 too', (tester) async {
    for (final scale in [1.0, 2.0]) {
      await pump(tester, scale: scale);
      for (var i = 0; i < 8; i++) {
        expect(find.text(i == 1 ? _long : 'Title i$i'), findsOneWidget);
      }
      final bottom = tester.getBottomLeft(find.byType(ResumeCarousel)).dy;
      for (final id in ['i0', 'i1']) {
        expect(tester.getBottomLeft(_card(id)).dy, lessThanOrEqualTo(bottom));
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('one or two items do not scroll', (tester) async {
    for (final ids in [
      ['i0'],
      ['i0', 'i1'],
    ]) {
      await pump(tester, ids: ids);
      expect(position(tester).maxScrollExtent, 0);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a tap on any item acts on it directly and brings it to lead', (tester) async {
    await pump(tester);
    await tester.tap(_card('i1'));
    expect(tapped, ['i1']);
    await tester.pumpAndSettle();
    expect(left(tester, 'i1'), 16);
    await tester.tap(_card('i1'));
    expect(tapped, ['i1', 'i1']);
  });

  testWidgets('a tapped item stays leading while the list reorders under it', (tester) async {
    await pump(tester, reduce: false);
    await tester.tap(_card('i1'));
    await tester.pump(const Duration(milliseconds: 50));
    await pump(tester, ids: ['i1', 'i0', 'i2', 'i3'], reduce: false);
    await tester.pumpAndSettle();
    expect(left(tester, 'i1'), closeTo(16, .5));
  });

  testWidgets('the leading item stays leading when the list changes', (tester) async {
    await pump(tester);
    position(tester).jumpTo(2 * kResumeStride);
    await tester.pump();
    await pump(tester, ids: ['new', 'i5', 'i2', 'i3']);
    await tester.pump();
    expect(left(tester, 'i2'), 16);
    expect(side(tester, 'i2'), 196);
    await pump(tester, ids: ['x', 'y']); // gone, and too few to scroll
    await tester.pump();
    expect(left(tester, 'x'), 16);
    expect(tester.takeException(), isNull);
  });

  testWidgets('arrow keys move the focus and bring it to lead, with a visible border', (
    tester,
  ) async {
    await pump(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(left(tester, 'i1'), 16);
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: _card('i1'), matching: find.byType(DecoratedBox)).first,
    );
    expect((box.decoration as BoxDecoration).border, isNotNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(tapped, ['i1']);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(left(tester, 'i0'), 16);
  });

  testWidgets('wide window: one item per wheel notch, arrows with reduced motion', (tester) async {
    await pump(tester, width: 1000);
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(tester.getCenter(_card('i0'))));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 40)));
    await tester.pumpAndSettle();
    expect(position(tester).pixels, kResumeStride);
    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(position(tester).pixels, greaterThan(kResumeStride));
  });

  testWidgets('each item is one labelled button with its progress, and the row scrolls', (
    tester,
  ) async {
    final sem = tester.ensureSemantics();
    await pump(tester);
    expect(
      tester.getSemantics(_card('i0')),
      matchesSemantics(
        label: 'Album, Title i0',
        value: '36%',
        isButton: true,
        hasTapAction: true,
        isFocusable: true,
      ),
    );
    final node = tester.getSemantics(
      find.descendant(of: find.byType(ResumeCarousel), matching: find.byType(Scrollable)),
    );
    var scrolls = false;
    bool walk(SemanticsNode n) {
      scrolls |= n.getSemanticsData().hasAction(SemanticsAction.scrollLeft);
      n.visitChildren(walk);
      return true;
    }

    walk(node);
    expect(scrolls, isTrue);
    sem.dispose();
  });

  testWidgets('the position moves the bar and does not rebuild the carousel', (tester) async {
    final pos = StreamController<Duration>();
    // close() of a controller nobody listens to any more may not complete: do not wait.
    addTearDown(() => pos.close().ignore());
    await pump(tester, playing: 'i0', position: pos.stream);
    await tester.pump(); // the mouse arrows settle after the first frame
    final stack = find.descendant(
      of: find.descendant(of: find.byType(ResumeCarousel), matching: find.byType(ListenableBuilder)),
      matching: find.byType(Stack),
    );
    final before = tester.widget<Stack>(stack.first);
    pos.add(const Duration(seconds: 50));
    await tester.pump();
    await tester.pump();
    final bar = tester.widget<LinearProgressIndicator>(
      find.descendant(of: find.byType(ResumeProgressBar), matching: find.byType(LinearProgressIndicator)),
    );
    expect(bar.value, closeTo(.75, 1e-9));
    expect(identical(tester.widget<Stack>(stack.first), before), isTrue);
  });

  testWidgets('untouched at the start, a newer item is the one shown', (tester) async {
    await pump(tester, ids: ['a', 'b', 'c']);
    await pump(tester, ids: ['x', 'a', 'b', 'c']);
    await tester.pump();
    expect(left(tester, 'x'), 16);
  });

  testWidgets('items arriving in steps leave the newest in the leading place', (tester) async {
    for (final ids in [
      ['c'],
      ['b', 'c'],
      ['b', 'c', 'd'],
      ['a', 'b', 'c', 'd'],
    ]) {
      await pump(tester, ids: ids);
      await tester.pump();
    }
    expect(left(tester, 'a'), 16);
    expect(position(tester).pixels, 0);
  });

  testWidgets('a list change under the finger keeps the item being dragged', (tester) async {
    await pump(tester, reduce: false);
    final g = await tester.startGesture(tester.getCenter(_card('i0')));
    await g.moveBy(const Offset(-30, 0));
    await g.moveBy(const Offset(-10, 0));
    await tester.pump();
    await pump(tester, ids: ['x', 'i0', 'i1', 'i2'], reduce: false);
    await g.up();
    await tester.pumpAndSettle();
    expect(left(tester, 'i0'), closeTo(16, .5));
  });

  testWidgets('a list change while a release is snapping ends on the same item', (tester) async {
    await pump(tester, reduce: false);
    // Released near i0, carried by its speed to i2: the spring has barely started.
    await tester.fling(_card('i0'), const Offset(-60, 0), 600);
    await tester.pump(const Duration(milliseconds: 8));
    expect(position(tester).isScrollingNotifier.value, isTrue);
    expect(position(tester).pixels, lessThan(kResumeStride / 2));
    await pump(tester, ids: ['x', 'i0', 'i1', 'i2', 'i3'], reduce: false);
    await tester.pumpAndSettle();
    expect(left(tester, 'i2'), closeTo(16, .5));
  });

  testWidgets('items that swap keep the focus border', (tester) async {
    await pump(tester, keys: {'i0': 'card-first', 'i1': 'card-second'});
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    // Their places, and so their keys, swap.
    await pump(tester, ids: ['i1', 'i0', 'i2'], keys: {'i1': 'card-first', 'i0': 'card-second'});
    await tester.pumpAndSettle();
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: _card('second'), matching: find.byType(DecoratedBox)).first,
    );
    expect((box.decoration as BoxDecoration).border, isNotNull);
  });

  testWidgets('the block is as tall as its tallest item, the same while scrolling', (tester) async {
    await pump(tester, ids: ['a', 'b', 'c', 'd']);
    double height() => tester.getSize(find.byType(ResumeCarousel)).height;
    final rest = height();
    expect(rest - tester.getSize(_card('a')).height, inInclusiveRange(0, 2));
    position(tester).jumpTo(kResumeStride * 1.5);
    await tester.pump();
    expect(height(), rest);
    await pump(tester, ids: ['a', 'i1', 'c', 'd']); // i1 has the two line title
    expect(height(), greaterThan(rest));
  });

  testWidgets('a small card has the one line form, the leading one the long one', (tester) async {
    await pump(tester, ids: ['a', 'b']);
    expect(find.text('Album, Artist a'), findsOneWidget);
    expect(find.text('Album, Artist b'), findsNothing);
    expect(find.text('Album'), findsOneWidget);
  });

  testWidgets('with a card leading, the one before it is off screen', (tester) async {
    await pump(tester);
    position(tester).jumpTo(2 * kResumeStride);
    await tester.pump();
    expect(left(tester, 'i1') + side(tester, 'i1'), lessThanOrEqualTo(0));
    expect(left(tester, 'i2'), 16);
  });

  testWidgets('wide window: the arrows sit on the small covers, not on the text', (tester) async {
    await pump(tester, width: 1000);
    await tester.pump();
    final top = tester.getTopLeft(find.byType(ResumeCarousel)).dy;
    final arrow = tester.getRect(find.byTooltip('Next page'));
    expect(arrow.center.dy, closeTo(top + kResumeSmall / 2, 1));
  });
}
