import 'dart:async';

import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/providers/player_streams.dart' show durationProvider, positionProvider;
import 'package:codecore/ui/screens/home/resume_progress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// F-1571: the bar of the item that plays follows the position in 1 % steps, with no timer of its own.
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
          child: MaterialApp(
            theme: buildThemeFromColors(CcColors.notte, false),
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduce),
              child: Center(child: SizedBox(
              width: 100,
              height: 100,
              child: ResumeProgressBar(base: base, live: live),
              )),
            ),
          ),
        ),
      );

  LinearProgressIndicator painter(WidgetTester tester) =>
      tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));

  Future<void> at(WidgetTester tester, int ms) async {
    pos.add(Duration(milliseconds: ms));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('the bar walks base -> base + 1/len in 1 % steps, at most 101 distinct paints', (tester) async {
    await open(tester, live: (0, 2), base: .5);
    await tester.pump();
    expect(painter(tester).value!, .5, reason: 'no position yet: the base (index + 1) / length');
    final seen = <double>{};
    for (var ms = 0; ms <= 100000; ms += 200) {
      await at(tester, ms);
      seen.add(painter(tester).value!);
      if (ms == 0) expect(painter(tester).value!, closeTo(.5, 1e-9), reason: 'the first position does not jump back');
      if (ms == 50000) expect(painter(tester).value!, closeTo(.75, 1e-9));
    }
    expect(painter(tester).value!, 1.0);
    expect(seen.length, lessThanOrEqualTo(101));
  });

  testWidgets('3rd of 10: 0.3 at the start of the track, 0.35 at half, floored to the 1 %', (tester) async {
    await open(tester, live: (2, 10), base: .3);
    await at(tester, 0);
    expect(painter(tester).value!, closeTo(.3, 1e-9));
    await at(tester, 50000);
    expect(painter(tester).value!, closeTo(.35, 1e-9));
    await at(tester, 99999); // 99.999 % floors to 99, never rounds up
    expect(painter(tester).value!, closeTo(.399, 1e-9));
  });

  testWidgets('no duration yet, or an empty queue: the bar stays on its base', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          positionProvider.overrideWith((ref) => pos.stream),
          durationProvider.overrideWith((ref) => const Stream<Duration?>.empty()),
        ],
        child: MaterialApp(
          theme: buildThemeFromColors(CcColors.notte, false),
          home: const Center(
            child: SizedBox(width: 100, child: ResumeProgressBar(base: .3, live: (2, 10))),
          ),
        ),
      ),
    );
    await at(tester, 50000);
    expect(painter(tester).value!, .3);
    await open(tester, live: (0, 0), base: .2); // length 0: no division
    await at(tester, 50000);
    expect(painter(tester).value!, .2);
  });

  testWidgets('an item that does not play never rebuilds on the position', (tester) async {
    await open(tester, base: .4);
    final before = painter(tester);
    await at(tester, 50000);
    expect(identical(painter(tester), before), isTrue);
    expect(before.value, .4);
  });

  testWidgets('with animations disabled it still updates; no timer is left', (tester) async {
    await open(tester, live: (0, 2), base: .5, reduce: true);
    await at(tester, 30000);
    expect(painter(tester).value!, closeTo(.65, 1e-9));
    await tester.pumpWidget(const SizedBox());
    expect(tester.binding.transientCallbackCount, 0);
  });
}
