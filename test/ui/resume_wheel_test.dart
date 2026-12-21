import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/screens/home/resume_wheel.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

// The test font is as wide as it is tall: this wraps on 2 lines at 360 dp, font 1.3.
const _long = 'Long title, two lines';

/// Last angle given to each tile; cleared by [_pump].
final _angles = <int, double>{};

Future<void> _pump(
  WidgetTester tester, {
  int n = 5,
  List<String>? ids,
  bool reduce = true,
  bool withList = false,
  double scale = 1,
  double width = 400,
}) async {
  _angles.clear();
  ids ??= [for (var i = 0; i < n; i++) 'i$i'];
  final titles = [for (final id in ids) id == 'i0' ? _long : 'Title $id'];
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      // Same as the app theme: no InkSparkle (its shader asset fails to load in tests).
      theme: ThemeData(splashFactory: InkRipple.splashFactory),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(
          disableAnimations: reduce,
          textScaler: TextScaler.linear(scale),
        ),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          child: ResumeWheel(
            ids: ids,
            titles: titles,
            subtitles: [for (final id in ids) 'Sub $id'],
            list: withList
                ? (c, goTo) => Column(
                    key: const ValueKey('list'),
                    children: [
                      for (var i = 0; i < ids!.length; i++)
                        TextButton(
                          key: ValueKey('row-$i'),
                          onPressed: () => goTo(i),
                          child: Text('row ${ids[i]}'),
                        ),
                    ],
                  )
                : null,
            tile: (i, size, t, toCenter, angle) {
              _angles[i] = angle;
              return GestureDetector(
                key: ValueKey('tile-$i'),
                behavior: HitTestBehavior.opaque,
                onTap: toCenter,
                child: SizedBox(width: size, height: size),
              );
            },
            action: (c) => Text('go $c'),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Finder _title(String s) => find.text(s);

void main() {
  testWidgets('each tile gets its own angle on the wheel', (tester) async {
    await _pump(tester);
    expect(_angles, {0: 180, 1: 72, 2: 144, 3: 216, 4: 288});
  });

  testWidgets('dragging by one tile centers the next item', (tester) async {
    await _pump(tester);
    expect(_title(_long), findsOneWidget);
    await tester.timedDrag(
      find.byKey(const ValueKey('tile-0')),
      const Offset(-90, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(_title('Title i1'), findsOneWidget);
    expect(find.text('go 1'), findsOneWidget);
  });

  testWidgets('a fast flick carries the wheel past the nearest item', (tester) async {
    await _pump(tester);
    await tester.timedDrag(
      find.byKey(const ValueKey('tile-0')),
      const Offset(-40, 0),
      const Duration(milliseconds: 40),
    );
    await tester.pumpAndSettle();
    expect(_title('Title i4'), findsOneWidget);
  });

  testWidgets('a vertical drag does not move the wheel', (tester) async {
    await _pump(tester);
    await tester.timedDrag(
      find.byKey(const ValueKey('tile-0')),
      const Offset(0, -90),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(find.text('go 0'), findsOneWidget);
  });

  testWidgets('buttons, arrow keys, side tap and scroll actions turn it', (
    tester,
  ) async {
    final sem = tester.ensureSemantics();
    await _pump(tester);
    expect(find.byTooltip('Next item'), findsOneWidget);
    final box = tester.getSize(find.byTooltip('Next item'));
    expect(box.width, greaterThanOrEqualTo(48));
    await tester.tap(find.byTooltip('Next item'));
    await tester.pumpAndSettle();
    expect(find.text('go 1'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous item'));
    await tester.pumpAndSettle();
    expect(find.text('go 0'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tile-2')));
    await tester.pumpAndSettle();
    expect(find.text('go 2'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('go 2'), findsOneWidget); // nothing has focus yet
    Focus.of(tester.element(find.byKey(const ValueKey('tile-0')))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('go 3'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('go 2'), findsOneWidget);

    tester.semantics.performAction(find.semantics.byLabel(RegExp('5 items')), SemanticsAction.scrollLeft);
    await tester.pumpAndSettle();
    expect(find.text('go 3'), findsOneWidget);
    tester.semantics.performAction(find.semantics.byLabel(RegExp('5 items')), SemanticsAction.scrollRight);
    await tester.pumpAndSettle();
    expect(find.text('go 2'), findsOneWidget);
    sem.dispose();
  });

  testWidgets('two items do not turn: no buttons, no drag', (tester) async {
    await _pump(tester, n: 2);
    expect(find.byTooltip('Next item'), findsNothing);
    await tester.timedDrag(
      find.byKey(const ValueKey('tile-0')),
      const Offset(-90, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(find.text('go 0'), findsOneWidget);
  });

  testWidgets('at 360 dp and font 1.3 the title reads whole on 2 lines', (
    tester,
  ) async {
    await _pump(tester, width: 360, scale: 1.3);
    final p = tester.renderObject<RenderParagraph>(_title(_long));
    expect(p.didExceedMaxLines, isFalse);
    final tops = {
      for (final b in p.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: _long.length),
      ))
        b.top.round(),
    };
    expect(tops.length, 2);
    expect(p.text.style!.fontSize! * 1.3, greaterThanOrEqualTo(12));
  });

  // Animated path (reduce off): the clock is the test's own, no real waits.
  Future<void> drag(WidgetTester tester, double dx, Duration d) async {
    await tester.timedDrag(find.byKey(const ValueKey('tile-0')), Offset(dx, 0), d);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  testWidgets('animated: a drag snaps to the nearest item and a flick goes further', (
    tester,
  ) async {
    await _pump(tester, reduce: false);
    await drag(tester, -100, const Duration(seconds: 2)); // slow: 1.4 items -> 1
    expect(find.text('go 1'), findsOneWidget);
    await drag(tester, -35, const Duration(milliseconds: 50)); // fast flick
    expect(find.text('go 1'), isNot(findsOneWidget));
  });

  testWidgets('a slow release never passes the nearest item', (tester) async {
    await _pump(tester, reduce: false);
    // 1.2 items at ~100 dp/s: it must rest on item 1, not 2.
    await drag(tester, -84, const Duration(milliseconds: 840));
    expect(find.text('go 1'), findsOneWidget);
  });

  testWidgets('wrap-around: past the last item comes the first', (tester) async {
    await _pump(tester);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byTooltip('Next item'));
      await tester.pumpAndSettle();
    }
    expect(find.text('go 0'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous item'));
    await tester.pumpAndSettle();
    expect(find.text('go 4'), findsOneWidget);
  });

  testWidgets('three items turn and every one can come to the middle', (
    tester,
  ) async {
    await _pump(tester, n: 3);
    await tester.tap(find.byKey(const ValueKey('tile-2')));
    await tester.pumpAndSettle();
    expect(find.text('go 2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tile-0')));
    await tester.pumpAndSettle();
    expect(find.text('go 0'), findsOneWidget);
  });

  testWidgets('a shrinking list keeps the item in the middle, or clamps', (
    tester,
  ) async {
    await _pump(tester, ids: ['a', 'b', 'c', 'd', 'e']);
    await tester.tap(find.byTooltip('Previous item')); // wraps to 'e'
    await tester.pumpAndSettle();
    expect(_title('Title e'), findsOneWidget);
    await _pump(tester, ids: ['b', 'e', 'a']); // reordered and shrunk
    await tester.pumpAndSettle();
    expect(_title('Title e'), findsOneWidget);
    expect(find.text('go 1'), findsOneWidget);
    await _pump(tester, ids: ['x', 'y', 'z']); // the centred one is gone
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('go '), findsOneWidget);
  });

  testWidgets('the title changes once the wheel is sent, not while dragging', (
    tester,
  ) async {
    final sem = tester.ensureSemantics();
    await _pump(tester, reduce: false);
    final g = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('tile-0'))));
    for (var i = 0; i < 8; i++) {
      await g.moveBy(const Offset(-30, 0));
      await tester.pump(const Duration(milliseconds: 16));
      expect(_title(_long), findsOneWidget); // 3+ items crossed, no announcement
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(_title(_long), findsNothing);
    final live = tester.getSemantics(find.text('Sub i3').first);
    expect(live.flagsCollection.isLiveRegion, isTrue);
    sem.dispose();
  });

  testWidgets('the scroll actions exist on one node and step by one item', (
    tester,
  ) async {
    final sem = tester.ensureSemantics();
    await _pump(tester);
    await tester.pump(); // build the semantics tree after ensureSemantics
    final nodes = <SemanticsNode>[];
    void walk(SemanticsNode n) {
      final d = n.getSemanticsData();
      if (d.hasAction(SemanticsAction.scrollLeft) ||
          d.hasAction(SemanticsAction.scrollRight)) {
        nodes.add(n);
      }
      n.visitChildren((c) {
        walk(c);
        return true;
      });
    }
    walk(tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
    expect(nodes, hasLength(1));
    tester.binding.renderViews.first.owner!.semanticsOwner!
        .performAction(nodes.single.id, SemanticsAction.scrollLeft);
    await tester.pumpAndSettle();
    expect(find.text('go 1'), findsOneWidget);
    sem.dispose();
  });

  testWidgets('wide: the list sits beside the wheel when there is room', (
    tester,
  ) async {
    await _pump(tester, width: 700, withList: true);
    final list = tester.getTopLeft(find.byKey(const ValueKey('list')));
    expect(list.dx, closeTo(332 + 16, 1)); // wheel column, gap, then the list
    expect(list.dy, lessThan(100));
    await tester.tap(find.byKey(const ValueKey('row-3')));
    await tester.pumpAndSettle();
    expect(find.text('go 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide but narrow: the list goes under the wheel, tiles stay >= 48', (
    tester,
  ) async {
    await _pump(tester, width: 420, withList: true);
    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('list'))).dy,
      greaterThan(tester.getBottomLeft(find.text('go 0')).dy),
    );
    for (var i = 1; i < 5; i++) {
      expect(
        tester.getSize(find.byKey(ValueKey('tile-$i'))).shortestSide,
        greaterThanOrEqualTo(48),
      );
    }
  });
}
