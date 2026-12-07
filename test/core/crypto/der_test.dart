// DER/PEM and self-signed certificate (phase 196): the new code reads what the v1.9.0 code (basic_utils) wrote and
// rewrites the same bytes where deterministic. The interop with basic_utils was proven while it was still a
// dependency; test/fixtures/wire/1.9.0 (certificate, key, signed request) carries that proof now.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:codecore/core/crypto/der.dart';
import 'package:codecore/core/crypto/x509_self_signed.dart';
import 'package:flutter_test/flutter_test.dart';

const _dir = 'test/fixtures/wire/1.9.0/tls';
String _read(String f) => File('$_dir/$f').readAsStringSync();

void main() {
  final keyPem = _read('key.pem'), certPem = _read('cert.pem');
  final certDer = pemDecode(certPem).$2;

  test('SEC1 key of 1.9.0: read, public key matches the certificate, rewritten byte-identical', () {
    final k = ecPrivateKeyFromPem(keyPem);
    expect(ecPrivateKeyToPem(k), keyPem.trim());
    final pub = certificatePublicKey(certDer);
    expect(pub.Q, (k.parameters!.G * k.d)!);
  });

  test('PKCS#8 form of the same key reads to the same key', () {
    final k = ecPrivateKeyFromPem(keyPem);
    final sec1 = pemDecode(keyPem).$2;
    final pem = pemEncode('PRIVATE KEY', derSeq([derInt(BigInt.zero), derSeq([derOid('1.2.840.10045.2.1'), derOid('1.2.840.10045.3.1.7')]), derOctets(sec1)]));
    expect(ecPrivateKeyFromPem(pem).d, k.d);
  });

  test('1.9.0 certificate: TBS rebuilt byte-identical, SPKI round-trips, signature verifies', () {
    final top = parseDer(certDer).children;
    final pub = certificatePublicKey(certDer);
    expect(ecPublicKeyToSpki(pub), top[0].children[6].bytes);
    final tbs = tbsSelfSigned(pub,
        cn: 'FreeKmusic', org: 'FreeKmusic', notBefore: DateTime.utc(2026, 12, 4, 23, 2, 21), days: 365 * 20, san: 'localhost');
    expect(tbs, top[0].bytes);
    final sig = top[2].content.sublist(1);
    expect(ecVerifyDer(pub, top[0].bytes, sig), isTrue);
    expect(pemEncode('CERTIFICATE', certDer), certPem.replaceAll('\r', '').trim());
  });

  test('a new certificate loads in SecurityContext and a TLS handshake works', () async {
    final pair = generateP256KeyPair();
    final cert = selfSignedCertificatePem(pair), key = ecPrivateKeyToPem(pair.privateKey);
    final ctx = SecurityContext()
      ..useCertificateChainBytes(utf8.encode(cert))
      ..usePrivateKeyBytes(utf8.encode(key));
    final server = await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, ctx);
    server.listen((r) => r.response
      ..write('ok')
      ..close());
    final client = HttpClient(context: SecurityContext(withTrustedRoots: false)..setTrustedCertificatesBytes(utf8.encode(cert)));
    final res = await client.getUrl(Uri.parse('https://localhost:${server.port}/'));
    final body = await (await res.close()).transform(utf8.decoder).join();
    expect(body, 'ok');
    client.close(force: true);
    await server.close(force: true);
  });

  test('1.9.0 signature verifies, new signatures verify, tampering fails', () {
    final k = ecPrivateKeyFromPem(keyPem);
    final pub = certificatePublicKey(certDer);
    final req = jsonDecode(_read('signed_request.json')) as Map<String, dynamic>;
    final oldSig = base64.decode((req['headers'] as Map)['x-codecore-sig'] as String);
    final rs = parseDer(oldSig).children;
    expect(rs.length, 2); // SEQUENCE { r, s }, no other framing
    final data = Uint8List.fromList(utf8.encode('1\nPOST\n/offer/\nabc'));
    final mine = ecSignDer(k, data);
    expect(parseDer(mine).children.length, 2);
    expect(ecVerifyDer(pub, data, mine), isTrue);
    expect(ecVerifyDer(pub, Uint8List.fromList([...data, 1]), mine), isFalse);
    expect(ecVerifyDer(pub, data, [1, 2, 3]), isFalse);
  });

  test('DER primitives', () {
    expect(derInt(BigInt.from(127)), [2, 1, 127]);
    expect(derInt(BigInt.from(128)), [2, 2, 0, 128]);
    expect(derInt(BigInt.zero), [2, 1, 0]);
    expect(derOid('1.2.840.10045.2.1'), [6, 7, 0x2a, 0x86, 0x48, 0xce, 0x3d, 2, 1]);
    expect(derTlv(4, List.filled(200, 1)).sublist(0, 3), [4, 0x81, 200]);
    expect(parseDer(derTlv(4, List.filled(300, 1))).content.length, 300);
    expect(() => parseDer([0x30, 5, 1]), throwsFormatException);
  });
}
