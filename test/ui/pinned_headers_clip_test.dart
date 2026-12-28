import 'dart:ui' as ui;

import 'package:codecore/ui/screens/history/history_list.dart' show HistoryDayHeader;
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/widgets/cc_search_field.dart';
import 'package:codecore/ui/widgets/clip_under_pinned.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _behind = Color(0xFF00FF00), _row = Color(0xFFFF0000);

/// Pinned headers over a page backdrop (D-1445): see-through, with nothing left under them.
void main() {
  final boundary = GlobalKey();
  var taps = 0;
  setUp(() => taps = 0);

  Widget rows() => SliverFixedExtentList.builder(
    itemExtent: 50,
    itemCount: 40,
    itemBuilder: (_, _) => GestureDetector(onTap: () => taps++, child: const ColoredBox(color: _row)),
  );

  Future<ScrollController> pump(WidgetTester tester, {required bool backdrop, required List<Widget> slivers}) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(MaterialApp(
      theme: buildThemeFromColors(CcColors.notte, false, pageBackdrop: backdrop),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: RepaintBoundary(
        key: boundary,
        child: ColoredBox(
          color: backdrop ? _behind : CcColors.notte.bg,
          child: Scaffold(body: CustomScrollView(controller: scroll, slivers: slivers)),
        ),
      ),
    ));
    return scroll;
  }

  /// The colour painted at (x, y); x on the left margin, where no header draws anything.
  Future<Color> pixel(WidgetTester tester, double y, {double x = 4}) async => (await tester.runAsync(() async {
    final image = await (boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final i = (y.toInt() * image.width + x.toInt()) * 4;
    image.dispose();
    return Color.fromARGB(data.getUint8(i + 3), data.getUint8(i), data.getUint8(i + 1), data.getUint8(i + 2));
  }))!;

  Widget search() => PageSearchSliver(child: PageSearchBar(controller: TextEditingController(), name: 'x'));

  for (final backdrop in [true, false]) {
    testWidgets('rows under the search bar are clipped and not tappable, backdrop=$backdrop', (tester) async {
      final under = backdrop ? _behind : CcColors.notte.bg;
      final scroll = await pump(tester, backdrop: backdrop, slivers: [search(), ...clipUnderPinned([rows()])]);
      final bar = tester.getSize(find.byType(PageSearchBar)).height;
      scroll.jumpTo(300);
      await tester.pump();
      // No strip behind the field: what shows there is what is behind the page.
      expect(await pixel(tester, 2), under);
      expect(await pixel(tester, bar - 2), under);
      expect(await pixel(tester, bar + 2), _row);
      await tester.tapAt(const Offset(4, 2));
      expect(taps, 0);
      await tester.tapAt(Offset(4, bar + 2));
      expect(taps, 1);
    });
  }

  testWidgets('a day header under the calendar keeps its rows, and the day pushed out, hidden', (tester) async {
    Widget day(String title) => SliverMainAxisGroup(
      slivers: [
        PinnedHeaderSliver(child: HistoryDayHeader(title: title, subtitle: 'sub')),
        SliverClipRect(sliver: SliverFixedExtentList.list(itemExtent: 50, children: [
          for (var i = 0; i < 6; i++) const ColoredBox(color: _row),
        ])),
      ],
    );
    final scroll = await pump(tester, backdrop: true, slivers: [
      const PinnedHeaderSliver(child: SizedBox(height: 100)), // the week strip
      ...clipUnderPinned([day('one'), day('two'), rows()]),
    ]);
    final header = tester.getSize(find.byType(HistoryDayHeader).first).height;
    // At 320 the first day has a few pixels left, so its title is half under the strip.
    for (final offset in [120.0, 320.0]) {
      scroll.jumpTo(offset);
      await tester.pump();
      for (var y = 2.0; y < 100; y += 7) {
        expect(await pixel(tester, y), _behind, reason: 'under the strip at $offset, y $y');
        expect(await pixel(tester, y, x: 30), _behind, reason: 'no title text either at $offset, y $y');
      }
    }
    scroll.jumpTo(120);
    await tester.pump();
    expect(await pixel(tester, 100 + header / 2), _behind, reason: 'rows under the day title');
    expect(await pixel(tester, 100 + header + 4), _row);
    await tester.tapAt(const Offset(4, 50));
    expect(taps, 0);
  });

  testWidgets('a header over the list takes no scroll room and hides what is under it', (tester) async {
    final shown = ValueNotifier(false);
    addTearDown(shown.dispose);
    final scroll = await pump(tester, backdrop: true, slivers: [
      PinnedOverlaySliver(
        child: ValueListenableBuilder(
          valueListenable: shown,
          builder: (_, on, _) => SizedBox(height: on ? 60 : 0),
        ),
      ),
      ...clipUnderPinned([rows()]),
    ]);
    scroll.jumpTo(300);
    await tester.pump();
    expect(await pixel(tester, 30), _row);
    final max = scroll.position.maxScrollExtent;
    shown.value = true;
    await tester.pump();
    expect((scroll.offset, scroll.position.maxScrollExtent), (300.0, max), reason: 'nothing moves');
    expect(await pixel(tester, 30), _behind);
    expect(await pixel(tester, 62), _row);
  });
}
