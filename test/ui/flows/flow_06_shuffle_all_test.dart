import 'package:codecore/ui/screens/home/home_screen.dart';
import 'package:codecore/ui/widgets/play_buttons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/flow_taps.dart';
import '../../support/wait_until.dart';

/// Flow 6 (F-732): shuffle the whole library from Home: the shuffle button sets the mode, ▶ starts (2 taps).
/// The 1-tap target needed one PlayActions group on Home (219.5), dropped on 11/12: Home keeps its layout.
const _declaredTaps = 2;

void main() {
  testWidgets('shuffle all from Home takes $_declaredTaps taps', (tester) async {
    phoneView(tester);
    final h = await Harness.create(tester, tracks: 8);
    await h.pump(tester, const HomeScreen());
    final taps = FlowTaps(tester);
    await taps.tap(find.byIcon(Icons.shuffle_rounded), until: find.byType(HomeScreen));
    await taps.tap(find.byType(PlayCircleButton).first, until: find.byType(HomeScreen));
    await pumpUntil(tester, () => h.handler.queueIds.isNotEmpty, reason: 'the library starts');
    expect(h.handler.shuffleEnabled, isTrue);
    expect(taps.count, _declaredTaps);
    await h.dispose(tester);
  });
}
