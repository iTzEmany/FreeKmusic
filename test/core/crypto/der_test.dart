// DER/PEM and self-signed certificate (phase 196): the new code reads what the v1.9.0 code (basic_utils) wrote and
// rewrites the same bytes where deterministic. The interop with the old code was proven in development, while
// basic_utils was still a dependency; test/fixtures/wire/1.9.0 (certificate, key, signed request) carries that proof now.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:codecore/core/crypto/der.dart';
import 'package:codecore/core/crypto/x509_self_signed.dart';
import 'package:crypto/crypto.dart';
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
    // the signed request of 1.9.0 verifies against its certificate
    final signed = '${req['now']}\n${req['method']}\n${req['path']}\n${sha256.convert(utf8.encode(req['body'] as String))}';
    expect(ecVerifyDer(pub, Uint8List.fromList(utf8.encode(signed)), oldSig), isTrue);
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

  test('long-form lengths: 0x81/0x82/0x83/0x84 boundaries round-trip', () {
    for (final (n, head) in [(127, [4, 127]), (128, [4, 0x81, 128]), (255, [4, 0x81, 255]), (256, [4, 0x82, 1, 0]), (65535, [4, 0x82, 255, 255]), (65536, [4, 0x83, 1, 0, 0]), (16777215, [4, 0x83, 255, 255, 255]), (16777216, [4, 0x84, 1, 0, 0, 0])]) {
      final t = derTlv(4, Uint8List(n));
      expect(t.sublist(0, head.length), head, reason: '$n');
      expect(parseDer(t).content.length, n, reason: '$n');
    }
  });

  test('malformed DER is a FormatException', () {
    for (final d in [
      [0x04, 0x80], // k == 0
      [0x04, 0x85, 1, 0, 0, 0, 0], // k > 4
      [0x04, 0x82, 1], // length bytes past the end
      [0x04, 0x84, 0xff, 0xff, 0xff, 0xff], // content past the end
      [0x04, 0x81, 5, 1, 2, 3, 4, 5], // non-minimal
      [0x04, 0x82, 0, 200, ...List.filled(200, 1)], // leading zero length byte
      [0x04, 1, 1, 0], // trailing garbage
      [0x04, 1, 1, 0x04, 1, 1], // two values
      [0x1f, 1, 1], // high tag number
    ]) {
      expect(() => parseDer(d), throwsFormatException, reason: '$d');
    }
  });

  test('derInt of a negative number throws', () {
    expect(() => derInt(BigInt.from(-1)), throwsArgumentError);
  });

  test('derTime: UTCTime 1950..2049, GeneralizedTime otherwise', () {
    expect(derTime(DateTime.utc(2049, 12, 31, 23, 59, 59)), [0x17, 13, ...ascii.encode('491231235959Z')]);
    expect(derTime(DateTime.utc(2050)), [0x18, 15, ...ascii.encode('20500101000000Z')]);
    expect(derTime(DateTime.utc(1950))[0], 0x17);
    expect(derTime(DateTime.utc(1949))[0], 0x18);
  });

  test('generated certificate: v3, 20 years (7300 days); notBefore in 2031 loads, notAfter 2051 is GeneralizedTime', () {
    final pair = generateP256KeyPair();
    List<DerNode> tbsOf(String pem) => parseDer(pemDecode(pem).$2).children[0].children;
    final a = tbsOf(selfSignedCertificatePem(pair, notBefore: DateTime.utc(2026, 1, 1)));
    expect(a[0].children.single.intValue, BigInt.two); // [0] version = v3
    expect(ascii.decode(a[4].children[1].content), '451227000000Z');
    final pem = selfSignedCertificatePem(pair, notBefore: DateTime.utc(2031, 3, 4, 5, 6, 7));
    final v = tbsOf(pem)[4].children;
    expect([v[0].tag, v[1].tag], [0x17, 0x18]);
    expect(ascii.decode(v[1].content), '20510227050607Z');
    SecurityContext().useCertificateChainBytes(utf8.encode(pem));
  });
}
