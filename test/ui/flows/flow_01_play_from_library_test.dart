import 'package:codecore/ui/screens/library/all_tracks_screen.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/flow_taps.dart';
import '../../support/wait_until.dart';

/// Flow 1 (F-732): from Home, play a song of the library. Declared today: 3 taps (target 3).
const _declaredTaps = 3;

void main() {
  testWidgets('play from the library takes $_declaredTaps taps', (tester) async {
    phoneView(tester);
    final h = await Harness.create(tester, tracks: 4);
    await h.pump(tester, const AppShell());
    final taps = FlowTaps(tester);
    await taps.tap(find.text('Libreria'), until: find.text('Tutti i brani'));
    await taps.tap(find.text('Tutti i brani'), until: find.byType(AllTracksScreen));
    await taps.tap(find.text('Song 1'), until: find.text('Song 1'));
    await pumpUntil(tester, () => h.handler.currentTrack?.title == 'Song 1', reason: 'Song 1 plays');
    expect(taps.count, _declaredTaps);
    await h.dispose(tester);
  });
}
