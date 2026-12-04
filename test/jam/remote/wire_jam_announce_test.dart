// Wire fixtures of 1.9.0: Bluetooth advert, QR, lobby, lobby code (task 181.1,
// F-116, F-1209). A 1.9.0 Jam must stay joinable: decode the old bytes and
// re-encode them identically.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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

void main() {
  final session = _read('session.json');
  final a = _read('announce.json');
  late JamProtocol host;
  late JamHostSecrets secrets;
  final jamId = _unhex(session['jamId']! as String);
  final hpk = _unhex(session['hpk']! as String);
  final t0 = session['t0']! as int;
  final ak = _unhex(a['ak']! as String);

  setUp(() async {
    host = JamProtocol(
      await SodiumJamCrypto.create(random: _fixedRandom(session['hostRandomBase']! as int)),
    );
    secrets = host.newHostSecrets();
  });

  test('the host keys are the 1.9.0 ones', () {
    expect(_hex(secrets.jamId), session['jamId']);
    expect(_hex(secrets.hpk), session['hpk']);
    expect(_hex(host.token(secrets, t0)), session['token']);
  });

  test('advert: 26 bytes decode and are written again byte for byte', () {
    final bytes = _unhex(a['advert']! as String);
    expect(bytes.length, 26);
    final d = host.decodeAdvert(bytes)!;
    expect(_hex(d.jamId), session['jamId']);
    expect(_hex(d.token), session['token']);
    expect(_hex(d.fingerprint), a['fingerprint']);
    expect(_hex(d.friendLabel), a['friendLabel']);
    expect(d.broker, a['broker']);
    expect(host.encodeAdvert(d), bytes);
    expect(host.advertAt(secrets, t0, ak: ak, broker: a['broker']! as int), bytes);
  });

  test('QR: the text decodes and is written again identically', () {
    final qr = a['qr']! as String;
    final d = host.decodeQr(qr)!;
    expect(_hex(d.jamId), session['jamId']);
    expect(_hex(d.token), session['token']);
    expect(_hex(d.hpk), session['hpk']);
    expect(_hex(d.friendLabel), a['friendLabel']);
    expect(d.brokers.map((b) => (b.host, b.port, b.tls)), [
      ('broker.example.org', 8883, true),
      ('plain.example.net', 1883, false),
    ]);
    expect(host.encodeQr(d), qr);
  });

  test('lobby: the retained message parses against the fingerprint and is rewritten', () {
    final bytes = _unhex(a['lobby']! as String);
    final fp = _unhex(a['fingerprint']! as String);
    expect(host.parseLobby(bytes, fpH: fp), hpk);
    expect(host.lobby(hpk), bytes);
    expect(JamProtocol.lobbyTopic(jamId), a['lobbyTopic']);
    expect(JamProtocol.requestTopic(jamId), a['requestTopic']);
  });

  test('topics of the pair', () async {
    final s = host;
    final g = JamProtocol(
      await SodiumJamCrypto.create(random: _fixedRandom(session['guestRandomBase']! as int)),
    );
    final r = g.buildRequest(
      jamId: jamId,
      hpk: hpk,
      proof: _unhex(session['token']! as String),
      id: session['requestId']! as String,
      name: session['requestName']! as String,
    )!;
    final h = s.openRequest(r.bytes, secrets, hostMs: t0)!;
    expect(h.channel.sendTopic, a['sendTopicHost']);
  });

  test('lobby code: keys, topic and sealed message of 1.9.0', () async {
    final p = JamProtocol(
      await SodiumJamCrypto.create(random: _fixedRandom(a['codeRandomBase']! as int)),
    );
    final code = p.generateCode();
    expect(code, a['code']);
    expect(JamProtocol.formatCode(code), a['codeFormatted']);
    expect(JamProtocol.normalizeCode(a['codeFormatted']! as String), code);
    final k = await p.deriveCode(code);
    expect(_hex(k.topicId), a['codeTopicId']);
    expect(JamProtocol.codeTopic(k.topicId), a['codeTopic']);
    expect(_hex(k.kc.bytes), a['codeKey']);

    final env = _unhex(a['codeEnvelope']! as String);
    final info = p.openCode(env, k.kc, nowMs: t0)!;
    expect(_hex(info.jamId), session['jamId']);
    expect(_hex(info.hpk), session['hpk']);
    expect(info.expMs, a['codeExpMs']);
    expect(info.gone, isFalse);
    expect(info.brokers.map((b) => (b.host, b.port, b.tls)), [
      ('broker.example.org', 8883, true),
      ('plain.example.net', 1883, false),
    ]);
    expect(p.sealCode(k.kc, info), env);
    // expired code is refused
    expect(p.openCode(env, k.kc, nowMs: info.expMs), isNull);
  });
}
