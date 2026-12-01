import 'dart:async';
import 'dart:io';

import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/backup/user_data.dart';
import 'package:codecore/services/share/continue_routes.dart';
import 'package:codecore/services/share/continue_snapshot.dart';
import 'package:codecore/services/share/device_identity.dart';
import 'package:codecore/services/share/discovery.dart';
import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/services/share/offers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _snap = ContinueSnapshot(
  tracks: [TrackRef(title: 'x', folder: '/m', relPath: 'x.mp3')],
  index: 0,
  positionMs: 5000,
  readAtMs: 1,
  repeat: PlayRepeat.all,
);

void main() {
  late DeviceIdentity idA, idB, idC;
  late OfferNode node;
  late Set<String> mine;
  late bool jam, takeResult;
  late Future<bool> Function(ContinueSnapshot) onTake;
  late List<String> released;
  late Peer peer;

  setUpAll(() async {
    final dir = Directory.systemTemp.createTempSync('continue-ids');
    addTearDown(() => dir.deleteSync(recursive: true));
    Future<DeviceIdentity> make(String n) => DeviceIdentity.loadOrCreate(Directory(p.join(dir.path, n)));
    idA = await make('a');
    idB = await make('b');
    idC = await make('c');
  });

  Future<OfferNode> startNode({bool withContinue = true}) async {
    final n = OfferNode(
      OfferService(deviceId: 'b', deviceName: 'B', allowLoopback: true),
      allowLoopback: true,
      identity: idB,
      secureRoutes: {
        if (withContinue)
          '/continue': buildContinueRouter(
            isMine: mine.contains,
            jamActive: () => jam,
            snapshot: () async => _snap,
            onTake: (s, fp) => onTake(s),
            onRelease: (fp) async => released.add(fp),
          ),
      },
    );
    await n.start();
    peer = Peer(id: 'b', name: 'B', host: '127.0.0.1', port: n.port!, platform: 'linux', tlsPort: n.tlsPort);
    return n;
  }

  setUp(() async {
    mine = {idA.fingerprint};
    jam = false;
    takeResult = true;
    onTake = (s) async => takeResult;
    released = [];
    node = await startNode();
  });
  tearDown(() => node.stop());

  ContinueClient client(DeviceIdentity id) => ContinueClient(LanClient(identity: id));
  Future<ContinueFailure?> failure(Future<Object?> f) async {
    try {
      await f;
      return null;
    } on ContinueException catch (e) {
      return e.failure;
    }
  }

  test('state, take and release work for my device', () async {
    final c = client(idA);
    expect((await c.state(peer, pin: idB.fingerprint))!.title, 'x');
    await c.take(peer, _snap, pin: idB.fingerprint);
    await c.release(peer, pin: idB.fingerprint);
    expect(released, [idA.fingerprint]);
  });

  test('a trusted caller that is not mine, and a stranger, are refused', () async {
    for (final id in [idC]) {
      final c = client(id);
      expect(await failure(c.state(peer)), ContinueFailure.refused);
      expect(await failure(c.take(peer, _snap)), ContinueFailure.refused);
      expect(await failure(c.release(peer)), ContinueFailure.refused);
    }
    expect(released, isEmpty);
  });

  test('a Jam here answers jam to every route', () async {
    jam = true;
    final c = client(idA);
    expect(await failure(c.state(peer)), ContinueFailure.jam);
    expect(await failure(c.take(peer, _snap)), ContinueFailure.jam);
    expect(await failure(c.release(peer)), ContinueFailure.jam);
  });

  test('two takes together: one goes through, the other is busy; later it works again', () async {
    final gate = Completer<bool>();
    onTake = (s) => gate.future;
    final c = client(idA);
    final first = c.take(peer, _snap);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(await failure(c.take(peer, _snap)), ContinueFailure.busy);
    expect(await failure(c.release(peer)), ContinueFailure.busy);
    gate.complete(true);
    await first;
    onTake = (s) async => true;
    await c.take(peer, _snap);
  });

  test('a take that did not start playing is an error, nothing is claimed', () async {
    takeResult = false;
    expect(await failure(client(idA).take(peer, _snap)), ContinueFailure.unreachable);
  });

  test('a bad snapshot body is rejected with 400', () async {
    final r = await LanClient(identity: idA).securePost('127.0.0.1', node.tlsPort!, '/continue/take', {'snapshot': {'tracks': []}});
    expect(r.status, 400);
  });

  test('capable: true with the key, false on a node without it or unreachable; no tls = outdated', () async {
    expect(await client(idA).capable(peer), isTrue);
    final old = await startNode(withContinue: false);
    addTearDown(old.stop);
    expect(await client(idA).capable(peer), isFalse);
    expect(await failure(client(idA).state(peer, pin: idB.fingerprint)), ContinueFailure.outdated); // 404
    await old.stop();
    expect(await client(idA).capable(peer), isFalse);
    final noTls = Peer(id: 'b', name: 'B', host: '127.0.0.1', port: 1, platform: 'linux');
    expect(await failure(client(idA).state(noTls)), ContinueFailure.outdated);
  });
}
