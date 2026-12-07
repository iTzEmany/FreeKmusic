import 'package:codecore/ui/screens/settings/release_settings_tiles.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/releases_support.dart';

void main() {
  testWidgets('the switches write the options; «Controlla solo su Wi‑Fi» moved to Settings > Network (185.2)', (tester) async {
    tester.view.physicalSize = const Size(500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    final checks = FakeChecks(h.db, h.store);
    await h.pump(tester, const Scaffold(body: ReleaseSettingsTiles()), extraOverrides: [checks.override]);
    expect(find.text('Segui in automatico i più ascoltati'), findsOneWidget);
    expect(find.byKey(const ValueKey('releases-unmetered')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('releases-top-artists')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(h.store.releasesTopArtists, isTrue);
    await h.dispose(tester);
    checks.dispose();
  });
}
