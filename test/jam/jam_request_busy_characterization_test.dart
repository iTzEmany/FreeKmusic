// Flipped by F-1561 (fase 252): requests wait side by side instead of answering «busy».
// Characterization test (phase 243.4), turned round: a second sender is queued after the first one, on
// the LAN host (HTTP 202) and on the remote one; the same LAN sender asking again replaces its own request
// (a remote one has no proof of being the same, so the first stays).
import 'dart:convert';

import 'package:codecore/services/jam/jam_host.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart';

void main() {
  final now = DateTime(2026, 1, 1, 12);

  JamHost newHost() {
    final h = JamHost(deviceId: 'host', deviceName: 'PC', now: () => now);
    addTearDown(h.dispose);
    return h;
  }

  List<String> waiting(JamHost h) => [for (final r in h.pending) r.fromId];

  test('LAN: the second sender is answered 202 and waits after the first one', () async {
    final host = newHost();
    final seen = <String>[];
    host.onRequest = (r) => seen.add(r.fromId);
    final Handler h = host.buildRouter(clientIp: (_) => '192.168.1.50').call;
    Future<Response> post(String id) => Future.sync(() => h(Request(
          'POST',
          Uri.parse('http://localhost/request'),
          body: jsonEncode({'fromId': id, 'fromName': id, 'port': 4000, 'token': 'reqtoken-123'}),
        )));
    expect((await post('a')).statusCode, 202);
    expect((await post('b')).statusCode, 202);
    expect(seen, ['a', 'b']);
    expect(waiting(host), ['a', 'b']);
  });

  test('remote: the second sender waits too; the same id without proof does not replace the first', () {
    final host = newHost();
    final a = host.admitRequest(id: 'a', name: 'A', remote: true).request!;
    expect(host.admitRequest(id: 'b', name: 'B', remote: true).status, JamAdmitStatus.accepted);
    expect(host.admitRequest(id: 'a', name: 'A', remote: true).status, JamAdmitStatus.tooMany);
    expect(a.status, JamRequestStatus.pending);
    expect(waiting(host), ['a', 'b']);
  });

  test('LAN: a repeated request from the same address replaces the first', () {
    final host = newHost();
    JamAdmission ask(String id) => host.admitRequest(id: id, name: id, port: 4000, token: 'reqtoken-123', ip: '192.168.1.50');
    final a = ask('a').request!;
    ask('b');
    expect(ask('a').status, JamAdmitStatus.accepted);
    expect(a.status, JamRequestStatus.cancelled);
    expect(host.requests.containsKey(a.id), isFalse);
    expect(waiting(host), ['b', 'a']);
  });

  test('LAN and remote requests share the list', () {
    final host = newHost();
    expect(host.admitRequest(id: 'a', name: 'A', port: 4000, token: 'reqtoken-123', ip: '192.168.1.50').status, JamAdmitStatus.accepted);
    expect(host.admitRequest(id: 'b', name: 'B', remote: true).status, JamAdmitStatus.accepted);
    expect(waiting(host), ['a', 'b']);
  });
}
