// Wire fixtures of the device identity (task 181.2, F-853): a test X.509 certificate and key made by the v1.9.0
// code, and a request signed by it. Only the public API is used (DeviceIdentity, signRequest, verifyRequest), so
// the fixture stays valid when basic_utils is replaced by pointycastle (phase 196): the new code must read the
// certificate and key, accept the old signature and produce signatures the same verifier accepts.
// `tls/` holds a throw-away test identity, never a real device key.
import 'dart:convert';
import 'dart:io';

import 'package:codecore/services/share/device_identity.dart';
import 'package:codecore/services/share/request_signing.dart';
import 'package:flutter_test/flutter_test.dart';

const _dir = 'test/fixtures/wire/1.9.0/tls';
String _read(String f) => File('$_dir/$f').readAsStringSync();

void main() {
  late DeviceIdentity id;
  late Map<String, dynamic> req;
  late List<int> body;
  late DateTime at;

  setUpAll(() async {
    final tmp = Directory.systemTemp.createTempSync('wire-tls');
    addTearDown(() => tmp.deleteSync(recursive: true));
    Directory('${tmp.path}/identity').createSync();
    File('${tmp.path}/identity/cert.pem').writeAsStringSync(_read('cert.pem'));
    File('${tmp.path}/identity/key.pem').writeAsStringSync(_read('key.pem'));
    id = await DeviceIdentity.loadOrCreate(tmp);
    req = jsonDecode(_read('signed_request.json')) as Map<String, dynamic>;
    body = utf8.encode(req['body'] as String);
    at = DateTime.fromMillisecondsSinceEpoch(req['now'] as int);
  });

  test('the 1.9.0 certificate and key are accepted as a pair, unchanged, with the recorded fingerprint', () {
    expect(id.regenerated, isFalse);
    expect(id.certPem, _read('cert.pem'));
    expect(id.fingerprint, _read('fingerprint.txt'));
    expect(id.fingerprint, matches(RegExp(r'^[0-9A-F]{64}$')));
    expect(DeviceIdentity.fingerprintOfDer(DeviceIdentity.derFromPem(id.certPem)), id.fingerprint);
    expect(id.context(), isNotNull); // what bindSecure needs
  });

  test('the request signed by the 1.9.0 code proves the fingerprint of the test identity', () {
    final headers = (req['headers'] as Map).cast<String, String>();
    expect(headers.keys.toSet(), {kCertHeader, kTimeHeader, kSigHeader});
    expect(verifyRequest(headers, req['method'] as String, req['path'] as String, body, now: at), id.fingerprint);
  });

  test('the old signature breaks with another body, method, path or time', () {
    final h = (req['headers'] as Map).cast<String, String>();
    expect(verifyRequest(h, 'POST', '/offer/', utf8.encode('{}'), now: at), isNull);
    expect(verifyRequest(h, 'GET', '/offer/', body, now: at), isNull);
    expect(verifyRequest(h, 'POST', '/other', body, now: at), isNull);
    expect(verifyRequest(h, 'POST', '/offer/', body, now: at.add(const Duration(minutes: 3))), isNull);
  });

  test('a signature made now by the fixture key is accepted by the verifier, and the certificate header is the same one', () {
    final h = signRequest(id, 'POST', '/offer/', body, now: at);
    expect(verifyRequest(h, 'POST', '/offer/', body, now: at), id.fingerprint);
    expect(h[kCertHeader], (req['headers'] as Map)[kCertHeader]);
    expect(h[kTimeHeader], '${req['now']}');
  });
}
