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

  testWidgets('the ring walks base -> base + 1/len in 1 % steps, at most 101 distinct paints', (tester) async {
    await open(tester, live: (0, 2), base: .5);
    await tester.pump();
    expect(painter(tester).progress, .5, reason: 'no position yet: the base (index + 1) / length');
    final seen = <double>{};
    for (var ms = 0; ms <= 100000; ms += 200) {
      await at(tester, ms);
      seen.add(painter(tester).progress);
      if (ms == 0) expect(painter(tester).progress, closeTo(.5, 1e-9), reason: 'the first position does not jump back');
      if (ms == 50000) expect(painter(tester).progress, closeTo(.75, 1e-9));
    }
    expect(painter(tester).progress, 1.0);
    expect(seen.length, lessThanOrEqualTo(101));
  });

  testWidgets('3rd of 10: 0.3 at the start of the track, 0.35 at half, floored to the 1 %', (tester) async {
    await open(tester, live: (2, 10), base: .3);
    await at(tester, 0);
    expect(painter(tester).progress, closeTo(.3, 1e-9));
    await at(tester, 50000);
    expect(painter(tester).progress, closeTo(.35, 1e-9));
    await at(tester, 99999); // 99.999 % floors to 99, never rounds up
    expect(painter(tester).progress, closeTo(.399, 1e-9));
  });

  testWidgets('no duration yet, or an empty queue: the ring stays on its base', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          positionProvider.overrideWith((ref) => pos.stream),
          durationProvider.overrideWith((ref) => const Stream<Duration?>.empty()),
        ],
        child: const SizedBox(
          width: 100,
          height: 100,
          child: ResumeRingProgress(base: .3, live: (2, 10), color: Colors.red, track: Colors.grey, rotation: 0),
        ),
      ),
    );
    await at(tester, 50000);
    expect(painter(tester).progress, .3);
    await open(tester, live: (0, 0), base: .2); // length 0: no division
    await at(tester, 50000);
    expect(painter(tester).progress, .2);
  });

  testWidgets('a tile that does not play never rebuilds on the position', (tester) async {
    await open(tester, base: .4);
    final before = painter(tester);
    await at(tester, 50000);
    expect(identical(painter(tester), before), isTrue);
    expect(before.progress, .4);
  });

  testWidgets('with animations disabled it still updates; no timer is left', (tester) async {
    await open(tester, live: (0, 2), base: .5, reduce: true);
    await at(tester, 30000);
    expect(painter(tester).progress, closeTo(.65, 1e-9));
    await tester.pumpWidget(const SizedBox());
    expect(tester.binding.transientCallbackCount, 0);
  });
}
