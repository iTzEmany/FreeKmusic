import 'dart:async';

import 'package:codecore/providers/player_streams.dart' show durationProvider, positionProvider;
import 'package:codecore/ui/screens/home/resume_ring_progress.dart';
import 'package:codecore/ui/widgets/broken_ring_painter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// F-1571: the middle tile that plays follows the position in 1 % steps, with no timer of its own.
void main() {
  late StreamController<Duration> pos;
  setUp(() => pos = StreamController<Duration>());
  // close() of a controller nobody listened to never completes: do not wait for it.
  tearDown(() => pos.close().ignore());

  Future<void> open(WidgetTester tester, {(int, int)? live, double base = 0, bool reduce = false}) =>
      tester.pumpWidget(
        ProviderScope(
          overrides: [
            positionProvider.overrideWith((ref) => pos.stream),
            durationProvider.overrideWith((ref) => Stream.value(const Duration(seconds: 100))),
          ],
          child: MediaQuery(
            data: MediaQueryData(disableAnimations: reduce),
            child: SizedBox(
              width: 100,
              height: 100,
              child: ResumeRingProgress(base: base, live: live, color: Colors.red, track: Colors.grey, rotation: 0),
            ),
          ),
        ),
      );

  BrokenRingPainter painter(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.descendant(of: find.byType(ResumeRingProgress), matching: find.byType(CustomPaint)))
      .map((c) => c.painter)
      .whereType<BrokenRingPainter>()
      .single;

  Future<void> at(WidgetTester tester, int ms) async {
    pos.add(Duration(milliseconds: ms));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('the ring walks 0 -> 0.5 -> 1 in 1 % steps, at most 100 distinct paints', (tester) async {
    await open(tester, live: (0, 1));
    await tester.pump();
    final seen = <double>{};
    for (var ms = 0; ms <= 100000; ms += 200) {
      await at(tester, ms);
      seen.add(painter(tester).progress);
      if (ms == 50000) expect(painter(tester).progress, closeTo(.5, 1e-9));
    }
    expect(painter(tester).progress, 1.0);
    expect(seen.length, lessThanOrEqualTo(101));
  });

  testWidgets('index of the queue is the floor: 3rd of 10 at half track = 0.25', (tester) async {
    await open(tester, live: (2, 10));
    await at(tester, 50000);
    expect(painter(tester).progress, closeTo(.25, 1e-9));
  });

  testWidgets('a tile that does not play never rebuilds on the position', (tester) async {
    await open(tester, base: .4);
    final before = painter(tester);
    await at(tester, 50000);
    expect(identical(painter(tester), before), isTrue);
    expect(before.progress, .4);
  });

  testWidgets('with animations disabled it still updates; no timer is left', (tester) async {
    await open(tester, live: (0, 1), reduce: true);
    await at(tester, 30000);
    expect(painter(tester).progress, closeTo(.3, 1e-9));
    await tester.pumpWidget(const SizedBox());
    expect(tester.binding.transientCallbackCount, 0);
  });
}
