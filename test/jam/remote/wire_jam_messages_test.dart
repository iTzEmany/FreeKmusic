// Wire fixtures of 1.9.0: one sealed envelope per JamMsg value (task 181.1,
// F-116, F-1209). Fixtures come from the v1.9.0 code with fixed random
// streams; today's code must open them and seal the same bodies to the same bytes.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/services/jam/remote/jam_crypto.dart';
import 'package:codecore/services/jam/remote/jam_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

const _dir = 'test/fixtures/wire/1.9.0/jam';

String _hex(List<int> b) =>
    b.map((e) => e.toRadixString(16).padLeft(2, '0')).join();
Uint8List _unhex(String s) => Uint8List.fromList([
  for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16),
]);

Uint8List Function(int) _fixedRandom(int base) {
  var c = base;
  return (n) => Uint8List.fromList(List.generate(n, (_) => c++ & 0xff));
}

Map<String, Object?> _read(String name) =>
    jsonDecode(File('$_dir/$name').readAsStringSync()) as Map<String, Object?>;

class _Session {
  _Session(this.host, this.hostChannel, this.guestChannel, this.request);
  final JamProtocol host;
  final JamChannel hostChannel, guestChannel;
  final Uint8List request;

  static Future<_Session> create(Map<String, Object?> s) async {
    final hc = await SodiumJamCrypto.create(
      random: _fixedRandom(s['hostRandomBase']! as int),
    );
    final gc = await SodiumJamCrypto.create(
      random: _fixedRandom(s['guestRandomBase']! as int),
    );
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
    final r = host.openRequest(g.bytes, secrets, hostMs: t0)!;
    return _Session(host, r.channel, g.channel, g.bytes);
  }
}

void main() {
  final session = _read('session.json');
  final names = Directory(_dir)
      .listSync()
      .map((f) => f.uri.pathSegments.last)
      .where((n) => RegExp(r'^\d\d_.*\.json$').hasMatch(n))
      .toList()
    ..sort();
  final messages = [for (final n in names) _read(n)];

  test('every JamMsg value has a fixture', () {
    final types = {for (final m in messages) m['type']! as int};
    expect(types, {...JamMsg.h2g, ...JamMsg.g2h});
  });

  test('the session keys and the request are the 1.9.0 ones', () async {
    final s = await _Session.create(session);
    expect(_hex(s.request), session['request']);
    expect(_hex(s.hostChannel.keys.tp), session['tp']);
    expect(_hex(s.guestChannel.keys.tp), session['tp']);
  });

  for (final m in messages) {
    final name = m['name']! as String;
    final type = m['type']! as int;
    final h2g = m['dir'] == 'h2g';

    test('$name: the envelope of 1.9.0 opens and parses', () async {
      final s = await _Session.create(session);
      final receiver = h2g ? s.guestChannel : s.hostChannel;
      final got = receiver.open(_unhex(m['envelope']! as String));
      expect(got, isNotNull);
      expect(got!.type, type);
      expect(got.body, m['body']);
      if (type == JamMsg.accept || type == JamMsg.state) {
        expect(got.state, isNotNull);
        expect(got.state!.toJson(), (m['body']! as Map)['state']);
      }
      if (type == JamMsg.accept) expect(got.brokers.single.host, 'broker.example.org');
      if (type == JamMsg.cmd) expect(got.command!.type, JamCommandType.play);
    });
  }

  test('sealing the fixture bodies in order gives the 1.9.0 bytes', () async {
    final s = await _Session.create(session);
    for (final m in messages) {
      final sender = m['dir'] == 'h2g' ? s.hostChannel : s.guestChannel;
      final env = sender.seal(m['type']! as int, m['body'])!;
      expect(_hex(env), m['envelope'], reason: m['name'] as String);
      expect(ByteData.sublistView(env).getUint64(2), m['counter']);
    }
  });

  test('a flipped byte of any envelope is refused', () async {
    for (final m in messages) {
      final s = await _Session.create(session);
      final receiver = m['dir'] == 'h2g' ? s.guestChannel : s.hostChannel;
      final b = _unhex(m['envelope']! as String);
      b[b.length - 20] ^= 1;
      expect(receiver.open(b), isNull, reason: m['name'] as String);
    }
  });
}
