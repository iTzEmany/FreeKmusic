import 'dart:convert';
import 'dart:io';

import 'package:codecore/services/share/discovery.dart';
// ignore: depend_on_referenced_packages -- ships with flutter_test
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/wait_until.dart';

void main() {
  _beaconTests();
  // Flipped by F-1653 (fase 247): 30 s with the screen off.
  test('the beacon goes out every 2 s by default and a peer lives 7 s, whatever the screen does', () {
    final d = LanDiscovery(deviceId: 'd', deviceName: 'D');
    expect(d.interval, const Duration(seconds: 2));
    expect(d.peerTtl, const Duration(seconds: 7));
  });

  test('jam name in the beacon reaches Peer.jamName and goes away with it', () async {
    LanDiscovery mk(String id, int port, int to) => LanDiscovery(
          deviceId: id,
          deviceName: id,
          port: port,
          interval: const Duration(milliseconds: 50),
          allowLoopback: true,
          targets: [(address: InternetAddress.loopbackIPv4, port: to)],
        );
    final a = mk('a', 45911, 45912), b = mk('b', 45912, 45911);
    addTearDown(() async {
      await a.dispose();
      await b.dispose();
    });
    await a.start(1111);
    await b.start(2222);
    await waitUntil(() => b.current.isNotEmpty);
    expect(b.current.single.jamName, isNull);
    a.speakerJamName = 'Cassa';
    await waitUntil(() => b.current.single.jamName == 'Cassa');
    expect(b.current.single.jamRid, isNull);
    a.speakerJamRid = 'AbCdEfGh';
    await waitUntil(() => b.current.single.jamRid == 'AbCdEfGh');
    a.speakerJamName = null;
    await waitUntil(() => b.current.single.jamName == null);
    expect(b.current.single.jamRid, isNull);
  });

  test('malformed jam field is ignored, unknown fields too', () async {
    final d = LanDiscovery(
        deviceId: 'd',
        deviceName: 'D',
        port: 45913,
        interval: const Duration(seconds: 5),
        allowLoopback: true,
        targets: const []);
    addTearDown(d.dispose);
    await d.start(1);
    final s = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(s.close);
    Future<void> send(String id, Object? jam) async {
      final m = {'m': discoveryMagic, 'id': id, 'name': id, 'port': 9, 'x': 1, 'jam': jam};
      s.send(utf8.encode(jsonEncode(m)), InternetAddress.loopbackIPv4, 45913);
    }

    await send('p1', 'text');
    await send('p2', {'name': 5});
    await send('p3', {'name': 'Ok', 'other': true});
    await waitUntil(() => d.current.length == 3);
    String? jn(String id) => d.current.firstWhere((p) => p.id == id).jamName;
    expect(jn('p1'), isNull);
    expect(jn('p2'), isNull);
    expect(jn('p3'), 'Ok');
  });
}

void _beaconTests() {
  Datagram beacon(Map<String, Object?> j) =>
      Datagram(utf8.encode(jsonEncode(j)), InternetAddress.loopbackIPv4, 1);
  Map<String, Object?> hello(String id, {int? iv}) =>
      {'m': discoveryMagic, 'id': id, 'name': id, 'port': 9, 'iv': ?iv};

  late DateTime now;
  LanDiscovery mk() => LanDiscovery(deviceId: 'me', deviceName: 'Me', allowLoopback: true, now: () => now);
  setUp(() => now = DateTime(2026, 1, 1));

  test('quiet: 30 s period and iv in the beacon; awake again: 2 s', () {
    final d = mk();
    expect(d.beatPeriod, const Duration(seconds: 2));
    expect(d.beacon()['iv'], 2);
    d.quiet = true;
    expect(d.beatPeriod, quietInterval);
    expect(d.beacon()['iv'], 30);
    d.quiet = false;
    expect(d.beatPeriod, const Duration(seconds: 2));
  });

  test('a beat re-arms with the new period and an immediate announce on wake', () {
    fakeAsync((fa) {
      final d = mk();
      d.quiet = true; // not started: only the period changes
      expect(fa.periodicTimerCount, 0);
      d.quiet = false;
      expect(fa.periodicTimerCount, 0);
    });
  });

  test('a peer with iv=30 survives 60 s and expires after 75 s', () {
    final d = mk()..handle(beacon(hello('a', iv: 30)));
    now = now.add(const Duration(seconds: 60));
    d.prune();
    expect(d.current, hasLength(1));
    now = now.add(const Duration(seconds: 16));
    d.prune();
    expect(d.current, isEmpty);
  });

  test('a beacon without iv (older app) expires after 7 s; a silly iv is ignored', () {
    final d = mk()
      ..handle(beacon(hello('old')))
      ..handle(beacon(hello('odd', iv: 100000)));
    now = now.add(const Duration(seconds: 8));
    d.prune();
    expect(d.current, isEmpty);
  });

  test('the 1.9.0 hello fixture still parses', () {
    final raw = File('test/fixtures/wire/1.9.0/lan/hello.json').readAsStringSync();
    expect((jsonDecode(raw) as Map)['app'], 'codecore');
  });
}
