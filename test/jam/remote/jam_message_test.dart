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
}
