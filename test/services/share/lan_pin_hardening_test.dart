import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:codecore/services/net/http_factory.dart';
import 'package:codecore/services/share/device_identity.dart';
import 'package:codecore/services/share/lan_pin_tls.dart';
import 'package:codecore/services/share/lan_server.dart';
import 'package:dio/dio.dart' hide Response;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';

import '../../support/temp_dir.dart';

/// First connection goes to [first], every later one to [later]: a relay that shows the real certificate once.
class _Relay {
  _Relay(this.first, this.later);
  final int first, later;
  late final ServerSocket _s;
  var _n = 0;
  int get port => _s.port;

  Future<_Relay> start() async {
    _s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    _s.listen((c) async {
      final up = await Socket.connect(InternetAddress.loopbackIPv4, _n++ == 0 ? first : later);
      c.listen(up.add, onDone: up.close, onError: (Object _) => up.destroy());
      up.listen(c.add, onDone: c.close, onError: (Object _) => c.destroy());
    });
    return this;
  }

  Future<void> close() => _s.close();
}

void main() {
  const pin = '123456', fp = 'AA:BB';
  var now = DateTime(2026, 1, 1);
  var who = '1.1.1.1';
  late LanGuard guard;
  late PinSessions s;
  late Handler h;

  Handler build({int maxEntries = 64}) {
    s = PinSessions(pin: pin, fingerprint: fp, now: () => now, random: Random(7), maxEntries: maxEntries);
    return buildShareHandler(entries: [], guard: guard, deviceName: 'x', clientIp: (_) => who, sessions: s, tlsPort: 1, fingerprint: fp);
  }

  setUp(() {
    now = DateTime(2026, 1, 1);
    who = '1.1.1.1';
    guard = LanGuard(pin: pin, now: () => now);
    h = build();
  });

  Future<Response> get(String path, {Map<String, String> headers = const {}}) async => h(Request('GET', Uri.parse('http://x$path'), headers: headers));
  Future<Response> post(Object body) async => h(Request('POST', Uri.parse('http://x/pin/auth'), body: body, headers: {'content-type': 'application/json'}));
  String proofFor(String n) => pinProof(pin, n, fp);

  group('sessions', () {
    test('wrong-length and garbage session tokens are refused (and a right one works)', () {
      final n = s.issueNonce();
      final t = s.login(n, proofFor(n))!;
      expect(s.validToken(t), isTrue);
      for (final bad in ['', 'x', t.substring(1), '${t}0', t.toUpperCase() == t ? 'zz' : t.toUpperCase(), '\u0000' * t.length]) {
        expect(s.validToken(bad), isFalse, reason: bad);
      }
      expect(s.validToken(null), isFalse);
    });

    test('nonce expiry follows the injected clock', () {
      final n = s.issueNonce();
      now = now.add(PinSessions.nonceTtl);
      expect(s.isLive(n), isTrue);
      now = now.add(const Duration(seconds: 1));
      expect(s.isLive(n), isFalse);
      expect(s.login(n, proofFor(n)), isNull);
    });

    test('nonce and token caps evict the oldest', () {
      final small = PinSessions(pin: pin, fingerprint: fp, maxEntries: 3, maxPerIp: 99, random: Random(1));
      final ns = [for (var i = 0; i < 4; i++) small.issueNonce()];
      expect(small.isLive(ns.first), isFalse);
      expect(small.isLive(ns.last), isTrue);
      String mk() {
        final n = small.issueNonce();
        return small.login(n, pinProof(pin, n, fp))!;
      }
      final ts = [for (var i = 0; i < 4; i++) mk()];
      expect(small.validToken(ts.first), isFalse);
      expect(small.validToken(ts.last), isTrue);
    });

    test('one IP cannot evict the nonce of another', () {
      final victim = s.issueNonce('v');
      for (var i = 0; i < 500; i++) {
        s.issueNonce('flood');
      }
      expect(s.isLive(victim), isTrue);
      expect(s.login(victim, proofFor(victim)), isNotNull);
    });
  });

  group('routes', () {
    test('a stale nonce answers 409 and is no PIN failure', () async {
      for (var i = 0; i < 10; i++) {
        expect((await post(jsonEncode({'nonce': 'gone$i', 'proof': 'x'}))).statusCode, 409);
      }
      expect(guard.trackedCount, 0);
      final n = s.issueNonce(who);
      now = now.add(const Duration(seconds: 31));
      expect((await post(jsonEncode({'nonce': n, 'proof': proofFor(n)}))).statusCode, 409);
      expect(guard.trackedCount, 0);
    });

    test('a flood from another IP neither fails a legit login nor blocks the victim', () async {
      who = '1.1.1.1';
      final n = jsonDecode(await (await get('/pin/nonce')).readAsString())['nonce'] as String;
      who = '6.6.6.6';
      for (var i = 0; i < 200; i++) {
        expect((await get('/pin/nonce')).statusCode, 200);
      }
      who = '1.1.1.1';
      expect((await post(jsonEncode({'nonce': n, 'proof': proofFor(n)}))).statusCode, 200);
      expect(guard.isBlocked('1.1.1.1'), isFalse);
    });

    test('a blocked IP gets no nonce', () async {
      for (var i = 0; i < 5; i++) {
        await get('/manifest', headers: {kPinSessionHeader: 'g$i'});
      }
      expect((await get('/pin/nonce')).statusCode, 429);
    });

    test('the HTTPS token path counts failures, and a right token clears them', () async {
      final n = s.issueNonce(who);
      final t = s.login(n, proofFor(n))!;
      for (var i = 0; i < 4; i++) {
        expect((await get('/manifest', headers: {kPinSessionHeader: 'g$i'})).statusCode, 401);
      }
      expect(guard.trackedCount, 1);
      expect((await get('/manifest', headers: {kPinSessionHeader: t})).statusCode, 200);
      expect(guard.trackedCount, 0);
      for (var i = 0; i < 5; i++) {
        await get('/manifest', headers: {kPinSessionHeader: 'g$i'});
      }
      expect((await get('/manifest', headers: {kPinSessionHeader: t})).statusCode, 429);
    });

    test('/pin/auth refuses a body over 4 KB with 413, declared or streamed', () async {
      expect((await post('{"nonce":"${'a' * 5000}"}')).statusCode, 413);
      final streamed = Request('POST', Uri.parse('http://x/pin/auth'), body: Stream.fromIterable([List.filled(3000, 97), List.filled(3000, 97)]));
      expect((await h(streamed)).statusCode, 413);
      expect(guard.trackedCount, 0);
    });
  });

  group('pinned certificate', () {
    final idsDir = tempDirAll('pin-hardening-ids');
    late DeviceIdentity real, other;
    late LanServer server;
    late ShareInfo info;
    late HttpServer evil;
    var evilBodies = <String>[];
    late _Relay relay;

    setUpAll(() async {
      real = await DeviceIdentity.loadOrCreate(Directory(p.join(idsDir().path, 'real')));
      other = await DeviceIdentity.loadOrCreate(Directory(p.join(idsDir().path, 'other')));
    });

    setUp(() async {
      evilBodies = [];
      server = LanServer();
      info = await server.start(entries: [], host: '127.0.0.1', deviceName: 'PC', identity: real);
      final tls = int.parse(jsonDecode(await _plain(info.port, '/hello'))['tlsPort'].toString());
      evil = await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, other.context());
      evil.listen((r) async {
        evilBodies.add(await utf8.decoder.bind(r).join());
        r.response
          ..statusCode = 200
          ..write('{"token":"stolen","nonce":"n"}');
        await r.response.close();
      });
      relay = await _Relay(tls, evil.port).start();
      realTls = tls;
    });
    tearDown(() async {
      await relay.close();
      await evil.close(force: true);
      await server.stop();
    });

    test('a relay that shows the real certificate once and its own after gets no proof', () async {
      await expectLater(
        pinLogin(newDio(), '127.0.0.1', relay.port, info.pin),
        throwsA(isA<PinLoginException>().having((e) => e.error, 'error', PinLoginError.failed)),
      );
      expect(evilBodies.where((b) => b.contains('proof')), isEmpty);
    });

    test('the plain login works, and the session refuses another certificate afterwards', () async {
      final session = await pinLogin(newDio(), '127.0.0.1', realTls, info.pin);
      final d = session.dio(newDio());
      addTearDown(() => d.close(force: true));
      expect((await d.get<Object?>(session.url('/manifest'), options: Options(headers: session.headers))).statusCode, 200);
      final onOther = PinSession('127.0.0.1', evil.port, session.token, session.fingerprint).dio(newDio());
      addTearDown(() => onOther.close(force: true));
      await expectLater(onOther.get<Object?>('https://127.0.0.1:${evil.port}/manifest'), throwsA(isA<DioException>()));
      expect(evilBodies, isEmpty);
    });
  });
}

late int realTls;

Future<String> _plain(int port, String path) async {
  final c = HttpClient();
  final res = await (await c.getUrl(Uri.parse('http://127.0.0.1:$port$path'))).close();
  final body = await res.transform(utf8.decoder).join();
  c.close(force: true);
  return body;
}
