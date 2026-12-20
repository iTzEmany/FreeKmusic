// Flipped by F-1561 (fase 252): requests queue up instead of answering «busy».
// Characterization test (phase 243.4): with one request pending, the second one (another sender) gets
// `busy`, on the LAN host (HTTP 409 «busy») and on the remote one (JamAdmitStatus.busy); the same
// sender asking again does not get a second slot either. The first one stays pending and can be accepted.
import 'dart:convert';

import 'package:codecore/services/jam/jam_host.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart';

void main() {
  final now = DateTime(2026, 1, 1, 12);

  JamHost newHost() => JamHost(deviceId: 'host', deviceName: 'PC', now: () => now);

  test('LAN: the second sender is answered 409 «busy», the first one stays pending', () async {
    final host = newHost();
    final seen = <String>[];
    host.onRequest = (r) => seen.add(r.fromId);
    final Handler h = host.buildRouter(clientIp: (_) => '192.168.1.50').call;
    Future<Response> post(String id) => Future.sync(() => h(Request(
          'POST',
          Uri.parse('http://localhost/request'),
          body: jsonEncode({'fromId': id, 'fromName': id, 'port': 4000, 'token': 'reqtoken-123'}),
        )));
    final first = await post('a');
    expect(first.statusCode, 202);
    final second = await post('b');
    expect(second.statusCode, 409);
    expect(await second.readAsString(), 'busy');
    expect(seen, ['a']);
    expect(host.requests.values.where((r) => r.fromId == 'a').single.status.name, 'pending');
  });

  test('remote: the second sender is `busy`, and so is the same sender asking again', () {
    final host = newHost();
    final a = host.admitRequest(id: 'a', name: 'A', remote: true);
    expect(a.status, JamAdmitStatus.accepted);
    final b = host.admitRequest(id: 'b', name: 'B', remote: true);
    expect(b.status, JamAdmitStatus.busy);
    expect(b.request, isNull);
    expect(host.admitRequest(id: 'a', name: 'A', remote: true).status, JamAdmitStatus.busy);
    expect(host.requests, hasLength(1));
  });

  test('LAN and remote share the one slot: a pending LAN request makes the remote one busy', () {
    final host = newHost();
    expect(host.admitRequest(id: 'a', name: 'A', port: 4000, token: 'reqtoken-123', ip: '192.168.1.50').status, JamAdmitStatus.accepted);
    expect(host.admitRequest(id: 'b', name: 'B', remote: true).status, JamAdmitStatus.busy);
  });
}
