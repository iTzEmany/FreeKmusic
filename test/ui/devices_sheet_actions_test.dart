import 'dart:async';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart' show TrustedDevicesNotifier, trustedDevicesProvider;
import 'package:codecore/services/share/discovery.dart';
import 'package:codecore/services/share/offers.dart';
import 'package:codecore/data/sync/playlist_sync.dart';
import 'package:codecore/services/share/sync_client.dart' show SyncError, SyncException;
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:codecore/ui/screens/devices/devices_sheet.dart';
import 'package:codecore/ui/widgets/track_actions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:codecore/providers/continue_providers.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/ui/screens/devices/peer_card.dart';

import '../support/app_harness.dart';
import 'continue_ui_test.dart' show FakeContinue;

const _peer = Peer(id: 'p', name: 'Pc', host: '10.0.0.2', port: 1, platform: 'linux');

class _Hub extends ShareHubNotifier {
  _Hub({this.active = true, this.peers = const [_peer], this.outgoing = const []});
  final bool active;
  final List<Peer> peers;
  final List<OutgoingOffer> outgoing;
  List<Track>? sent;
  final sentTo = <String>[];
  final planned = <String>[];
  final cancelled = <String>[];
  @override
  ShareHubState build() => ShareHubState(active: active, peers: peers, outgoing: outgoing);
  void drop() => state = ShareHubState(active: active);
  @override
  Future<SyncPlan> planPlaylistSync(TrustedDevice device) async {
    planned.add(device.id);
    throw const SyncException(SyncError.unreachable);
  }

  @override
  Future<void> cancelOutgoing(OutgoingOffer offer, Peer? peer) async => cancelled.add(offer.offerId);
  @override
  Future<void> enter() async {}
  @override
  Future<void> leave() async {}
  @override
  Future<SendOutcome> sendOffer(Peer peer, List<Track> tracks, {String? playlistName}) async {
    sent = tracks;
    sentTo.add(peer.id);
    return const SendOutcome(SendStatus.sent, total: 1, sent: 1);
  }
}

class _Visible extends SettingsNotifier {
  @override
  AppSettings build() => const AppSettings(receiveFromLan: true);
}

class _Homonyms extends TrustedDevicesNotifier {
  @override
  TrustedDevices build() => TrustedDevices([
    const TrustedDevice(id: 'a', name: 'Mi A3', fingerprint: 'a1f309bc77d24e10ffee0011', pairedAt: 1700000000000),
    const TrustedDevice(id: 'b', name: 'mi a3', fingerprint: 'b2f309bc77d24e10ffee0011', pairedAt: 1700086400000),
  ]);
}

class _Peer1 extends TrustedDevicesNotifier {
  @override
  TrustedDevices build() => TrustedDevices([
    const TrustedDevice(id: 'p', name: 'Pc', fingerprint: 'fp', pairedAt: 1),
  ]);
}

const _phone = Peer(id: 'q', name: 'Telefono', host: '10.0.0.3', port: 1, tlsPort: 2, platform: 'android');

class _Jam extends JamController {
  _Jam(this.initial);
  final JamUiState initial;
  final requested = <String>[];
  var ended = 0;
  @override
  JamUiState build() => initial;
  @override
  Future<void> request(Peer peer) async => requested.add(peer.id);
  @override
  Future<void> end() async => ended++;
}

class _Trusted extends TrustedDevicesNotifier {
  @override
  TrustedDevices build() => TrustedDevices([
    const TrustedDevice(id: 'off', name: 'Vecchio Pc', fingerprint: 'fp', pairedAt: 1),
  ]);
}

/// The control [label] that belongs to the device [name].
Finder _on(String name, String label) => find.descendant(
  of: find.ancestor(of: find.text(name), matching: find.byType(PeerCard)),
  matching: find.text(label),
);

void main() {
  Future<(Harness, _Hub)> open(WidgetTester t, {_Hub? hub, List<int>? ids, bool trusted = false, bool homonyms = false, bool peerTrusted = false, bool visible = false, bool settle = true, _Jam? jam, FakeContinue? continuing}) async {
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
        if (homonyms) trustedDevicesProvider.overrideWith(_Homonyms.new),
        if (peerTrusted) trustedDevicesProvider.overrideWith(_Peer1.new),
        if (jam != null) jamProvider.overrideWith(() => jam),
        if (continuing != null) continueProvider.overrideWith(() => continuing),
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
    expect(find.text('Invia'), findsOneWidget);
    // On the card and as the title of the section where a Jam starts.
    expect(find.text('Jam'), findsNWidgets(2));
    expect(find.text('Invita'), findsOneWidget);
    expect(find.text('Entra'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Sposta tutto su un altro dispositivo'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('Sposta tutto su un altro dispositivo'), findsOneWidget);
    expect(find.text('Collega a mano'), findsOneWidget);
    expect(find.text('Condivisione'), findsNothing);
    await t.pumpAndSettle(const Duration(seconds: 10));
    await h.dispose(t);
  });

  testWidgets('send without tracks asks «Tutta la libreria» or «Scegli brani», never an empty selection', (t) async {
    final (h, hub) = await open(t);
    await t.tap(find.text('Invia'));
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
    await t.tap(find.text('Invia'));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    expect(hub.sent, isNull);
    await h.dispose(t);
  });

  testWidgets('preselected tracks go straight out, without asking', (t) async {
    final (h, hub) = await open(t, ids: [2]);
    await t.tap(find.text('Invia'));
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
    expect(find.text('Non raggiungibile', findRichText: true), findsNothing);
    expect(find.textContaining('Non raggiungibile', findRichText: true), findsOneWidget);
    expect(find.text('1 non raggiungibile'), findsOneWidget);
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
    expect(find.textContaining('notifica fissa'), findsOneWidget);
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
    await t.tap(find.text('Invia'));
    await sent(t);
    expect(hub.sent!.map((e) => e.id), [track.id]);
    await t.pumpAndSettle(const Duration(seconds: 10));
    await h.dispose(t);
  });

  testWidgets('two paired devices with the same name (any case) that are off the network show different lines', (t) async {
    final (h, _) = await open(t, hub: _Hub(peers: const []), homonyms: true, visible: true);
    final lines = find.textContaining('abbinato il');
    expect(lines, findsNWidgets(2));
    expect({for (final e in lines.evaluate()) (e.widget as Text).data}.length, 2);
    await h.dispose(t);
  });

  testWidgets('«Sincronizza» is on a paired peer only and starts the sync with it', (t) async {
    var (h, hub) = await open(t);
    expect(find.text('Sincronizza'), findsNothing);
    await h.dispose(t);
    (h, hub) = await open(t, peerTrusted: true);
    await t.tap(find.text('Sincronizza'));
    await sent(t);
    expect(hub.planned, ['p']);
    await t.pumpAndSettle(const Duration(seconds: 10));
    await h.dispose(t);
  });

  testWidgets('a sent request that is still open can be cancelled; a finished one cannot', (t) async {
    final open1 = OutgoingOffer(offerId: 'o1', toId: 'p', toName: 'Pc', token: 't', entries: {});
    final done = OutgoingOffer(offerId: 'o2', toId: 'p', toName: 'Pc', token: 't', entries: {})..status = OfferStatus.done;
    final (h, hub) = await open(t, hub: _Hub(outgoing: [open1, done]));
    await t.scrollUntilVisible(find.text('Richieste inviate'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.byTooltip('Annulla'), findsOneWidget);
    await t.tap(find.byTooltip('Annulla'));
    await t.pump();
    expect(hub.cancelled, ['o1']);
    await t.pumpAndSettle(const Duration(seconds: 10));
    await h.dispose(t);
  });

  testWidgets('two devices: send, sync and Jam reach the chosen one', (t) async {
    final jam = _Jam(const JamUiState());
    var (h, hub) = await open(t, hub: _Hub(peers: const [_peer, _phone]), ids: [1], peerTrusted: true);
    expect(_on('Telefono', 'Sincronizza'), findsNothing, reason: 'not paired');
    await t.tap(_on('Telefono', 'Invia'));
    await sent(t);
    expect(hub.sentTo, ['q']);
    await t.pumpAndSettle(const Duration(seconds: 10));
    await h.dispose(t);
    (h, hub) = await open(t, hub: _Hub(peers: const [_phone, _peer]), peerTrusted: true, jam: jam);
    await t.tap(_on('Pc', 'Sincronizza'));
    await sent(t);
    expect(hub.planned, ['p']);
    await t.pumpAndSettle(const Duration(seconds: 10));
    await t.tap(_on('Telefono', 'Jam'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(jam.requested, ['q']);
    await h.dispose(t);
  });

  testWidgets('two devices: «Continua» reaches the chosen one', (t) async {
    final fake = FakeContinue(const ContinueState(peers: [ContinuePeer(peer: _peer, capable: true)]));
    final (h, _) = await open(t, continuing: fake, peerTrusted: true);
    await t.tap(_on('Pc', 'Continua là'));
    await t.pump();
    expect(fake.calls, ['send:p']);
    await t.pumpAndSettle(const Duration(seconds: 10));
    await h.dispose(t);
  });

  for (final role in [JamRole.host, JamRole.guest]) {
    testWidgets('an active Jam can be opened and ${role == JamRole.host ? 'ended' : 'left'} from the sheet', (t) async {
      final jam = _Jam(JamUiState(phase: JamPhase.active, role: role, peerName: 'Cucina'));
      final (h, _) = await open(t, jam: jam, hub: _Hub(peers: const []), visible: true);
      expect(find.text('Apri la Jam'), findsOneWidget);
      await t.tap(find.text(role == JamRole.host ? 'Termina Jam' : 'Esci dalla Jam'));
      await t.pumpAndSettle();
      expect(jam.ended, 1);
      await h.dispose(t);
    });
  }

  testWidgets('a paired device: its card says what it plays and every button names it', (t) async {
    final (h, _) = await open(t, hub: _Hub(peers: const [_peer, _phone]), peerTrusted: true,
        continuing: FakeContinue(ContinueState(peers: [
          const ContinuePeer(peer: _peer, capable: true, nowPlaying: ContinueNowPlaying(title: 'Instant Crush', artist: '', playing: true)),
        ])));
    expect(find.text('1 dispositivo pronto'), findsOneWidget);
    expect(find.textContaining('Sta suonando «Instant Crush»', findRichText: true), findsOneWidget);
    expect(find.text('10.0.0.2'), findsNothing, reason: 'the address only tells namesakes apart');
    for (final spoken in ['Continua qui da Pc', 'Continua su Pc', 'Invia a Pc', 'Sincronizza con Pc', 'Avvia una Jam con Pc',
        'Invia a Telefono', 'Associa Telefono']) {
      expect(find.bySemanticsLabel(spoken), findsOneWidget, reason: spoken);
    }
    expect(find.bySemanticsLabel('Sincronizza con Telefono'), findsNothing);
    expect(t.getTopLeft(find.text('Pc')).dy, lessThan(t.getTopLeft(find.text('Vicini, non associati')).dy));
    await h.dispose(t);
  });

  testWidgets('«Continua là» and «Continua qui» of the card reach that device, not during a Jam', (t) async {
    ContinueState playing() => const ContinueState(peers: [
          ContinuePeer(peer: _peer, capable: true, nowPlaying: ContinueNowPlaying(title: 'x', artist: '', playing: false)),
        ]);
    var fake = FakeContinue(playing());
    var (h, _) = await open(t, continuing: fake, peerTrusted: true, jam: _Jam(const JamUiState(phase: JamPhase.active, role: JamRole.host)));
    expect(find.text('Esci dalla Jam per continuare altrove'), findsOneWidget);
    await t.tap(find.text('Continua là'), warnIfMissed: false);
    await t.tap(find.text('Continua qui'), warnIfMissed: false);
    await t.pump();
    expect(fake.calls, isEmpty);
    await h.dispose(t);
    fake = FakeContinue(playing())..gate = Completer<void>();
    (h, _) = await open(t, continuing: fake, peerTrusted: true);
    await t.tap(find.text('Continua là'));
    await t.pump();
    await t.tap(find.text('Continua là'), warnIfMissed: false);
    await t.tap(find.text('Continua qui'), warnIfMissed: false);
    await t.pump();
    expect(fake.calls, ['send:p']);
    fake.gate!.complete();
    await t.pumpAndSettle(const Duration(seconds: 10));
    await h.dispose(t);
  });

  testWidgets('an older app says so and offers no «Continua»', (t) async {
    final (h, _) = await open(t, peerTrusted: true, continuing: FakeContinue(const ContinueState(peers: [ContinuePeer(peer: _peer)])));
    expect(find.textContaining('Aggiorna l’app per continuare qui', findRichText: true), findsOneWidget);
    expect(find.text('Continua là'), findsNothing);
    expect(find.text('Invia'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('namesakes are told apart by the address, for the eye and the ear', (t) async {
    const twin = Peer(id: 'r', name: 'pc', host: '10.0.0.9', port: 1, platform: 'linux');
    final (h, _) = await open(t, hub: _Hub(peers: const [_peer, twin]));
    expect(find.text('10.0.0.2'), findsOneWidget);
    expect(find.text('10.0.0.9'), findsOneWidget);
    expect(find.bySemanticsLabel('Invia a pc, 10.0.0.9'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('the device goes off while the tracks are chosen: nothing is sent', (t) async {
    final hub = _Hub();
    final (h, _) = await open(t, hub: hub);
    await t.tap(find.text('Invia'));
    await t.pumpAndSettle();
    hub.drop();
    await t.pump();
    await t.tap(find.text('Tutta la libreria'));
    await sent(t);
    expect(hub.sent, isNull);
    await t.pumpAndSettle(const Duration(seconds: 10));
    await h.dispose(t);
  });

  testWidgets('a double tap on «Invia» sends once', (t) async {
    final (h, hub) = await open(t, ids: [1]);
    await t.tap(find.text('Invia'));
    await t.tap(find.text('Invia'), warnIfMissed: false);
    await sent(t);
    expect(hub.sentTo, ['p']);
    await t.pumpAndSettle(const Duration(seconds: 10));
    await h.dispose(t);
  });

  for (final jamming in [false, true]) {
    testWidgets('200 % text on a 360 dp phone: no overflow down to «Collega a mano»${jamming ? ', during a Jam' : ''}', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(360, 700);
      addTearDown(t.view.reset);
      final h = await Harness.create(t);
      await h.pump(
        t,
        const Scaffold(body: DevicesSheet()),
        extraOverrides: [
          shareHubProvider.overrideWith(() => _Hub(peers: const [_peer, _phone])),
          trustedDevicesProvider.overrideWith(_Peer1.new),
          if (jamming) jamProvider.overrideWith(() => _Jam(const JamUiState(phase: JamPhase.active, role: JamRole.host, peerName: 'Telefono di Anna'))),
        ],
      );
      await t.scrollUntilVisible(find.text('Collega a mano'), 200, scrollable: find.byType(Scrollable).first);
      expect(t.takeException(), isNull);
      await h.dispose(t);
    });
  }
}
