import 'dart:async';

import 'package:codecore/data/backup/user_data.dart' show TrackRef;
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/db/tables.dart' show TombstoneKind;
import 'package:codecore/data/sync/collection_sync.dart';
import 'package:codecore/data/sync/playlist_sync.dart';
import 'package:codecore/providers/continue_providers.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart' show TrustedDevicesNotifier, trustedDevicesProvider;
import 'package:codecore/services/share/continue_routes.dart';
import 'package:codecore/services/share/discovery.dart';
import 'package:codecore/services/share/sync_client.dart' show SyncError, SyncException;
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:codecore/ui/screens/devices/devices_sheet.dart';
import 'package:codecore/ui/screens/devices/peer_card.dart';
import 'package:codecore/ui/screens/share/sync_preview_dialog.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

const _pc = Peer(id: 'p', name: 'Pc', host: '10.0.0.2', port: 1, tlsPort: 2, platform: 'linux');
const _tel = Peer(id: 'q', name: 'Telefono', host: '10.0.0.3', port: 1, tlsPort: 2, platform: 'android');

class _Hub extends ShareHubNotifier {
  _Hub(this.peers, {this.plan});
  final List<Peer> peers;
  final SyncPlan? plan;
  final log = <String>[];
  Completer<void>? sendGate, planGate;
  bool askFails = false;
  @override
  ShareHubState build() => ShareHubState(active: true, peers: peers);
  void move(List<Peer> p) => state = ShareHubState(active: true, peers: p);
  @override
  Future<void> enter() async {}
  @override
  Future<void> leave() async {}
  @override
  Future<SendOutcome> sendOffer(Peer peer, List<Track> tracks, {String? playlistName}) async {
    log.add('send:${peer.id}@${peer.host}');
    await sendGate?.future;
    return const SendOutcome(SendStatus.sent, total: 1, sent: 1);
  }

  @override
  Future<SyncPlan> planPlaylistSync(TrustedDevice device) async {
    log.add('plan:${device.id}');
    await planGate?.future;
    return plan!;
  }

  @override
  Future<int> applyPlaylistSync(SyncPlan p, {bool collections = false}) async {
    log.add('apply');
    return 0;
  }

  @override
  void applySettingsSync(SyncPlan p, Set<String> keys) {}
  @override
  Future<int> askMissingTracks(TrustedDevice device, SyncPlan p) async {
    log.add('ask:${device.id}');
    if (askFails) throw const SyncException(SyncError.unreachable);
    return 1;
  }
}

class _Trusted extends TrustedDevicesNotifier {
  _Trusted(this.list);
  final List<TrustedDevice> list;
  @override
  TrustedDevices build() => TrustedDevices(list);
  void clear() => state = TrustedDevices(const []);
}

TrustedDevice _td(Peer p) => TrustedDevice(id: p.id, name: p.name, fingerprint: 'a1f309bc77d24e10', pairedAt: 1, mine: true);

class _Continue extends ContinueController {
  _Continue(this.initial);
  final ContinueState initial;
  final calls = <String>[];
  bool fails = false;
  @override
  ContinueState build() => initial;
  @override
  Future<void> refresh({bool poll = false}) async {}
  ContinueOutcome _out(String call) {
    calls.add(call);
    return ContinueOutcome(failure: fails ? ContinueFailure.unreachable : null, skipped: 0, peerName: 'Pc');
  }

  @override
  Future<ContinueOutcome> sendTo(String id) async => _out('send:$id');
  @override
  Future<ContinueOutcome> takeFrom(String id) async => _out('take:$id');
}

class _Jam extends JamController {
  _Jam(this.initial);
  final JamUiState initial;
  @override
  JamUiState build() => initial;
}

ContinuePeer _cont(Peer p, {bool reachable = true, bool playing = true}) => ContinuePeer(
    peer: p, capable: true, reachable: reachable, nowPlaying: ContinueNowPlaying(title: 'Song ${p.id}', artist: '', playing: playing));

const _missing = [TrackRef(title: 'x')];

SyncPlan _plan({int playlistsGone = 0, bool missing = false}) => SyncPlan(
      [
        SyncEntry(
          action: SyncAction.add,
          remote: const RemotePlaylist(uuid: 'n', name: 'Nuova', createdAt: 1, updatedAt: 1),
          missing: missing ? _missing : const [],
        ),
      ],
      CollectionPlan(deletes: [
        for (var i = 0; i < playlistsGone; i++) TombstoneData(kind: TombstoneKind.playlist, key: 'u$i', deletedAt: 5),
      ]),
    );

Finder _on(String name, String label) => find.descendant(
    of: find.ancestor(of: find.text(name), matching: find.byType(PeerCard)), matching: find.text(label));

Finder _button(String name, String label) =>
    find.ancestor(of: _on(name, label), matching: find.bySubtype<ButtonStyleButton>());

void main() {
  Future<Harness> open(WidgetTester t, _Hub hub,
      {List<Peer> trusted = const [_pc, _tel], _Continue? cont, JamUiState? jam, List<int>? ids = const [1]}) async {
    t.view.physicalSize = const Size(600, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 2);
    await h.pump(
      t,
      Scaffold(
        body: Builder(builder: (c) => TextButton(onPressed: () => DevicesSheet.show(c, trackIds: ids), child: const Text('open'))),
      ),
      extraOverrides: [
        shareHubProvider.overrideWith(() => hub),
        trustedDevicesProvider.overrideWith(() => _Trusted([for (final p in trusted) _td(p)])),
        continueProvider.overrideWith(() => cont ?? _Continue(const ContinueState())),
        if (jam != null) jamProvider.overrideWith(() => _Jam(jam)),
      ],
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    return h;
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpAndSettle(const Duration(seconds: 10));
    await h.dispose(t);
  }

  /// A spinner never settles.
  Future<void> frames(WidgetTester t) async {
    await t.pump();
    await t.pump(const Duration(seconds: 1));
  }

  Future<void> sendStarted(WidgetTester t, _Hub hub) async {
    await pumpUntil(t, () => hub.log.any((e) => e.startsWith('send:')), reason: 'the offer leaves');
    await t.pump(const Duration(milliseconds: 100));
  }

  testWidgets('a second tap while the offer is leaving sends nothing more, and the button shows the work', (t) async {
    final hub = _Hub(const [_pc])..sendGate = Completer<void>();
    final h = await open(t, hub, trusted: const []);
    await t.tap(_on('Pc', 'Invia'));
    await sendStarted(t, hub);
    expect(find.descendant(of: _button('Pc', 'Invia'), matching: find.byType(CircularProgressIndicator)), findsOneWidget);
    await t.tap(_on('Pc', 'Invia'), warnIfMissed: false);
    await frames(t);
    expect(hub.log, ['send:p@10.0.0.2']);
    hub.sendGate!.complete();
    await close(t, h);
  });

  testWidgets('a hanging sync keeps the other device usable and says it is working', (t) async {
    final hub = _Hub(const [_pc, _tel], plan: _plan())..planGate = Completer<void>();
    final h = await open(t, hub);
    await t.tap(_on('Pc', 'Sincronizza'));
    await frames(t);
    expect(find.descendant(of: _button('Pc', 'Sincronizza'), matching: find.byType(CircularProgressIndicator)), findsOneWidget);
    // One sync at a time (a second plan would be applied over the first): seen, not swallowed.
    expect(t.widget<ButtonStyleButton>(_button('Telefono', 'Sincronizza')).onPressed, isNull);
    await t.tap(_on('Telefono', 'Invia'));
    await sendStarted(t, hub);
    expect(hub.log, ['plan:p', 'send:q@10.0.0.3']);
    hub.planGate!.complete();
    await t.pumpAndSettle(const Duration(seconds: 10));
    await h.dispose(t);
  });

  testWidgets('leaving the send choice leaves the button usable', (t) async {
    final hub = _Hub(const [_pc]);
    final h = await open(t, hub, trusted: const [], ids: null);
    for (var i = 0; i < 2; i++) {
      await t.tap(_on('Pc', 'Invia'));
      await t.pumpAndSettle();
      expect(find.text('Scegli brani'), findsOneWidget);
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
    }
    await close(t, h);
  });

  testWidgets('the address changes while choosing: the offer goes to the new one', (t) async {
    final hub = _Hub(const [_pc]);
    final h = await open(t, hub, trusted: const [], ids: null);
    await t.tap(_on('Pc', 'Invia'));
    await t.pumpAndSettle();
    hub.move(const [Peer(id: 'p', name: 'Pc', host: '10.0.0.77', port: 1, tlsPort: 2, platform: 'linux')]);
    await t.tap(find.text('Tutta la libreria'));
    await sendStarted(t, hub);
    expect(hub.log, ['send:p@10.0.0.77']);
    await close(t, h);
  });

  testWidgets('a device that does not answer is not «pronto» and offers no «Continua»', (t) async {
    final h = await open(t, _Hub(const [_pc, _tel]), cont: _Continue(ContinueState(peers: [_cont(_pc, reachable: false)])));
    expect(find.text('1 dispositivo pronto, 1 non risponde'), findsOneWidget);
    expect(find.textContaining('Acceso, non risponde', findRichText: true), findsOneWidget);
    expect(find.text('Continua là'), findsNothing);
    expect(find.text('Continua qui'), findsNothing);
    await close(t, h);
  });

  testWidgets('playing and paused read differently', (t) async {
    final h = await open(t, _Hub(const [_pc, _tel]),
        cont: _Continue(ContinueState(peers: [_cont(_pc), _cont(_tel, playing: false)])));
    expect(find.textContaining('Sta suonando «Song p»', findRichText: true), findsOneWidget);
    expect(find.textContaining('Acceso, in pausa', findRichText: true), findsOneWidget);
    expect(find.textContaining('Song q', findRichText: true), findsNothing);
    await close(t, h);
  });

  for (final fails in [false, true]) {
    testWidgets('«Continua ${fails ? 'qui' : 'là'}» on the second card: that device, the sheet closes and says how it went', (t) async {
      final cont = _Continue(ContinueState(peers: [_cont(_pc), _cont(_tel)]))..fails = fails;
      final h = await open(t, _Hub(const [_pc, _tel]), cont: cont);
      await t.tap(_on('Telefono', fails ? 'Continua qui' : 'Continua là'));
      await frames(t);
      await frames(t);
      expect(cont.calls, [fails ? 'take:q' : 'send:q']);
      expect(find.byType(DevicesSheet), findsNothing);
      expect(find.text(fails ? 'Pc non è raggiungibile' : 'Continua su Pc: fatto'), findsOneWidget);
      await close(t, h);
    });
  }

  testWidgets('card buttons can be tapped by a screen reader, blocked ones cannot', (t) async {
    final semantics = t.ensureSemantics();
    bool tap(String label) => t.getSemantics(find.bySemanticsLabel(label)).getSemanticsData().hasAction(SemanticsAction.tap);
    final cont = _Continue(ContinueState(peers: [_cont(_pc)]));
    var h = await open(t, _Hub(const [_pc]), cont: cont);
    expect(tap('Invia a Pc'), isTrue);
    expect(tap('Continua su Pc'), isTrue);
    await close(t, h);
    h = await open(t, _Hub(const [_pc]), cont: _Continue(ContinueState(peers: [_cont(_pc)], busy: true)));
    expect(tap('Continua su Pc'), isFalse, reason: 'a handover already runs');
    expect(tap('Continua qui da Pc'), isFalse);
    await close(t, h);
    semantics.dispose();
  });

  testWidgets('a guest in a Jam: no «Invita», no «Entra», no Jam tile', (t) async {
    final h = await open(t, _Hub(const [_pc]), jam: const JamUiState(phase: JamPhase.active, role: JamRole.guest));
    expect(find.text('Invita'), findsNothing);
    expect(find.text('Entra'), findsNothing);
    expect(find.text('Jam'), findsNothing);
    await close(t, h);
  });

  testWidgets('no Jam note without a Jam, no «Associa» for an old app', (t) async {
    const old = Peer(id: 'v', name: 'Vecchio', host: '10.0.0.5', port: 1, platform: 'linux');
    final h = await open(t, _Hub(const [_pc, old]), trusted: const [_pc], cont: _Continue(ContinueState(peers: [_cont(_pc)])));
    expect(find.text('Esci dalla Jam per continuare altrove'), findsNothing);
    expect(find.text('Associa'), findsNothing);
    await close(t, h);
  });

  testWidgets('namesakes: the sync sheet says the address', (t) async {
    const twin = Peer(id: 'r', name: 'Pc', host: '10.0.0.9', port: 1, tlsPort: 2, platform: 'linux');
    final h = await open(t, _Hub(const [_pc, twin], plan: _plan()), trusted: const [_pc, twin]);
    await t.tap(find.text('Sincronizza').last);
    await t.pumpAndSettle();
    expect(find.text('Sincronizza con Pc, 10.0.0.9'), findsOneWidget);
    await t.tapAt(const Offset(5, 5));
    await close(t, h);
  });

  for (final button in ['Applica', 'Chiedi i brani mancanti']) {
    testWidgets('unpaired while the sheet is open: «$button» does nothing and says why', (t) async {
      final hub = _Hub(const [_pc], plan: _plan(missing: true));
      final h = await open(t, hub);
      await t.tap(_on('Pc', 'Sincronizza'));
      await t.pumpAndSettle();
      final c = ProviderScope.containerOf(t.element(find.byType(SyncPreviewSheet)));
      (c.read(trustedDevicesProvider.notifier) as _Trusted).clear();
      await t.pumpAndSettle();
      await t.tap(find.text(button));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(hub.log, ['plan:p']);
      expect(find.text('Il dispositivo non è più associato: non è cambiato niente.'), findsOneWidget);
      await close(t, h);
    });
  }

  testWidgets('applied, but the request for the missing songs failed: both are said', (t) async {
    final hub = _Hub(const [_pc], plan: _plan(missing: true))..askFails = true;
    final h = await open(t, hub);
    await t.tap(_on('Pc', 'Sincronizza'));
    await t.pumpAndSettle();
    await t.tap(find.text('Chiedi i brani mancanti'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(hub.log, ['plan:p', 'apply', 'ask:p']);
    expect(find.text('Sincronizzazione applicata, ma non sono riuscito a chiedere i brani mancanti.'), findsOneWidget);
    await close(t, h);
  });
}
