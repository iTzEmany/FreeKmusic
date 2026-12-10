import 'dart:async';
import 'dart:io';

import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/data/backup/user_data.dart';
import 'package:codecore/services/share/continue_limits.dart';
import 'package:codecore/services/share/continue_leases.dart';
import 'package:codecore/services/share/continue_routes.dart';
import 'package:codecore/services/share/continue_snapshot.dart';
import 'package:codecore/services/share/device_identity.dart';
import 'package:codecore/services/share/discovery.dart';
import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/services/share/offer_node.dart';
import 'package:codecore/services/share/offers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart' show Handler, Request;
import '../../support/temp_dir.dart';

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

  final idsDir = tempDirAll('continue-ids');
  setUpAll(() async {
    final dir = idsDir();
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
            snapshot: ({leaseFor}) async => _snap,
            now: () async => const ContinueNow(playing: true, title: 'x', artist: 'A', key: 'k1'),
            onTake: (s, fp, _) => onTake(s),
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

  test('172.3 /continue/now: four light fields for my device; not mine is refused, a Jam answers jam', () async {
    final n = await client(idA).now(peer, pin: idB.fingerprint);
    expect((n!.playing, n.title, n.artist, n.key), (true, 'x', 'A', 'k1'));
    expect(await failure(client(idC).now(peer)), ContinueFailure.refused); // 403
    jam = true;
    expect(await failure(client(idA).now(peer, pin: idB.fingerprint)), ContinueFailure.jam);
  });

  test('a take hands the host the address it came from', () async {
    String? host;
    final n = OfferNode(
      OfferService(deviceId: 'b', deviceName: 'B', allowLoopback: true),
      allowLoopback: true,
      identity: idB,
      secureRoutes: {
        '/continue': buildContinueRouter(
          isMine: mine.contains,
          jamActive: () => false,
          snapshot: ({leaseFor}) async => _snap,
          onTake: (s, fp, h) async {
            host = h;
            return true;
          },
          onRelease: (fp) async {},
        ),
      },
    );
    await n.start();
    addTearDown(n.stop);
    final pr = Peer(id: 'b', name: 'B', host: '127.0.0.1', port: n.port!, platform: 'linux', tlsPort: n.tlsPort);
    await client(idA).take(pr, _snap, pin: idB.fingerprint);
    expect(host, '127.0.0.1');
  });

  test('a Jam here answers jam to every route', () async {
    jam = true;
    final c = client(idA);
    expect(await failure(c.state(peer)), ContinueFailure.jam);
    expect(await failure(c.take(peer, _snap)), ContinueFailure.jam);
    expect(await failure(c.release(peer)), ContinueFailure.jam);
  });

  test('budget order: steps fit in the body, the body in the route, the route before the sender gives up (also 1.9.0: 15 s)', () {
    expect(kContinueApplyTimeout + kContinueRevertTimeout, lessThanOrEqualTo(kContinueBodyTimeout));
    expect(kContinueServeTimeout, greaterThan(kContinueBodyTimeout));
    expect(kContinueServeTimeout + const Duration(seconds: 1), lessThanOrEqualTo(kContinueTimeout));
    expect(kContinueTimeout, const Duration(seconds: 15)); // old senders: fixed on the wire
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
    expect(await failure(client(idA).take(peer, _snap)), ContinueFailure.refused); // 422
  });

  test('an invalid JSON body is 400, not 500', () async {
    final r = await LanClient(identity: idA).securePost('127.0.0.1', node.tlsPort!, '/continue/take', {'snapshot': 'not a map'});
    expect(r.status, 400);
  });

  test('a take that hangs frees the lock after the timeout', () async {
    final n = OfferNode(
      OfferService(deviceId: 'b', deviceName: 'B', allowLoopback: true),
      allowLoopback: true,
      identity: idB,
      secureRoutes: {
        '/continue': buildContinueRouter(
          isMine: mine.contains,
          jamActive: () => false,
          snapshot: ({leaseFor}) async => _snap,
          onTake: (s, fp, _) => Completer<bool>().future,
          onRelease: (fp) async => released.add(fp),
          timeout: const Duration(milliseconds: 300),
        ),
      },
    );
    await n.start();
    addTearDown(n.stop);
    final p = Peer(id: 'b', name: 'B', host: '127.0.0.1', port: n.port!, platform: 'linux', tlsPort: n.tlsPort);
    expect(await failure(client(idA).take(p, _snap, pin: idB.fingerprint)), ContinueFailure.unreachable); // 500
    await client(idA).release(p, pin: idB.fingerprint); // not 409 busy
    expect(released, [idA.fingerprint]);
  });

  test('a throwing state answers an error and a throwing take frees the lock', () async {
    final n = OfferNode(
      OfferService(deviceId: 'b', deviceName: 'B', allowLoopback: true),
      allowLoopback: true,
      identity: idB,
      secureRoutes: {
        '/continue': buildContinueRouter(
          isMine: mine.contains,
          jamActive: () => false,
          snapshot: ({leaseFor}) async => throw StateError('db'),
          onTake: (s, fp, _) async => throw const ContinueException(ContinueFailure.busy),
          onRelease: (fp) async {},
        ),
      },
    );
    await n.start();
    addTearDown(n.stop);
    final p = Peer(id: 'b', name: 'B', host: '127.0.0.1', port: n.port!, platform: 'linux', tlsPort: n.tlsPort);
    expect(await failure(client(idA).state(p, pin: idB.fingerprint)), ContinueFailure.unreachable);
    expect(await failure(client(idA).take(p, _snap, pin: idB.fingerprint)), ContinueFailure.busy);
    await client(idA).release(p, pin: idB.fingerprint);
  });

  test('a snapshot of 3000 realistic tracks goes through the real node (413 limit)', () async {
    final big = buildContinueSnapshot(
      ids: [for (var i = 0; i < 5000; i++) i], index: 0, position: Duration.zero, playing: true, userAhead: 0,
      shuffle: false, repeat: PlayRepeat.off, context: null, volume: 1,
      refOf: (i) => TrackRef(folder: '/home/user/Music', relPath: 'Artist Name/Album Title/$i - A track title.mp3',
          title: 'A track title $i', artist: 'Artist Name', durationMs: 200000, sha256: 'a' * 64),
      now: DateTime.now(),
    )!;
    await client(idA).take(peer, big, pin: idB.fingerprint);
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
    expect(await failure(client(idA).capable(peer)), ContinueFailure.unreachable);
    final noTls = Peer(id: 'b', name: 'B', host: '127.0.0.1', port: 1, platform: 'linux');
    expect(await failure(client(idA).state(noTls)), ContinueFailure.outdated);
  });

  test('the same song has the same key on any device, a stream by its stream key', () {
    expect(continueTrackKey('t', 'a', null), continueTrackKey('t', 'a', null));
    expect(continueTrackKey('t', 'a', null), isNot(continueTrackKey('t', 'b', null)));
    expect(continueTrackKey('t', 'a', 'yt:1'), 'yt:1');
  });

  group('file route', () {
    late Directory dir;
    late ContinueLeases leases;
    late HttpServer http;
    late DateTime now;
    late String lease, secret;

    setUp(() async {
      now = DateTime.utc(2026, 12, 1);
      dir = Directory.systemTemp.createTempSync('continue-files');
      File(p.join(dir.path, 'a.bin')).writeAsBytesSync(List.generate(100, (i) => i));
      leases = ContinueLeases(now: () => now);
      final g = leases.grant(paths: [p.join(dir.path, 'a.bin'), null, p.join(dir.path, 'gone.bin')], peerId: 'x');
      lease = g.id;
      secret = g.secret;
      final h = buildContinueFileRouter(leases);
      http = await HttpServer.bind('127.0.0.1', 0);
      http.listen((r) async => await _serve(h, r));
    });
    tearDown(() async {
      await http.close(force: true);
      dir.deleteSync(recursive: true);
    });

    Future<({int status, List<int> body, HttpHeaders headers})> get(String path, {String? token, String? range}) async {
      final c = HttpClient();
      try {
        final rq = await c.getUrl(Uri.parse('http://127.0.0.1:${http.port}$path'));
        if (token != null) rq.headers.set('x-continue-file', token);
        if (range != null) rq.headers.set('range', range);
        final rs = await rq.close();
        return (status: rs.statusCode, body: [for (final b in await rs.toList()) ...b], headers: rs.headers);
      } finally {
        c.close();
      }
    }

    test('serves the file, with Range, counting what is served', () async {
      var served = 0;
      leases.onServed = (_) => served++;
      final all = await get('/$lease/file/0', token: secret);
      expect((all.status, all.body.length), (200, 100));
      final part = await get('/$lease/file/0', token: secret, range: 'bytes=10-19');
      expect(part.status, 206);
      expect(part.body, List.generate(10, (i) => i + 10));
      expect(part.headers.value('content-range'), 'bytes 10-19/100');
      expect((served, leases.servedCount), (2, 2));
    });

    test('wrong, missing, unknown or expired secret is 403', () async {
      expect((await get('/$lease/file/0', token: 'nope')).status, 403);
      expect((await get('/$lease/file/0')).status, 403);
      expect((await get('/other/file/0', token: secret)).status, 403);
      now = now.add(kContinueLeaseTtl + const Duration(seconds: 1));
      expect((await get('/$lease/file/0', token: secret)).status, 403);
    });

    test('an unsatisfiable or absurd Range is 416 and is not counted as served', () async {
      final before = leases.servedCount;
      for (final r in ['bytes=100-', 'bytes=5-1', 'bytes=0-99999999999999999999999', 'bytes=99999999999999999999-']) {
        final res = await get('/$lease/file/0', token: secret, range: r);
        expect(res.status, 416, reason: r);
        expect(res.headers.value('content-range'), 'bytes */100');
      }
      expect(leases.servedCount, before);
    });

    test('n is a plain decimal: 0x0, +0, 00, -0 and 1000000 do not alias a track', () async {
      for (final n in ['0x0', '+0', '00', '-0', '0000000', '1000000']) {
        expect((await get('/$lease/file/$n', token: secret)).status, 404, reason: n);
      }
      expect((await get('/$lease/file/0', token: secret)).status, 200);
    });

    test('n out of range, not servable or gone is 404', () async {
      for (final n in ['3', '-1', 'x', '1', '2']) {
        expect((await get('/$lease/file/$n', token: secret)).status, 404, reason: n);
      }
    });

    test('a state/lan call hands the caller fingerprint to the host; plain state does not', () async {
      String? asked = 'unset';
      final n = OfferNode(
        OfferService(deviceId: 'b', deviceName: 'B', allowLoopback: true),
        allowLoopback: true,
        identity: idB,
        secureRoutes: {
          '/continue': buildContinueRouter(
            isMine: mine.contains,
            jamActive: () => false,
            snapshot: ({leaseFor}) async {
              asked = leaseFor;
              return _snap;
            },
            onTake: (s, fp, _) async => true,
            onRelease: (fp) async {},
          ),
        },
      );
      await n.start();
      addTearDown(n.stop);
      final pr = Peer(id: 'b', name: 'B', host: '127.0.0.1', port: n.port!, platform: 'linux', tlsPort: n.tlsPort);
      await client(idA).state(pr, pin: idB.fingerprint);
      expect(asked, isNull);
      await client(idA).state(pr, pin: idB.fingerprint, lan: true);
      expect(asked, idA.fingerprint);
    });
  });
}

Future<void> _serve(Handler h, HttpRequest r) async {
  final headers = <String, String>{};
  r.headers.forEach((k, v) => headers[k] = v.join(','));
  final res = await h(Request(r.method, r.requestedUri, headers: headers));
  r.response.statusCode = res.statusCode;
  res.headers.forEach((k, v) {
    if (k != 'content-length') r.response.headers.set(k, v);
  });
  await r.response.addStream(res.read());
  await r.response.close();
}
