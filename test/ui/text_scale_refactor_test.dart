// The screens of the album/Daylist/import/devices refactor at 200 % on 360 dp,
// with the app's own fonts: the test font is far wider and cuts what is whole.
import 'dart:math' show min;

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../test_shots/support/shot_harness.dart' show loadFonts;
import '../support/app_harness.dart';
import '../support/refactor_screens.dart';

/// Data that rows and the collapsed biography cut by design.
const _cutByDesign = ['Another Brick in the Wall, Pt. 1', 'Un brano suggerito', 'Un duo francese'];

void main() {
  setUpAll(loadFonts);

  // Scrolled to the end: no overflow and no text cut short.
  for (final name in refactorScreens) {
    testWidgets('$name: whole page at 200% on 360 dp', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 3);
      await pumpRefactorScreen(tester, h, name, textScale: 2);
      final cut = <String>{};
      void look() {
        expect(tester.takeException(), isNull);
        for (final p in tester.renderObjectList<RenderParagraph>(find.byType(RichText))) {
          final text = p.text.toPlainText();
          // softWrap: false never exceeds its lines: it is painted wider than its box.
          final clipped = p.didExceedMaxLines ||
              (!p.softWrap && p.getMaxIntrinsicWidth(double.infinity) > p.size.width + 0.5);
          if (clipped && !_cutByDesign.any(text.startsWith)) cut.add(text);
        }
      }

      look();
      final vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);
      for (final s in tester.stateList<ScrollableState>(vertical).toList()) {
        for (var i = 0; i < 40 && s.mounted && s.position.extentAfter > 0; i++) {
          s.position.jumpTo(min(s.position.pixels + 300, s.position.maxScrollExtent));
          await tester.pump(const Duration(milliseconds: 100));
          look();
        }
      }
      expect(cut, isEmpty);
      await h.dispose(tester);
    });
  }
}
