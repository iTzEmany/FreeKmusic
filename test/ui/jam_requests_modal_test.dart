// A request arriving while a modal covers the page: the real list and Jam controller on a real JamHost.
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/jam_remote_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/services/jam/jam_host.dart';
import 'package:codecore/services/jam/remote/jam_bridge.dart' show JamBridgeStatus;
import 'package:codecore/ui/screens/devices/devices_sheet.dart';
import 'package:codecore/ui/screens/jam/jam_remote_sheets.dart';
import 'package:codecore/ui/screens/jam/jam_request_card.dart';
import 'package:codecore/ui/screens/jam/jam_requests_counter.dart';
import 'package:codecore/ui/screens/jam/jam_requests_notice.dart';
import 'package:codecore/ui/screens/jam/jam_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/jam_requests_fakes.dart';

class _Hub extends ShareHubNotifier {
  _Hub(this.host);
  final JamHost host;
  @override
  ShareHubState build() => const ShareHubState(active: true);
  @override
  JamHost? get jamHost => host;
  @override
  String? get deviceId => 'me';
  @override
  Future<void> enter() async {}
  @override
  Future<void> leave() async {}
  @override
  Future<void> holdJam({bool remote = false}) async {}
  @override
  Future<void> releaseJam({bool remote = false}) async {}
}

class _Bridge extends JamBridgeNotifier {
  @override
  JamBridgeState build() => const JamBridgeState(on: true, status: JamBridgeStatus.up);
  @override
  String? currentQr() => 'CCJ1:test';
  @override
  String? get code => 'ABCD-EFGH';
  @override
  Future<void> startCode() async {}
  @override
  void stopCode() {}
}

/// Accepting starts the Jam.
class _Starts extends FakeRequestList {
  _Starts(super.initial, this.jam);
  final FakeRequestsJam jam;
  @override
  Future<void> accept(JamRequest r) async {
    await super.accept(r);
    jam.state = jamTestHosting();
  }
}

void main() {
  late JamHost host;

  Future<void> settle(WidgetTester t) async {
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
  }

  Future<Harness> pumpPage(WidgetTester t, {FakeRequestsJam? jam, FakeRequestList? list}) async {
    t.view.physicalSize = const Size(500, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    host = JamHost(deviceId: 'me', deviceName: 'PC');
    addTearDown(() => host.dispose());
    final h = await Harness.create(t);
    await h.pump(
      t,
      JamRequestsListener(
        child: Scaffold(
          appBar: AppBar(actions: const [JamRequestsCounter()]),
          body: Builder(
            builder: (c) => Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: () => DevicesSheet.show(c), child: const Text('dispositivi')),
                TextButton(onPressed: () => JamInviteSheet.show(c), child: const Text('invita')),
                TextButton(
                  onPressed: () => showDialog<void>(context: c, builder: (_) => const AlertDialog(content: TextField(autofocus: true))),
                  child: const Text('scrivi'),
                ),
                TextButton(
                  onPressed: () => showDialog<void>(context: c, builder: (_) => const AlertDialog(content: Text('sicuro?'))),
                  child: const Text('conferma'),
                ),
              ],
            ),
          ),
        ),
      ),
      extraOverrides: [
        shareHubProvider.overrideWith(() => _Hub(host)),
        jamBridgeProvider.overrideWith(_Bridge.new),
        if (list != null) ...jamRequestOverrides(list, jam!) else if (jam != null) jamProvider.overrideWith(() => jam),
      ],
    );
    await settle(t);
    return h;
  }

  Future<void> ask(WidgetTester t, String id) async {
    final r = JamRequest(id: id, fromId: id, fromName: id, fromHost: '10.0.0.5', fromPort: 1, token: 'tttttttt', receivedAt: DateTime.now());
    host.requests[id] = r;
    host.forwarded(r); // tells the listeners
    await settle(t);
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.tap(f);
    await settle(t);
  }

  /// Closes whatever is left and lets the expiry timers and the Jam go.
  Future<void> finish(WidgetTester t, Harness h) async {
    for (final r in host.pending) {
      host.decline(r.id);
    }
    await settle(t);
    await h.dispose(t);
  }

  testWidgets('«Dispositivi» open: the requests sheet comes on top by itself, no banner under it', (t) async {
    final h = await pumpPage(t);
    await tap(t, find.text('dispositivi'));
    await ask(t, 'Paolo');
    expect(find.byType(JamRequestCard), findsOneWidget);
    expect(find.byType(MaterialBanner), findsNothing);
    expect(find.bySemanticsLabel('Accetta Paolo'), findsOneWidget);
    await tap(t, find.text('Rifiuta'));
    expect(find.byType(JamRequestCard), findsNothing);
    expect(find.byType(DevicesSheet), findsOneWidget);
    await finish(t, h);
  });

  testWidgets('invite sheet open: on top, several requests in one sheet, the last refusal goes back to the code', (t) async {
    final h = await pumpPage(t);
    await tap(t, find.text('invita'));
    await ask(t, 'Paolo');
    await ask(t, 'Sara');
    expect(find.byType(JamRequestCard), findsNWidgets(2));
    await tap(t, find.text('Rifiuta').first);
    expect(find.byType(JamRequestCard), findsOneWidget);
    await tap(t, find.text('Rifiuta'));
    expect(find.byType(JamRequestCard), findsNothing);
    expect(find.text('ABCD-EFGH'), findsOneWidget);
    await finish(t, h);
  });

  testWidgets('invite sheet open with a Jam already on: on top too', (t) async {
    final h = await pumpPage(t, jam: FakeRequestsJam());
    await tap(t, find.text('invita'));
    (ProviderScope.containerOf(t.element(find.byType(JamInviteSheet))).read(jamProvider.notifier) as FakeRequestsJam).state = jamTestHosting();
    await settle(t);
    await tap(t, find.text('invita')); // the first one closed itself when the Jam started
    await ask(t, 'Paolo');
    expect(find.byType(JamRequestCard), findsOneWidget);
    await finish(t, h);
  });

  for (final (button, what) in [('scrivi', 'a text being typed'), ('conferma', 'a confirmation')]) {
    testWidgets('$what is not disturbed: the banner comes after it closes', (t) async {
      final h = await pumpPage(t);
      await tap(t, find.text(button));
      await ask(t, 'Paolo');
      expect(find.byType(JamRequestCard), findsNothing);
      expect(find.byType(MaterialBanner), findsNothing);
      await t.binding.handlePopRoute();
      await settle(t);
      expect(find.byType(MaterialBanner), findsOneWidget);
      expect(find.byType(JamRequestCard), findsNothing);
      await finish(t, h);
    });
  }

  testWidgets('a sheet opened over the banner takes it away until it closes', (t) async {
    final h = await pumpPage(t);
    await ask(t, 'Paolo');
    expect(find.byType(MaterialBanner), findsOneWidget);
    await tap(t, find.text('dispositivi'));
    expect(find.byType(MaterialBanner), findsNothing);
    expect(find.byType(JamRequestCard), findsNothing, reason: 'not new: the person chose to look elsewhere');
    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.byType(MaterialBanner), findsOneWidget);
    await finish(t, h);
  });

  testWidgets('the banner is closed by its button and the request stays counted', (t) async {
    final h = await pumpPage(t);
    await ask(t, 'Paolo');
    final close = find.byTooltip('Chiudi');
    expect(t.getSize(find.ancestor(of: close, matching: find.byType(IconButton))).shortestSide, greaterThanOrEqualTo(48));
    await tap(t, close);
    expect(find.byType(MaterialBanner), findsNothing);
    expect(find.bySemanticsLabel('1 richiesta d’ingresso'), findsOneWidget);
    await ask(t, 'Sara');
    expect(find.byType(MaterialBanner), findsOneWidget);
    await finish(t, h);
  });

  testWidgets('«Accetta» above the invite sheet opens the Jam and leaves no sheet below', (t) async {
    final jam = FakeRequestsJam();
    final list = _Starts([], jam);
    final h = await pumpPage(t, jam: jam, list: list);
    await tap(t, find.text('invita'));
    list.show([jamTestRequest('Paolo')]);
    await settle(t);
    await tap(t, find.bySemanticsLabel('Accetta Paolo'));
    expect(find.byType(JamScreen), findsOneWidget);
    expect(find.byType(JamInviteSheet, skipOffstage: false), findsNothing);
    expect(find.byType(JamRequestCard, skipOffstage: false), findsNothing);
    await h.dispose(t);
  });
}
