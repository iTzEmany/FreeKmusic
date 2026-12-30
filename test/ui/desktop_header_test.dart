// A1 (D-1546): on wide pages the app bar of a pushed page sits in the content column.
import 'package:codecore/ui/screens/library/all_tracks_screen.dart';
import 'package:codecore/ui/screens/library/albums_screen.dart';
import 'package:codecore/ui/screens/radio/radio_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

void main() {
  Future<Harness> open(WidgetTester t, double width, Widget page) async {
    t.view.physicalSize = Size(width, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 4, radio: true);
    await h.pump(t, page);
    await pumpUntil(t, () => find.byType(CustomScrollView).evaluate().isNotEmpty);
    await t.pump(const Duration(milliseconds: 300));
    return h;
  }

  for (final (name, page, column) in <(String, Widget Function(), double)>[
    ('albums', () => const AlbumsScreen(), 960),
    ('all tracks', () => const AllTracksScreen(), 1104),
    ('radio', () => const RadioScreen(), 960),
  ]) {
    for (final width in [800.0, 1440.0, 1920.0]) {
      testWidgets('$name at $width: the header starts and ends with the content', (t) async {
        final h = await open(t, width, page());
        final left = width > column ? (width - column) / 2 : 0.0;
        final bar = t.getRect(find.byType(AppBar));
        final body = t.getRect(find.byType(CustomScrollView).first);
        expect(body.left, left);
        expect(bar.left, body.left);
        expect(bar.right, body.right);
        await h.dispose(t);
      });
    }
  }

  testWidgets('the selection bar takes the same column', (t) async {
    final h = await open(t, 1440, const AllTracksScreen());
    final bar = t.getRect(find.byType(AppBar));
    await t.longPress(find.text('Song 0'));
    await pumpUntil(t, () => find.byIcon(Icons.close_rounded).evaluate().isNotEmpty);
    await t.pump(const Duration(milliseconds: 300));
    expect(t.getTopLeft(find.byIcon(Icons.close_rounded)).dx, inInclusiveRange(bar.left, bar.left + 16));
    await h.dispose(t);
  });
}
