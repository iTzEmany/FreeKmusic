import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart' show TrustedDevicesNotifier, trustedDevicesProvider;
import 'package:codecore/services/share/discovery.dart';
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:codecore/ui/screens/devices/devices_sheet.dart';
import 'package:codecore/ui/widgets/track_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

const _peer = Peer(id: 'p', name: 'Pc', host: '10.0.0.2', port: 1, platform: 'linux');

class _Hub extends ShareHubNotifier {
  _Hub({this.active = true, this.peers = const [_peer]});
  final bool active;
  final List<Peer> peers;
  List<Track>? sent;
  @override
  ShareHubState build() => ShareHubState(active: active, peers: peers);
  @override
  Future<void> enter() async {}
  @override
  Future<void> leave() async {}
  @override
  Future<SendOutcome> sendOffer(Peer peer, List<Track> tracks, {String? playlistName}) async {
    sent = tracks;
    return const SendOutcome(SendStatus.sent, total: 1, sent: 1);
  }
}

class _Visible extends SettingsNotifier {
  @override
  AppSettings build() => const AppSettings(receiveFromLan: true);
}

class _Trusted extends TrustedDevicesNotifier {
  @override
  TrustedDevices build() => TrustedDevices([
    const TrustedDevice(id: 'off', name: 'Vecchio Pc', fingerprint: 'fp', pairedAt: 1),
  ]);
}

void main() {
  Future<(Harness, _Hub)> open(WidgetTester t, {_Hub? hub, List<int>? ids, bool trusted = false, bool visible = false, bool settle = true}) async {
    t.view.physicalSize = const Size(600, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 2);
    final hb = hub ?? _Hub();
    await h.pump(
      t,
      Scaffold(
        body: Builder(
          builder: (c) => TextButton(onPressed: () => DevicesSheet.show(c, trackIds: ids), child: const Text('open')),
        ),
      ),
      extraOverrides: [
        shareHubProvider.overrideWith(() => hb),
        if (visible) settingsProvider.overrideWith(_Visible.new),
        if (trusted) trustedDevicesProvider.overrideWith(_Trusted.new),
      ],
    );
    await t.tap(find.text('open'));
    // A spinner never settles.
    if (settle) {
      await t.pumpAndSettle();
    } else {
      await t.pump(const Duration(milliseconds: 500));
    }
    return (h, hb);
  }

  Future<void> sent(WidgetTester t) async {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump(const Duration(milliseconds: 400));
  }

  testWidgets('every action is in the sheet: send, Jam, code, Trasloco, manual connection', (t) async {
    final (h, _) = await open(t);
    expect(find.widgetWithText(FilledButton, 'Invia'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Jam'), findsOneWidget);
    // The section where a Jam starts is named too.
    expect(find.text('Jam'), findsNWidgets(2));
    expect(find.text('Entra con un codice'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Trasloco'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('Trasloco'), findsOneWidget);
    expect(find.text('Collegamento manuale'), findsOneWidget);
    expect(find.text('Condivisione'), findsNothing);
    await t.pumpAndSettle(const Duration(seconds: 10));
    await h.dispose(t);
  });

  testWidgets('send without tracks asks «Tutta la libreria» or «Scegli brani», never an empty selection', (t) async {
    final (h, hub) = await open(t);
    await t.tap(find.widgetWithText(FilledButton, 'Invia'));
    await t.pumpAndSettle();
    expect(find.text('Tutta la libreria'), findsOneWidget);
    expect(find.text('Scegli brani'), findsOneWidget);
    expect(find.textContaining('Selezione'), findsNothing);
    await t.tap(find.text('Tutta la libreria'));
    await sent(t);
    expect(hub.sent!.length, 2);
    await t.pumpAndSettle(const Duration(seconds: 10));
    await h.dispose(t);
  });

  testWidgets('dismissing the choice sends nothing', (t) async {
    final (h, hub) = await open(t);
    await t.tap(find.widgetWithText(FilledButton, 'Invia'));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    expect(hub.sent, isNull);
    await h.dispose(t);
  });

  testWidgets('preselected tracks go straight out, without asking', (t) async {
    final (h, hub) = await open(t, ids: [2]);
    await t.tap(find.widgetWithText(FilledButton, 'Invia'));
    await sent(t);
    expect(find.text('Tutta la libreria'), findsNothing);
    expect(hub.sent!.map((e) => e.id), [2]);
    await t.pumpAndSettle(const Duration(seconds: 10));
    await h.dispose(t);
  });

  testWidgets('no spinner once the service answered; a paired device that is off reads «non raggiungibile»', (t) async {
    final (h, _) = await open(t, hub: _Hub(peers: const []), trusted: true, visible: true);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('Nessun dispositivo trovato'), findsOneWidget);
    expect(find.text('Vecchio Pc'), findsOneWidget);
    expect(find.text('non raggiungibile'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('spinner only while the service is still starting', (t) async {
    final (h, _) = await open(t, hub: _Hub(active: false, peers: const []), visible: true, settle: false);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Ricerca di dispositivi sulla rete…'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('not visible: the sheet offers «Ricevi dalla rete locale» instead of searching', (t) async {
    final (h, _) = await open(t, hub: _Hub(active: false, peers: const []));
    expect(find.text('Ricevi dalla rete locale'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await h.dispose(t);
  });

  testWidgets('track menu «Invia a un dispositivo» opens the sheet with that track', (t) async {
    t.view.physicalSize = const Size(600, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 2);
    final track = (await t.runAsync(() => h.db.select(h.db.tracks).get()))!.first;
    final hub = _Hub();
    await h.pump(
      t,
      Scaffold(
        body: Builder(
          builder: (c) => TextButton(onPressed: () => showTrackActions(c, track), child: const Text('open')),
        ),
      ),
      extraOverrides: [shareHubProvider.overrideWith(() => hub)],
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.text('Invia a un dispositivo'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Invia'));
    await sent(t);
    expect(hub.sent!.map((e) => e.id), [track.id]);
    await t.pumpAndSettle(const Duration(seconds: 10));
    await h.dispose(t);
  });
}
