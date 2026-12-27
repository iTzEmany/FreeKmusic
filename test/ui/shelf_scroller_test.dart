import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:codecore/ui/widgets/card_shelf.dart';
import 'package:codecore/ui/widgets/shelf_scroller.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  late ScrollController ctrl;

  Future<Harness> open(WidgetTester t, {double width = 1200}) async {
    t.view.physicalSize = Size(width, 600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t);
    await h.pump(
      t,
      Scaffold(
        body: SizedBox(
          height: 160,
          child: ShelfScroller(
            builder: (_, c) {
              ctrl = c;
              return ListView.builder(
                controller: c,
                scrollDirection: Axis.horizontal,
                itemExtent: 200,
                itemCount: 20,
                itemBuilder: (_, i) => Text('tile $i'),
              );
            },
          ),
        ),
      ),
    );
    await t.pump();
    await t.pump();
    return h;
  }

  Finder arrow(IconData i) => find.byIcon(i);
  const next = Icons.chevron_right_rounded, back = Icons.chevron_left_rounded;

  testWidgets('the arrows show only where there is more, and a click moves the shelf', (t) async {
    final h = await open(t);
    expect(arrow(back), findsNothing, reason: 'at the start');
    expect(arrow(next), findsOneWidget);
    expect(t.getSize(find.ancestor(of: arrow(next), matching: find.byType(IconButton))).shortestSide, greaterThanOrEqualTo(32));
    await t.tap(arrow(next));
    await t.pumpAndSettle();
    expect(ctrl.offset, greaterThan(0));
    expect(arrow(back), findsOneWidget);
    ctrl.jumpTo(ctrl.position.maxScrollExtent);
    await t.pump();
    await t.pump();
    expect(arrow(next), findsNothing, reason: 'at the end');
    await t.tap(arrow(back));
    await t.pumpAndSettle();
    expect(ctrl.offset, lessThan(ctrl.position.maxScrollExtent));
    await h.dispose(t);
  });

  testWidgets('the wheel moves the shelf sideways, in both senses', (t) async {
    final h = await open(t);
    final p = t.getCenter(find.text('tile 1'));
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: p);
    await mouse.moveTo(p);
    await t.sendEventToBinding(PointerScrollEvent(position: p, scrollDelta: const Offset(0, 120)));
    await t.pump();
    expect(ctrl.offset, 120, reason: 'vertical wheel');
    await t.sendEventToBinding(PointerScrollEvent(position: p, scrollDelta: const Offset(60, 0)));
    await t.pump();
    expect(ctrl.offset, 180, reason: 'horizontal wheel');
    await h.dispose(t);
  });

  testWidgets('a pointer of unknown kind (Voice Access) drags the shelf', (t) async {
    final h = await open(t, width: 360);
    await t.drag(find.text('tile 1'), const Offset(-200, 0), kind: PointerDeviceKind.unknown);
    await t.pumpAndSettle();
    expect(ctrl.offset, greaterThan(0));
    await h.dispose(t);
  });

  testWidgets('the mouse drags the shelf', (t) async {
    final h = await open(t);
    await t.drag(find.text('tile 1'), const Offset(-300, 0), kind: PointerDeviceKind.mouse);
    await t.pumpAndSettle();
    expect(ctrl.offset, greaterThan(0));
    await h.dispose(t);
  });

  testWidgets('on a phone there are no arrows', (t) async {
    final h = await open(t, width: 400);
    expect(arrow(next), findsNothing);
    await h.dispose(t);
  });

  testWidgets('a card shelf builds only what shows and grows with the text', (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final heights = <double>[];
    for (final scale in [1.0, 2.0]) {
      final built = <int>{};
      await t.pumpWidget(MaterialApp(
        theme: buildThemeFromColors(CcColors.notte, false),
        home: MediaQuery(
          data: MediaQueryData(size: const Size(360, 800), textScaler: TextScaler.linear(scale)),
          child: Scaffold(
            body: ListView(children: [
              CardShelf(
                title: 'Scaffale',
                itemCount: 50,
                itemBuilder: (_, i) {
                  built.add(i);
                  return ShelfCard(
                    cover: const SizedBox.square(dimension: CcDims.shelfCard),
                    title: 'Un titolo lungo che va su due righe $i',
                    subtitle: '3 da ascoltare',
                    onTap: () {},
                  );
                },
              ),
            ]),
          ),
        ),
      ));
      expect(t.takeException(), isNull, reason: '$scale');
      expect(built.length, lessThan(10), reason: 'lazy');
      heights.add(t.getSize(find.byType(CardShelf)).height);
    }
    expect(heights[1], greaterThan(heights[0]));
  });
}
