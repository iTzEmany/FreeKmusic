import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:codecore/services/jam/remote/broker_entry.dart';
import 'package:codecore/services/jam/remote/jam_wire.dart';
import 'package:codecore/services/jam/remote/mqtt_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  _realLinkTests();
  test('a broker needs a host without spaces and a port from 1 to 65535', () {
    bool ok(String h, int p) => BrokerEntry(host: h, port: p).isValid;
    expect(ok('broker.emqx.io', 8883), isTrue);
    expect(ok('', 8883), isFalse);
    expect(ok('a b', 8883), isFalse);
    expect(ok('h', 0), isFalse);
    expect(ok('h', 1), isTrue);
    for (final bad in [
      'http://h',
      'h:1883',
      'h/x',
      'a\u00a0b',
      'a\u200bb',
      'a\u200cb',
      'a\u200db',
      'a\ufeffb',
      'a\tb',
      'a\u3000b',
    ]) {
      expect(ok(bad, 8883), isFalse, reason: bad);
    }
    expect(ok('h', 65536), isFalse);
    expect(ok('h', 65535), isTrue);
  });

  test('the list survives JSON, drops invalid entries and falls back to the defaults', () {
    const mine = [
      BrokerEntry(host: 'x.org', port: 1883, tls: false),
      BrokerEntry(host: 'y.org', port: 8883),
    ];
    expect(decodeBrokers(encodeBrokers(mine)), mine);
    expect(
      decodeBrokers(
        '[{"host":"","port":1,"tls":true},{"host":"y.org","port":8883}]',
      ),
      [mine[1]],
    );
    expect(decodeBrokers(null), kDefaultJamBrokers);
    expect(decodeBrokers('not json'), kDefaultJamBrokers);
    expect(kDefaultJamBrokers.map((b) => '$b'), ['broker.emqx.io:8883', 'broker.hivemq.com:8883']);
    expect(kDefaultJamBrokers.every((b) => b.tls), isTrue);
  });

  test('hosts that differ only in case are duplicates', () {
    expect(
      decodeBrokers('[{"host":"X.org","port":1},{"host":"x.org","port":1}]'),
      [const BrokerEntry(host: 'X.org', port: 1)],
    );
  });

  test('the client id has 20 characters and changes every time', () {
    expect(randomClientId().length, 20);
    expect(randomClientId(), isNot(randomClientId()));
  });

  test('one bad entry drops only itself, duplicates go, nothing valid gives the defaults', () {
    const raw =
        '[{"host":"a.org","port":1883,"tls":false},5,{"host":"b.org","port":8883.0},'
        '{"host":"a.org","port":1883,"tls":false},{"host":"c.org","port":0}]';
    expect(decodeBrokers(raw), [
      const BrokerEntry(host: 'a.org', port: 1883, tls: false),
    ]);
    expect(decodeBrokers('[]'), kDefaultJamBrokers);
    expect(decodeBrokers('[{"host":"","port":1}]'), kDefaultJamBrokers);
  });

  test('F-1313: publish, subscribe and unsubscribe before connect fail with a StateError, not a null check', () {
    final l = MqttClientLink();
    expect(() => l.publish('t', Uint8List(1)), throwsStateError);
    expect(() => l.subscribe('t'), throwsStateError);
    expect(() => l.unsubscribe('t'), returnsNormally);
    l.dispose();
  });

  test('F-1314: SerialGate never overlaps jobs and goes on after a failure', () async {
    final g = SerialGate();
    var running = 0, maxRunning = 0;
    Future<int> job(int n, {bool fail = false}) => g.run(() async {
      maxRunning = max(maxRunning, ++running);
      await Future<void>.delayed(Duration.zero);
      running--;
      if (fail) throw StateError('$n');
      return n;
    });
    final r = [job(1, fail: true), job(2), job(3)];
    await expectLater(r[0], throwsStateError);
    expect(await r[1], 2);
    expect(await r[2], 3);
    expect(maxRunning, 1);
  });

  test('F-117: dispose closes both streams', () async {
    final l = MqttClientLink();
    final done = [l.messages.drain<void>(), l.onDisconnected.drain<void>()];
    l.dispose();
    await Future.wait(done); // never completes if a controller stays open
  });

  test('F-117: an incoming payload over the envelope cap is dropped before any copy', () {
    expect(incomingFrom('t', Uint8List(JamWire.maxEnvelope + 1)), isNull);
    final ok = incomingFrom('t', Uint8List(JamWire.maxEnvelope));
    expect(ok?.payload.length, JamWire.maxEnvelope);
  });
}

/// Tiny MQTT 3.1.1 broker: CONNACK (optionally delayed), SUBACK, PINGRESP, PUBACK.
class MiniBroker {
  late ServerSocket server;
  final conns = <Socket>[];
  final closed = <int>[];
  Duration connackDelay = Duration.zero;
  int connects = 0, subs = 0;
  int get port => server.port;

  static Future<MiniBroker> start() async {
    final b = MiniBroker();
    b.server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    b.server.listen(b._onConn);
    return b;
  }

  void _onConn(Socket s) {
    final idx = conns.length;
    conns.add(s);
    final buf = <int>[];
    s.listen((d) {
      buf.addAll(d);
      while (true) {
        if (buf.length < 2) return;
        var mul = 1, len = 0, i = 1;
        while (true) {
          if (i >= buf.length) return;
          final e = buf[i++];
          len += (e & 127) * mul;
          mul *= 128;
          if (e & 128 == 0) break;
        }
        if (buf.length < i + len) return;
        final type = buf[0] >> 4;
        final body = buf.sublist(i, i + len);
        buf.removeRange(0, i + len);
        switch (type) {
          case 1:
            connects++;
            Future<void>.delayed(connackDelay, () => _send(idx, [0x20, 2, 0, 0]));
          case 8:
            subs++;
            _send(idx, [0x90, 3, body[0], body[1], 1]);
          case 12:
            _send(idx, [0xd0, 0]);
        }
      }
    }, onDone: () => closed.add(idx));
  }

  /// Only to a connection still open (a delayed CONNACK may find it closed).
  void _send(int idx, List<int> bytes) {
    if (!closed.contains(idx)) conns[idx].add(bytes);
  }

  void push(int conn, String topic, int payloadLen) {
    final t = topic.codeUnits;
    final rem = 2 + t.length + payloadLen;
    final hdr = <int>[0x30];
    var x = rem;
    do {
      var e = x % 128;
      x ~/= 128;
      if (x > 0) e |= 128;
      hdr.add(e);
    } while (x > 0);
    final out = BytesBuilder()
      ..add(hdr)
      ..add([t.length >> 8, t.length & 255])
      ..add(t)
      ..add(Uint8List(payloadLen));
    conns[conn].add(out.takeBytes());
  }
}


/// Real sockets: wait for a condition, never a fixed time.
Future<void> until(bool Function() ok) async {
  for (var i = 0; i < 500 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

BrokerEntry be(int p) => BrokerEntry(host: '127.0.0.1', port: p, tls: false);

/// MqttClientLink against an in-process MQTT 3.1.1 broker.
void _realLinkTests() {
  group('MqttClientLink on a real socket', () {
    late MiniBroker b;
    late MqttClientLink l;
    setUp(() async {
      b = await MiniBroker.start();
      l = MqttClientLink(timeout: const Duration(seconds: 3));
    });
    tearDown(() async {
      l.dispose();
      await b.server.close();
    });

    test('F-117: the cap is wired in the listener: cap+1 dropped, cap and later ones delivered', () async {
      await l.connect(be(b.port));
      final got = <int>[];
      l.messages.listen((m) => got.add(m.payload.length));
      l.subscribe('t/x');
      await until(() => b.subs > 0); // the broker has the SUBSCRIBE
      b.push(0, 't/x', JamWire.maxEnvelope + 1);
      b.push(0, 't/x', JamWire.maxEnvelope);
      b.push(0, 't/x', 5);
      await until(() => got.contains(5) || got.length >= 3);
      expect(got, [JamWire.maxEnvelope, 5]);
      expect(l.connected, isTrue);
    });

    test('F-1314: concurrent connects run one after the other, each one succeeds', () async {
      b.connackDelay = const Duration(milliseconds: 100);
      await Future.wait([l.connect(be(b.port)), l.connect(be(b.port)), l.connect(be(b.port))]);
      expect(l.connected, isTrue);
      expect(b.connects, 3);
      await until(() => b.closed.length >= 2);
      expect(b.closed.length, 2, reason: 'only the last connection stays open');
    });

    test('F-1314: a failed connect does not block the queued one', () async {
      final dead = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final deadPort = dead.port;
      await dead.close();
      final f1 = l.connect(be(deadPort)).then<Object?>((_) => 'ok', onError: (_) => 'err');
      final f2 = l.connect(be(b.port)).then<Object?>((_) => 'ok', onError: (_) => 'err');
      expect(await f1, 'err');
      expect(await f2, 'ok');
      expect(l.connected, isTrue);
    });

    test('F-1313: after the socket is lost, subscribe and publish throw a StateError', () async {
      await l.connect(be(b.port));
      final lost = l.onDisconnected.first;
      b.conns[0].destroy();
      await lost;
      expect(l.connected, isFalse);
      expect(() => l.subscribe('t/x'), throwsStateError);
      expect(() => l.publish('t/x', Uint8List(3)), throwsStateError);
    });

    test('F-117: connect after dispose opens no socket', () async {
      l.dispose();
      await expectLater(l.connect(be(b.port)), throwsStateError);
      expect(l.connected, isFalse);
      expect(b.connects, 0);
    });
  });
}

