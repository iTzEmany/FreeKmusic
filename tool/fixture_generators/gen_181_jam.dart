// Throwaway generator of the 1.9.0 Jam wire fixtures (task 181.1).
// Run: flutter test tool/gen_181_jam.dart   (writes to $GEN_OUT)
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/services/jam/remote/broker_entry.dart';
import 'package:codecore/services/jam/remote/jam_crypto.dart';
import 'package:codecore/services/jam/remote/jam_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

String hex(List<int> b) =>
    b.map((e) => e.toRadixString(16).padLeft(2, '0')).join();

Uint8List Function(int) fixedRandom(int base) {
  var c = base;
  return (n) => Uint8List.fromList(List.generate(n, (_) => c++ & 0xff));
}

JamItem item(int id, String title) => JamItem(
  id: id,
  ownerDeviceId: 'host',
  title: title,
  artist: 'Artist $id',
  album: 'Album',
  ext: 'mp3',
);

void main() {
  test('generate', () async {
    final out = Directory(Platform.environment['GEN_OUT']!)
      ..createSync(recursive: true);
    void w(String name, Object json) => File('${out.path}/$name').writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(json)}\n',
    );
    const t0 = 10 * 30000 + 5000;
    final hc = await SodiumJamCrypto.create(random: fixedRandom(0));
    final gc = await SodiumJamCrypto.create(random: fixedRandom(0x80));
    final host = JamProtocol(hc), guest = JamProtocol(gc);
    final secrets = host.newHostSecrets();
    final g = guest.buildRequest(
      jamId: secrets.jamId,
      hpk: secrets.hpk,
      proof: host.token(secrets, t0),
      id: 'dev-1',
      name: 'Anna',
    )!;
    final r = host.openRequest(g.bytes, secrets, hostMs: t0)!;
    w('session.json', {
      'hostRandomBase': 0,
      'guestRandomBase': 128,
      't0': t0,
      'jamId': hex(secrets.jamId),
      'hpk': hex(secrets.hpk),
      'token': hex(host.token(secrets, t0)),
      'tp': hex(r.channel.keys.tp),
      'request': hex(g.bytes),
      'requestId': 'dev-1',
      'requestName': 'Anna',
    });

    final state = JamState(
      version: 3,
      items: [item(1, 'Song'), item(2, 'Second')],
      currentIndex: 0,
      hostDeviceId: 'host',
      outputDeviceId: 'host',
    ).toJson();
    final big = JamState(
      version: 4,
      items: [for (var i = 1; i <= 120; i++) item(i, 'Long track title number $i')],
      currentIndex: 7,
      hostDeviceId: 'host',
      outputDeviceId: 'host',
    );
    final akB64 = b64u(Uint8List.fromList(List.generate(32, (i) => 0x40 + i)));
    final bodies = <(String, int, Map<String, Object?>)>[
      ('accept', JamMsg.accept, {
        'host': 'host', 'name': 'Host', 'state': state,
        'brokers': JamProtocol.brokersJson([
          const BrokerEntry(host: 'broker.example.org', port: 8883),
        ]),
        'ak': akB64, 't': 1,
      }),
      ('state', JamMsg.state, {'state': state}),
      ('state_compressed', JamMsg.state, {'state': host.fitState(big)!}),
      ('result_ok', JamMsg.result, {'req': 'r1', 'v': 4}),
      ('result_err', JamMsg.result, {'req': 'r2', 'err': 'stale'}),
      ('ping', JamMsg.ping, {'v': 3, 't': 123456}),
      ('no_busy', JamMsg.no, {'why': 'busy'}),
      ('no_declined', JamMsg.no, {'why': 'declined'}),
      ('bye_removed', JamMsg.bye, {'why': 'removed'}),
      ('bye_ended', JamMsg.bye, {'why': 'ended'}),
      ('time', JamMsg.time, {'t0': 1000, 't': 1500}),
      ('cmd', JamMsg.cmd, {'req': 'r1', 'cmd': const JamCommand.play().toJson()}),
      ('g_ping', JamMsg.gPing, {'v': 3}),
      ('sync', JamMsg.sync, {'v': 3}),
      ('leave', JamMsg.leave, <String, Object?>{}),
      ('friend', JamMsg.friend, {'ak': akB64}),
      ('g_time', JamMsg.gTime, {'t0': 1000}),
    ];
    var i = 0;
    for (final (name, type, body) in bodies) {
      final h2g = JamMsg.h2g.contains(type);
      final env = (h2g ? r.channel : g.channel).seal(type, body)!;
      final ctr = ByteData.sublistView(env).getUint64(2);
      w('${(i++).toString().padLeft(2, '0')}_$name.json', {
        'name': name,
        'type': type,
        'dir': h2g ? 'h2g' : 'g2h',
        'counter': ctr,
        'body': body,
        'envelope': hex(env),
      });
    }

    // ---- announce, QR, lobby, code ----
    final ak = Uint8List.fromList(List.generate(32, (i) => 0x40 + i));
    final advert = host.advertAt(secrets, t0, ak: ak, broker: 2);
    const brokers = [
      BrokerEntry(host: 'broker.example.org', port: 8883),
      BrokerEntry(host: 'plain.example.net', port: 1883, tls: false),
    ];
    final fp = host.fingerprint(secrets.hpk);
    final label = host.friendLabelAt(ak, t0, fp);
    final qr = host.encodeQr(
      JamQr(
        jamId: secrets.jamId,
        token: host.token(secrets, t0),
        hpk: secrets.hpk,
        friendLabel: label,
        brokers: brokers,
      ),
    );
    final lobby = host.lobby(secrets.hpk);
    final cc = await SodiumJamCrypto.create(random: fixedRandom(0x40));
    final cp = JamProtocol(cc);
    final code = cp.generateCode();
    final ck = await cp.deriveCode(code);
    final info = JamCodeInfo(
      jamId: secrets.jamId,
      hpk: secrets.hpk,
      expMs: t0 + 600000,
      brokers: brokers,
      gone: false,
    );
    final sealed = cp.sealCode(ck.kc, info);
    w('announce.json', {
      'codeRandomBase': 64,
      'ak': hex(ak),
      'broker': 2,
      'advert': hex(advert),
      'fingerprint': hex(fp),
      'friendLabel': hex(label),
      'qr': qr,
      'lobby': hex(lobby),
      'lobbyTopic': JamProtocol.lobbyTopic(secrets.jamId),
      'requestTopic': JamProtocol.requestTopic(secrets.jamId),
      'sendTopicHost': r.channel.sendTopic,
      'code': code,
      'codeFormatted': JamProtocol.formatCode(code),
      'codeTopicId': hex(ck.topicId),
      'codeTopic': JamProtocol.codeTopic(ck.topicId),
      'codeKey': hex(ck.kc.bytes),
      'codeExpMs': info.expMs,
      'codeEnvelope': hex(sealed),
    });
  });
}
