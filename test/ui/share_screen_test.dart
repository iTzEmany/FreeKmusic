import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/ui/screens/share/share_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('«Collegamento manuale»: only IP and PIN, the receive switch and the own PIN; send lives in Devices', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    await h.pump(tester, const ShareScreen());
    expect(find.text('Collega a mano con indirizzo e PIN'), findsOneWidget);
    expect(find.text('Collegati con IP e PIN'), findsOneWidget);
    expect(find.text('Connetti'), findsOneWidget);
    expect(find.text('PIN'), findsWidgets);
    // Nothing of the old send tab is left.
    expect(find.byType(TabBar), findsNothing);
    expect(find.text('Selezione (0 brani)'), findsNothing);
    expect(find.text('Dispositivi vicini'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('«Ricevi dalla rete locale»: one switch, with the note of the permanent notification, saved as receiveFromLan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    await h.pump(tester, const ShareScreen());
    final row = find.text('Ricevi dalla rete locale');
    await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
    expect(row, findsOneWidget);
    expect(find.textContaining('notifica fissa'), findsOneWidget);
    final c = ProviderScope.containerOf(tester.element(find.byType(ShareScreen)));
    expect(c.read(settingsProvider).receiveFromLan, isFalse);
    await tester.tap(row);
    await tester.pump(const Duration(milliseconds: 500));
    expect(c.read(settingsProvider).receiveFromLan, isTrue);
    await h.dispose(tester);
  });

  testWidgets('«Apri Dispositivi» is there only when the screen can open the sheet', (tester) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    await h.pump(tester, const ShareScreen());
    expect(find.text('Apri Dispositivi'), findsNothing);
    var opened = 0;
    await h.pump(tester, ShareScreen(openDevices: () => opened++));
    await tester.tap(find.text('Apri Dispositivi'));
    expect(opened, 1);
    await h.dispose(tester);
  });
}
