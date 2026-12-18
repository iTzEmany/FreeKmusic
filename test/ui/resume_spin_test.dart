import 'package:codecore/data/repositories/home_sections.dart';
import 'package:codecore/providers/resume_providers.dart';
import 'package:codecore/ui/screens/home/resume_rows.dart';
import 'package:codecore/ui/widgets/motion.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/spin_support.dart';

// F-1504: only the middle cover turns, and only when it is the queue that plays.
void main() {
  Future<void> open(
    WidgetTester tester, {
    required bool queue,
    required bool spinCover,
    bool reduce = false,
  }) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    final t = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    final items = [
      ResumeItem(ResumeArea.track, 100, track: t![0], queueIndex: queue ? 0 : null, queueLength: queue ? 4 : null),
      ResumeItem(ResumeArea.track, 90, track: t[1], queueIndex: queue ? 1 : null, queueLength: queue ? 4 : null),
      ResumeItem(ResumeArea.track, 80, track: t[2]),
    ];
    await h.pump(
      tester,
      MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: const SingleChildScrollView(child: ResumeList()),
      ),
      extraOverrides: <Override>[
        resumeItemsProvider.overrideWithValue(items),
        ...spinOverrides(spinCover: spinCover),
      ],
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  Finder spinning() => find.descendant(of: find.byType(SpinWhilePlaying), matching: find.byType(RotationTransition));

  testWidgets('the middle of the playing queue turns, side tiles never', (tester) async {
    await open(tester, queue: true, spinCover: true);
    expect(find.byType(SpinWhilePlaying), findsOneWidget);
    expect(spinning(), findsOneWidget);
  });

  testWidgets('stays still with the setting off', (tester) async {
    await open(tester, queue: true, spinCover: false);
    expect(spinning(), findsNothing);
  });

  testWidgets('stays still with reduced motion', (tester) async {
    await open(tester, queue: true, spinCover: true, reduce: true);
    expect(spinning(), findsNothing);
  });

  testWidgets('stays still when the middle is not the playing queue', (tester) async {
    await open(tester, queue: false, spinCover: true);
    expect(find.byType(SpinWhilePlaying), findsNothing);
  });
}
