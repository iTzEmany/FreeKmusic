import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_providers.dart' show lanClientProvider;
import 'package:codecore/services/share/lan_client.dart';
import 'package:dio/dio.dart' show CancelToken;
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
    expect(find.text('Collega a mano'), findsOneWidget);
    expect(find.text('Prendi da un altro dispositivo'), findsOneWidget);
    expect(find.text('Fatti prendere'), findsOneWidget);
    expect(find.text('Indirizzo'), findsOneWidget);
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

  testWidgets('a wide window: the two tasks side by side', (tester) async {
    tester.view.physicalSize = const Size(1100, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    await h.pump(tester, const ShareScreen());
    final take = tester.getTopLeft(find.text('Prendi da un altro dispositivo'));
    final give = tester.getTopLeft(find.text('Fatti prendere'));
    expect(give.dx, greaterThan(take.dx + 300));
    expect(give.dy, take.dy);
    await h.dispose(tester);
  });

  testWidgets('one column to two: the connection and its list stay', (tester) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await h.pump(tester, const ShareScreen(), extraOverrides: [lanClientProvider.overrideWithValue(_Client())]);
    await tester.enterText(find.byType(TextField).first, '10.0.0.1:1');
    await tester.tap(find.text('Connetti'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1100, 900);
    await tester.pumpAndSettle();
    expect(find.text('Connesso a Remote'), findsOneWidget);
    await h.dispose(tester);
  });
}

class _Client extends LanClient {
  @override
  Future<RemoteInfo> hello(String host, int port, {CancelToken? cancel}) async => const RemoteInfo('Remote');
  @override
  Future<List<RemoteTrack>> manifest(String host, int port, String pin, {CancelToken? cancel, int? tlsPort}) async => const [];
}
