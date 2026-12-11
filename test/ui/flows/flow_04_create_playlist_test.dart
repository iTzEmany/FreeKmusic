import 'package:codecore/ui/screens/playlists/playlist_detail_screen.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/flow_taps.dart';

/// Flow 4 (F-732): create a playlist from the Library: «+», type the name, «Crea». Declared: 3 taps (the typing is not a tap).
const _declaredTaps = 3;

void main() {
  testWidgets('create a playlist takes $_declaredTaps taps', (tester) async {
    phoneView(tester);
    final h = await Harness.create(tester, tracks: 2);
    await h.pump(tester, const AppShell());
    final taps = FlowTaps(tester);
    await taps.tap(find.text('Libreria'), until: find.byTooltip('Nuova playlist'));
    await taps.tap(find.byTooltip('Nuova playlist'), until: find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Mix');
    await tester.pump();
    await taps.tap(find.widgetWithText(FilledButton, 'Crea'), until: find.byType(PlaylistDetailScreen));
    expect((await tester.runAsync(() => h.db.select(h.db.playlists).get()))!.map((p) => p.name), ['Mix']);
    expect(taps.count, _declaredTaps);
    await h.dispose(tester);
  });
}
