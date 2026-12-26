import 'package:codecore/services/jam/jam_guest.dart' show JamJoinOutcome;
import 'package:codecore/services/jam/jam_host.dart';
import 'package:codecore/services/jam/remote/broker_entry.dart';
import 'package:codecore/services/jam/remote/jam_beacon.dart';
import 'package:codecore/services/jam/remote/jam_bridge.dart';
import 'package:codecore/services/jam/remote/jam_bridge_host.dart';
import 'package:codecore/services/jam/remote/jam_crypto.dart';
import 'package:codecore/services/jam/remote/jam_invite.dart';
import 'package:codecore/services/jam/remote/jam_protocol.dart';
import 'package:codecore/services/jam/remote/remote_jam_guest.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/wait_until.dart';
import 'fakes.dart';

const _entry = BrokerEntry(host: 'a.net', port: 8883);

/// A broker that keeps no retained message: joining still works (the host repeats).
void main() {
  late JamProtocol protocol;
  late DateTime clock;
  late FakeNet net;
  late JamHost host;
  late JamBridgeHost bh;
  RemoteJamGuest? guest;
  final guestLinks = <FakeMqttLink>[];

  setUp(() async {
    protocol = JamProtocol(await SodiumJamCrypto.create());
    clock = DateTime.fromMillisecondsSinceEpoch(1000000 * 30000 + 5000);
    net = FakeNet([_entry]);
    net[_entry].keepsRetained = false;
    host = JamHost(deviceId: 'host', deviceName: 'Host', now: () => clock);
    bh = JamBridgeHost(
      protocol: protocol,
      host: host,
      bridge: JamBridge(FakeMqttLink(net), [_entry], waits: const [Duration(milliseconds: 5)]),
      now: () => clock,
      stopGrace: Duration.zero,
    )..start();
    guest = null;
    guestLinks.clear();
    await pumpEventQueue();
  });

  tearDown(() async {
    await guest?.dispose();
    await bh.dispose();
    host.dispose();
  });

  Future<void> second() async {
    clock = clock.add(const Duration(seconds: 1));
    guest?.tick();
    bh.tick();
    await pumpEventQueue();
  }

  int published(String topic) => net[_entry].log.where((m) => m.topic == topic).length;

  String lobby() => JamProtocol.lobbyTopic(bh.jamId!);
  Future<String> codeTopic() async =>
      JamProtocol.codeTopic((await protocol.deriveCode(bh.code!.replaceAll('-', ''))).topicId);

  RemoteJamGuest newGuest() => guest = RemoteJamGuest(
    protocol: protocol,
    linkFactory: () {
      final l = FakeMqttLink(net);
      guestLinks.add(l);
      return l;
    },
    brokers: const [_entry],
    now: () => clock,
    leaveGrace: Duration.zero,
    bridgeWaits: const [Duration(milliseconds: 5)],
  );

  /// Seconds go by (at most [limit]) until the guest's request is at the host; then accept it.
  Future<JamJoinOutcome> admit(Future<JamJoinOutcome> f, {int limit = 4}) async {
    for (var i = 0; i < limit && host.requests.isEmpty; i++) {
      await second();
    }
    expect(host.requests, hasLength(1));
    host.accept(host.requests.values.single.id);
    return f;
  }

  test('join by code: the host repeats it, one request even if it arrives twice', () async {
    await bh.startCode();
    final topic = await codeTopic();
    final g = newGuest();
    final f = g.join(JamInvite.fromCode(bh.code!)!, ownDeviceId: 'rem', ownName: 'Name');
    await waitUntil(() => guestLinks.any((l) => l.subscribed.contains(topic)));
    for (var i = 0; i < 2; i++) {
      await second();
    }
    expect(await admit(f), JamJoinOutcome.accepted);
    expect(published(JamProtocol.requestTopic(bh.jamId!)), 1);
  });

  test('an invite without a code (Bluetooth): the guest wakes the lobby', () async {
    final qr = protocol.decodeQr(bh.currentQr()!)!;
    final g = newGuest();
    final f = g.join(
      JamInvite(jamId: qr.jamId, token: qr.token, fingerprint: protocol.fingerprint(qr.hpk), brokers: const [_entry]),
      ownDeviceId: 'rem',
      ownName: 'Name',
    );
    // The host had just said its lobby: the answer to the wake comes a second later.
    await waitUntil(() => published(lobby()) > 1 || guestLinks.any((l) => l.subscribed.contains(lobby())));
    expect(await admit(f), JamJoinOutcome.accepted);
  });

  test('a 1.9.x guest only subscribes: it gets code and lobby within 4 s, and ignores a wake', () async {
    await bh.startCode();
    final topic = await codeTopic();
    final old = FakeMqttLink(net);
    await old.connect(_entry);
    final got = <String>[];
    final lobbies = <Object?>[];
    final fpH = protocol.fingerprint(protocol.decodeQr(bh.currentQr()!)!.hpk);
    final sub = old.messages.listen((m) {
      got.add(m.topic);
      if (m.topic == lobby()) lobbies.add(protocol.parseLobby(m.payload, fpH: fpH));
    });
    old
      ..subscribe(topic)
      ..subscribe(lobby());
    for (var i = 0; i < 4; i++) {
      await second();
    }
    expect(got, containsAll([topic, lobby()]));
    old.publish(lobby(), protocol.lobbyWake());
    await pumpEventQueue();
    expect(lobbies.last, isNull);
    await sub.cancel();
    old.dispose();
  });

  test('repeats: bounded, same expiry, and they end at stopCode, Jam end and dispose', () async {
    for (var i = 0; i < 6; i++) {
      await second();
    }
    expect(published(lobby()), 1, reason: 'no code, no repeats');

    await bh.startCode();
    final topic = await codeTopic();
    final keys = await protocol.deriveCode(bh.code!.replaceAll('-', ''));
    int exp() => protocol.openCode(net[_entry].log.lastWhere((m) => m.topic == topic).bytes, keys.kc, nowMs: 0)!.expMs;
    final first = exp();
    for (var i = 0; i < 10; i++) {
      await second();
    }
    expect(published(topic), inInclusiveRange(5, 6));
    expect(exp(), first);

    bh.stopCode();
    await pumpEventQueue();
    var n = net[_entry].log.length;
    for (var i = 0; i < 6; i++) {
      await second();
    }
    expect(net[_entry].log.length, n);

    await bh.startCode();
    host.open();
    host.endSession();
    await pumpEventQueue();
    n = net[_entry].log.length;
    for (var i = 0; i < 6; i++) {
      await second();
    }
    expect(net[_entry].log.length, n);

    await bh.dispose();
    n = net[_entry].log.length;
    bh.tick();
    expect(net[_entry].log.length, n);
  });

  /// The host of [setUp] replaced by one that announces over [beacon].
  Future<void> announcing(FakeJamBeacon beacon) async {
    await bh.dispose();
    bh = JamBridgeHost(
      protocol: protocol,
      host: host,
      bridge: JamBridge(FakeMqttLink(net), [_entry], waits: const [Duration(milliseconds: 5)]),
      beacon: beacon,
      now: () => clock,
      stopGrace: Duration.zero,
    )..start();
    await pumpEventQueue();
  }

  Future<void> seconds(int n) async {
    for (var i = 0; i < n; i++) {
      await second();
    }
  }

  test('Bluetooth, no code shown: a 1.9.x guest that only subscribes hears the lobby within 5 s', () async {
    await announcing(FakeJamBeacon());
    await bh.startCode();
    bh.stopCode();
    await pumpEventQueue();
    final old = FakeMqttLink(net);
    await old.connect(_entry);
    final got = <String>[];
    final sub = old.messages.listen((m) => got.add(m.topic));
    old.subscribe(lobby());
    await seconds(5);
    expect(got, contains(lobby()));

    final before = published(lobby());
    await seconds(8);
    expect(published(lobby()) - before, 2, reason: 'every 4 s');

    host.open();
    host.endSession();
    await pumpEventQueue();
    final n = published(lobby());
    await seconds(10);
    expect(published(lobby()), n, reason: 'the Jam ended');
    await sub.cancel();
    old.dispose();
  });

  test('beacon that cannot announce: no lobby repeats', () async {
    await announcing(FakeJamBeacon()..caps = const JamBeaconCapabilities(bluetoothOn: false, scan: false, advertise: false));
    final before = published(lobby());
    await seconds(70); // two windows, each tries to announce again
    expect(published(lobby()), before);
  });

  test('the clock moved back while the code is shown: the repeats go on', () async {
    await bh.startCode();
    final topic = await codeTopic();
    clock = clock.subtract(const Duration(minutes: 1));
    final before = published(topic);
    for (var i = 0; i < 4; i++) {
      await second();
    }
    expect(published(topic), greaterThanOrEqualTo(before + 2));
  });

  test('a flood of wakes is answered at most once a second, the last one included', () async {
    final stranger = FakeMqttLink(net);
    await stranger.connect(_entry);
    final before = published(lobby());
    Iterable<Object> answers() => net[_entry].log.where((m) => m.topic == lobby() && m.bytes.length > 2);
    await second();
    await second();
    for (var i = 0; i < 20; i++) {
      stranger.publish(lobby(), protocol.lobbyWake());
    }
    await pumpEventQueue();
    expect(answers().length, before + 1);
    await second(); // the ones that came too soon are served now
    expect(answers().length, before + 2);
    await second();
    expect(answers().length, before + 2);
    stranger.dispose();
  });
}
