import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:codecore/services/share/device_identity.dart';
import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/services/share/lan_pin_tls.dart';
import 'package:codecore/services/share/lan_server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../support/temp_dir.dart';

/// Forwards bytes to [target] and keeps a copy of what the client sent: what a sniffer on the plain port would read.
class _Tap {
  _Tap(this.target);
  final int target;
  final seen = BytesBuilder();
  late final ServerSocket _s;
  int get port => _s.port;
  String get text => latin1.decode(seen.toBytes());

  Future<_Tap> start() async {
    _s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    _s.listen((c) async {
      final up = await Socket.connect(InternetAddress.loopbackIPv4, target);
      c.listen((d) {
        seen.add(d);
        up.add(d);
      }, onDone: up.close);
      up.listen(c.add, onDone: c.close);
    });
    return this;
  }

  Future<void> close() => _s.close();
}

void main() {
  final idsDir = tempDirAll('pin-https-ids');
  late DeviceIdentity id;
  setUpAll(() async => id = await DeviceIdentity.loadOrCreate(Directory(p.join(idsDir().path, 'a'))));

  late Directory tmp;
  late List<ShareEntry> entries;
  late LanServer server;
  late ShareInfo info;
  late int tlsPort;

  Future<void> startServer({DeviceIdentity? identity}) async {
    server = LanServer();
    info = await server.start(entries: entries, host: '127.0.0.1', deviceName: 'PC', identity: identity);
    tlsPort = (await LanClient().hello('127.0.0.1', info.port)).tlsPort ?? 0;
  }

  setUp(() {
    tmp = tempDir('pin-https');
    final f = File(p.join(tmp.path, 'one.mp3'))..writeAsBytesSync(List.generate(300, (i) => i % 256));
    entries = [ShareEntry(id: 1, path: f.path, title: 'Song', artist: 'Band', sizeBytes: 300, durationMs: 1000, ext: 'mp3')];
  });
  tearDown(() => server.stop());

  /// A raw HTTPS call that accepts any certificate (a sniffer-relay's view).
  Future<({int status, String body})> raw(String method, String path, {Object? json, Map<String, String> headers = const {}}) async {
    final c = HttpClient()..badCertificateCallback = (_, _, _) => true;
    final req = await c.openUrl(method, Uri.parse('https://127.0.0.1:$tlsPort$path'));
    headers.forEach(req.headers.set);
    if (json != null) {
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(json));
    }
    final res = await req.close();
    final body = await res.transform(utf8.decoder).join();
    c.close(force: true);
    return (status: res.statusCode, body: body);
  }

  test('new client <-> new server: manifest, file and cover over HTTPS, the PIN is on no plain request', () async {
    await startServer(identity: id);
    expect(tlsPort, greaterThan(0));
    final tap = await _Tap(info.port).start();
    addTearDown(tap.close);
    final c = LanClient();
    final hello = await c.hello('127.0.0.1', tap.port); // the plain port is only used to learn about the TLS one
    expect(hello.tlsPort, tlsPort);
    final list = await c.manifest('127.0.0.1', tap.port, info.pin, tlsPort: hello.tlsPort);
    expect(list.single.title, 'Song');
    final out = Directory(p.join(tmp.path, 'out'));
    final done = await c.download('127.0.0.1', tap.port, info.pin, list.single, out).last;
    expect(File(done.path!).lengthSync(), 300);
    expect(await c.downloadCover('127.0.0.1', tap.port, info.pin, 1), isNull); // no cover: 404, still over the session
    expect(tap.text, isNot(contains(info.pin)));
    expect(tap.text.toLowerCase(), isNot(contains('x-pin')));
    expect(tap.text, isNot(contains('/manifest')));
  });

  test('wrong PIN is refused over HTTPS and five failures block the IP, also on the plain port', () async {
    await startServer(identity: id);
    final c = LanClient();
    for (var i = 0; i < 4; i++) {
      await expectLater(c.manifest('127.0.0.1', info.port, '000000', tlsPort: tlsPort),
          throwsA(isA<LanException>().having((e) => e.error, 'error', LanError.wrongPin)));
    }
    // The 5th failure comes over HTTP (a 1.9.0 client): the same guard counts it and blocks both doors.
    expect((await _http(info.port, '/manifest', pin: '000000')), 401);
    await expectLater(c.manifest('127.0.0.1', info.port, info.pin, tlsPort: tlsPort),
        throwsA(isA<LanException>().having((e) => e.error, 'error', LanError.blocked)));
    expect(await _http(info.port, '/manifest', pin: info.pin), 429);
  });

  test('a proof bound to another certificate, or a spent nonce, does not log in', () async {
    await startServer(identity: id);
    final nonce = jsonDecode((await raw('GET', '/pin/nonce')).body)['nonce'] as String;
    // What a relay with its own certificate receives from an honest client: the proof for ITS fingerprint.
    final forRelay = pinProof(info.pin, nonce, 'AA:BB:other-cert');
    expect((await raw('POST', '/pin/auth', json: {'nonce': nonce, 'proof': forRelay})).status, 401);
    // The nonce is spent even by a wrong proof: the right one no longer works with it.
    final right = pinProof(info.pin, nonce, id.fingerprint);
    expect((await raw('POST', '/pin/auth', json: {'nonce': nonce, 'proof': right})).status, 409); // spent: stale, no strike
    // A fresh nonce with the right proof works once, and its proof cannot be replayed.
    final n2 = jsonDecode((await raw('GET', '/pin/nonce')).body)['nonce'] as String;
    final ok = {'nonce': n2, 'proof': pinProof(info.pin, n2, id.fingerprint)};
    expect((await raw('POST', '/pin/auth', json: ok)).status, 200);
    expect((await raw('POST', '/pin/auth', json: ok)).status, 409);
  });

  test('over HTTPS neither the bare PIN header nor a missing token open the manifest', () async {
    await startServer(identity: id);
    expect((await raw('GET', '/manifest')).status, 401);
    expect((await raw('GET', '/manifest', headers: {'x-pin': info.pin})).status, 401);
  });

  test('a 1.9.0 client (plain HTTP with x-pin) still works on a new server', () async {
    await startServer(identity: id);
    expect(await _http(info.port, '/manifest', pin: info.pin), 200);
    expect(await _http(info.port, '/file/1', pin: info.pin), 200);
    expect(await _http(info.port, '/manifest', pin: '000000'), 401);
  });

  test('a new client falls back to plain HTTP when the server has no tlsPort (1.9.0 style)', () async {
    await startServer(); // no identity: no HTTPS, /hello has no tlsPort, like 1.9.0
    expect(tlsPort, 0);
    final c = LanClient();
    final hello = await c.hello('127.0.0.1', info.port);
    expect(hello.tlsPort, isNull);
    final list = await c.manifest('127.0.0.1', info.port, info.pin, tlsPort: hello.tlsPort);
    final done = await c.download('127.0.0.1', info.port, info.pin, list.single, Directory(p.join(tmp.path, 'out'))).last;
    expect(File(done.path!).lengthSync(), 300);
  });
}

Future<int> _http(int port, String path, {String? pin}) async {
  final c = HttpClient();
  final req = await c.getUrl(Uri.parse('http://127.0.0.1:$port$path'));
  if (pin != null) req.headers.set('x-pin', pin);
  final res = await req.close();
  await res.drain<void>();
  c.close(force: true);
  return res.statusCode;
}
