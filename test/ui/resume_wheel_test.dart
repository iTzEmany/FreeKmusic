import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/screens/home/resume_wheel.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

// The test font is as wide as it is tall: this wraps on 2 lines at 360 dp, font 1.3.
const _long = 'Long title, two lines';

Future<void> _pump(
  WidgetTester tester, {
  int n = 5,
  bool reduce = true,
  double scale = 1,
  double width = 400,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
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
            titles: [_long, for (var i = 1; i < n; i++) 'Title $i'],
            subtitles: [for (var i = 0; i < n; i++) 'Sub $i'],
            tile: (i, size, t, toCenter) => GestureDetector(
              key: ValueKey('tile-$i'),
              behavior: HitTestBehavior.opaque,
              onTap: toCenter,
              child: SizedBox(width: size, height: size),
            ),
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
  testWidgets('dragging by one tile centers the next item', (tester) async {
    await _pump(tester);
    expect(_title(_long), findsOneWidget);
    await tester.timedDrag(
      find.byKey(const ValueKey('tile-0')),
      const Offset(-90, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(_title('Title 1'), findsOneWidget);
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
    expect(_title('Title 4'), findsOneWidget);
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
}
