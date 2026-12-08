// Each JamMsg opens as its own JamMessage subclass, with typed fields equal to
// the 1.9.0 fixture body (task 205.2, F-1209).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:codecore/services/jam/remote/jam_crypto.dart';
import 'package:codecore/services/jam/remote/jam_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

const _dir = 'test/fixtures/wire/1.9.0/jam';

Uint8List Function(int) _fixedRandom(int base) {
  var c = base;
  return (n) => Uint8List.fromList(List.generate(n, (_) => c++ & 0xff));
}

Map<String, Object?> _read(String name) =>
    jsonDecode(File('$_dir/$name').readAsStringSync()) as Map<String, Object?>;

Uint8List _unhex(String s) => Uint8List.fromList([
  for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16),
]);

void main() {
  test('every fixture opens as the subclass of its type, typed fields match', () async {
    final s = _read('session.json');
    final hc = await SodiumJamCrypto.create(random: _fixedRandom(s['hostRandomBase']! as int));
    final gc = await SodiumJamCrypto.create(random: _fixedRandom(s['guestRandomBase']! as int));
    final host = JamProtocol(hc), guest = JamProtocol(gc);
    final secrets = host.newHostSecrets();
    final t0 = s['t0']! as int;
    final g = guest.buildRequest(
      jamId: secrets.jamId,
      hpk: secrets.hpk,
      proof: host.token(secrets, t0),
      id: s['requestId']! as String,
      name: s['requestName']! as String,
    )!;
    final hostCh = host.openRequest(g.bytes, secrets, hostMs: t0)!.channel;
    final names = Directory(_dir)
        .listSync()
        .map((f) => f.uri.pathSegments.last)
        .where((n) => RegExp(r'^\d\d_.*\.json$').hasMatch(n))
        .toList()
      ..sort();
    final seen = <Type>{};
    for (final n in names) {
      final m = _read(n);
      final b = m['body']! as Map<String, Object?>;
      final got = (m['dir'] == 'h2g' ? g.channel : hostCh).open(_unhex(m['envelope']! as String))!;
      seen.add(got.runtimeType);
      expect(got.type, m['type'], reason: n);
      switch (got) {
        case JamAcceptMsg():
          expect([got.host, got.name, got.t], [b['host'], b['name'], b['t']]);
          expect(got.ak.length, 32);
        case JamStateMsg():
          expect(got.state.toJson(), b['state']);
        case JamResultMsg():
          expect([got.req, got.v, got.err], [b['req'], b['v'], b['err']]);
        case JamPingMsg():
          expect([got.v, got.t], [b['v'], b['t']]);
        case JamNoMsg():
          expect(got.busy, b['why'] == 'busy');
        case JamByeMsg():
          expect(got.removed, b['why'] == 'removed');
        case JamTimeMsg():
          expect([got.t0, got.t], [b['t0'], b['t']]);
        case JamCmdMsg():
          expect(got.req, b['req']);
        case JamSyncMsg():
          expect(got.v, b['v']);
        case JamFriendMsg():
          expect(got.ak.length, 32);
        case JamGTimeMsg():
          expect(got.t0, b['t0']);
        case JamGPingMsg() || JamLeaveMsg():
          break;
      }
    }
    expect(seen.length, 13);
  });

  group('schema rejects', () {
    late JamProtocol host, guest;
    late SodiumJamCrypto hc, gc;
    late JamGuestRequest g;
    late JamChannel hostCh;
    var ctr = 100;

    setUp(() async {
      final s = _read('session.json');
      hc = await SodiumJamCrypto.create(random: _fixedRandom(s['hostRandomBase']! as int));
      gc = await SodiumJamCrypto.create(random: _fixedRandom(s['guestRandomBase']! as int));
      host = JamProtocol(hc);
      guest = JamProtocol(gc);
      final secrets = host.newHostSecrets();
      final t0 = s['t0']! as int;
      g = guest.buildRequest(
        jamId: secrets.jamId,
        hpk: secrets.hpk,
        proof: host.token(secrets, t0),
        id: s['requestId']! as String,
        name: s['requestName']! as String,
      )!;
      hostCh = host.openRequest(g.bytes, secrets, hostMs: t0)!.channel;
    });

    /// Opens [body] as [type] sent by the `h2g` or `g2h` side, valid AEAD.
    JamMessage? open(int type, bool h2g, Object? body) {
      final key = h2g ? hostCh.keys.kH2g : g.channel.keys.kG2h;
      final c = h2g ? hc : gc;
      final dir = h2g ? 'h2g' : 'g2h';
      final n = ctr++;
      final ctrB = (ByteData(8)..setUint64(0, n)).buffer.asUint8List();
      final plain = Uint8List.fromList([0, ...utf8.encode(jsonEncode(body))]);
      final sealed = c.aeadEncrypt(
        key: key,
        message: c.pad(plain, 256),
        additionalData: Uint8List.fromList([
          ...ascii.encode('ccj1'), 1, type, ...ctrB, ...ascii.encode(dir), //
        ]),
      );
      final env = Uint8List.fromList([1, type, ...ctrB, ...sealed]);
      return (h2g ? g.channel : hostCh).open(env);
    }

    List<(String, int, bool, Map<String, Object?>)> fixtures() => [
      for (final n in (Directory(_dir).listSync().map((f) => f.uri.pathSegments.last).where(
              (n) => RegExp(r'^\d\d_.*\.json$').hasMatch(n)).toList()..sort()))
        (
          n,
          _read(n)['type']! as int,
          _read(n)['dir'] == 'h2g',
          Map<String, Object?>.of(_read(n)['body']! as Map<String, Object?>),
        ),
    ];

    test('every fixture body opens, with typed fields equal to it', () {
      for (final (n, type, h2g, b) in fixtures()) {
        final got = open(type, h2g, b)!;
        switch (got) {
          case JamAcceptMsg():
            expect(b64u(got.ak), b['ak'], reason: n);
          case JamFriendMsg():
            expect(b64u(got.ak), b['ak'], reason: n);
          case JamCmdMsg():
            expect(got.command.toJson(), b['cmd'], reason: n);
            expect(got.req, b['req']);
          default:
            break;
        }
      }
    });

    test('removing or retyping any field of any fixture rejects it', () {
      // G_PING and LEAVE have no required field.
      for (final (n, type, h2g, b) in fixtures().where((f) => f.$2 != JamMsg.gPing && f.$2 != JamMsg.leave)) {
        for (final k in b.keys) {
          expect(open(type, h2g, {...b}..remove(k)), isNull, reason: '$n without $k');
          final other = b[k] is String ? 12345 : 'x';
          expect(open(type, h2g, {...b, k: other}), isNull, reason: '$n $k retyped');
        }
        expect(open(type, h2g, [b]), isNull, reason: '$n not an object');
      }
    });

    test('ak: 31 and 33 bytes and non-base64 are rejected, 32 is not', () {
      for (final (type, extra) in [(JamMsg.accept, 0), (JamMsg.friend, 1)]) {
        final f = fixtures().firstWhere((f) => f.$2 == type);
        Object? with_(Object? ak) => {...f.$4, 'ak': ak};
        expect(open(type, f.$3, with_(b64u(Uint8List(31)))), isNull, reason: 'ak 31 $extra');
        expect(open(type, f.$3, with_(b64u(Uint8List(33)))), isNull, reason: 'ak 33');
        expect(open(type, f.$3, with_('!!!not base64!!!')), isNull, reason: 'ak junk');
        expect(open(type, f.$3, with_(b64u(Uint8List(32)))), isNotNull, reason: 'ak 32');
      }
    });

    test('why other than the two allowed ones, and 1.0 for an int', () {
      for (final type in [JamMsg.no, JamMsg.bye]) {
        expect(open(type, true, {'why': 'x'}), isNull, reason: 'why x $type');
      }
      expect(open(JamMsg.no, true, {'why': 'declined'}), isNotNull);
      expect(open(JamMsg.bye, true, {'why': 'ended'}), isNotNull);
      for (final f in fixtures().where((f) => f.$2 != JamMsg.gPing)) {
        for (final k in f.$4.keys.where((k) => f.$4[k] is int)) {
          expect(open(f.$2, f.$3, {...f.$4, k: 1.0}), isNull, reason: '${f.$1} $k 1.0');
        }
      }
    });

    test('string limits: RESULT req/err, ACCEPT name and host, CMD req', () {
      final acc = fixtures().first.$4;
      expect(open(JamMsg.accept, true, {...acc, 'name': 'n' * 60}), isNotNull);
      expect(open(JamMsg.accept, true, {...acc, 'name': 'n' * 61}), isNull);
      expect(open(JamMsg.accept, true, {...acc, 'host': 'h' * 64}), isNotNull);
      expect(open(JamMsg.accept, true, {...acc, 'host': 'h' * 65}), isNull);
      expect(open(JamMsg.result, true, {'req': '', 'v': 1}), isNull);
      expect(open(JamMsg.result, true, {'req': 'r' * 65, 'v': 1}), isNull);
      expect(open(JamMsg.result, true, {'req': 'r' * 64, 'v': 1}), isNotNull);
      expect(open(JamMsg.result, true, {'req': 'r', 'err': ''}), isNull);
      expect(open(JamMsg.result, true, {'req': 'r', 'err': 'e' * 61}), isNull);
      expect(open(JamMsg.result, true, {'req': 'r', 'err': 'stale'}), isNotNull);
      final cmd = fixtures().firstWhere((f) => f.$2 == JamMsg.cmd).$4;
      expect(open(JamMsg.cmd, false, {...cmd, 'req': ''}), isNull);
      expect(open(JamMsg.cmd, false, {...cmd, 'req': 'r' * 65}), isNull);
    });
  });
}
