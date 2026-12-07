// Strict parsing of keys and signatures (phase 196 fix round): malformed input is a FormatException, never a
// silent accept; the v1.9.0 shapes (31-byte scalars, non-normalised s, (r, n-s)) stay valid.
import 'dart:typed_data';

import 'package:codecore/core/crypto/der.dart';
import 'package:codecore/core/crypto/x509_self_signed.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pointycastle/export.dart';

final _curve = ECCurve_secp256r1();
final _data = Uint8List.fromList(List.generate(20, (i) => i));
BigInt _big(List<int> b) => b.fold(BigInt.zero, (a, x) => (a << 8) | BigInt.from(x));
Uint8List _be32(BigInt v) => Uint8List.fromList([for (var i = 31; i >= 0; i--) ((v >> (8 * i)) & BigInt.from(0xff)).toInt()]);

Uint8List _spki(List<int> bits, {String algo = '1.2.840.10045.2.1', String curve = '1.2.840.10045.3.1.7', int unused = 0}) => derSeq([
      derSeq([derOid(algo), derOid(curve)]),
      derTlv(kTagBitString, [unused, ...bits]),
    ]);

String _sec1(List<int> d, {bool params = true}) => pemEncode('EC PRIVATE KEY', derSeq([derInt(BigInt.one), derOctets(d), if (params) derContext(0, derOid('1.2.840.10045.3.1.7'))]));

void main() {
  final pair = generateP256KeyPair();
  final pub = pair.publicKey;
  final point = pub.Q!.getEncoded(false);

  group('ecPublicKeyFromSpki', () {
    test('valid uncompressed and compressed points load', () {
      expect(ecPublicKeyFromSpki(_spki(point)).Q, pub.Q);
      expect(ecPublicKeyFromSpki(_spki(pub.Q!.getEncoded(true))).Q, pub.Q);
    });

    test('rejected with FormatException', () {
      final p = BigInt.parse('ffffffff00000001000000000000000000000000ffffffffffffffffffffffff', radix: 16);
      final bad = <String, Uint8List>{
        'infinity': _spki([0]),
        'empty point': _spki([]),
        'short point': _spki(point.sublist(0, 40)),
        'off curve': _spki([...point.sublist(0, 64), point[64] ^ 1]),
        'x >= p': _spki([4, ..._be32(p), ...point.sublist(33)]),
        'RSA OID': _spki(point, algo: '1.2.840.113549.1.1.1'),
        'P-384 OID': _spki(point, curve: '1.3.132.0.34'),
        'unused bits': _spki(point, unused: 1),
        'one child': derSeq([derSeq([derOid('1.2.840.10045.2.1'), derOid('1.2.840.10045.3.1.7')])]),
        'not a sequence': Uint8List.fromList([5, 0]),
      };
      bad.forEach((name, der) => expect(() => ecPublicKeyFromSpki(der), throwsFormatException, reason: name));
    });

    test('a signature forged for the point at infinity is not accepted', () {
      final e = _big(sha256.convert(_data).bytes), c = BigInt.from(5);
      final r = (_curve.G * (e * c % _curve.n))!.x!.toBigInteger()! % _curve.n;
      final forged = derSeq([derInt(r), derInt(c.modInverse(_curve.n))]);
      expect(ecVerifyDer(ECPublicKey(_curve.curve.infinity, _curve), _data, forged), isFalse); // had the key loaded, this was true
      expect(() => ecPublicKeyFromSpki(_spki([0])), throwsFormatException);
    });

    test('certificatePublicKey: malformed input is only a FormatException', () {
      for (final der in [
        derSeq([derSeq([])]),
        derSeq([derSeq([derContext(0, derInt(BigInt.two))])]),
        derSeq([derSeq([derInt(BigInt.one), derInt(BigInt.one)])]),
        Uint8List(0),
      ]) {
        expect(() => certificatePublicKey(der), throwsFormatException);
      }
    });
  });

  group('ecVerifyDer', () {
    final sig = ecSignDer(pair.privateKey, _data);
    final rs = parseDer(sig).children;
    final r = rs[0].intValue, s = rs[1].intValue;
    bool ok(List<int> x) => ecVerifyDer(pub, _data, x);

    test('valid, (r, n-s) twin and high-s accepted; malformed variants rejected', () {
      expect(ok(sig), isTrue);
      expect(ok(derSeq([derInt(r), derInt(_curve.n - s)])), isTrue);
      expect(ok(derSeq([derInt(r)])), isFalse); // one element
      expect(ok(derSeq([derInt(r), derInt(s), derInt(s)])), isFalse); // three
      expect(ok(derSeq([derTlv(kTagOctetString, rs[0].content), derInt(s)])), isFalse); // wrong tag
      expect(ok(derTlv(kTagSet, [...derInt(r), ...derInt(s)])), isFalse); // wrong outer tag
      expect(ok(derSeq([derTlv(kTagInteger, [0, ...rs[0].content]), derInt(s)])), isFalse); // redundant zero
      expect(ok([0x30, 0x81, sig.length - 2, ...sig.sublist(2)]), isFalse); // non-minimal length
      expect(ok([...sig, 0]), isFalse); // trailing byte
      expect(ok(derSeq([derInt(BigInt.zero), derInt(s)])), isFalse);
      expect(ok(derSeq([derInt(r), derInt(BigInt.zero)])), isFalse);
      expect(ok(derSeq([derInt(_curve.n), derInt(s)])), isFalse);
      expect(ok(derSeq([derInt(r), derInt(_curve.n)])), isFalse);
      expect(ok(derSeq([derTlv(kTagInteger, []), derInt(s)])), isFalse);
      expect(ok(derSeq([derTlv(kTagInteger, [0xff]), derInt(s)])), isFalse); // negative
    });
  });

  group('ecPrivateKeyFromPem', () {
    final nBytes = _be32(_curve.n);
    test('range', () {
      expect(() => ecPrivateKeyFromPem(_sec1([])), throwsFormatException);
      expect(() => ecPrivateKeyFromPem(_sec1(Uint8List(32))), throwsFormatException);
      expect(() => ecPrivateKeyFromPem(_sec1(nBytes)), throwsFormatException);
      expect(() => ecPrivateKeyFromPem(_sec1(List.filled(32, 0xff))), throwsFormatException);
      expect(() => ecPrivateKeyFromPem(_sec1([1, ...Uint8List(32)])), throwsFormatException); // 33 bytes, value >= n
      expect(ecPrivateKeyFromPem(_sec1(_be32(_curve.n - BigInt.one))).d, _curve.n - BigInt.one);
    });

    test('short scalars, 33 bytes with a leading zero, and no [0] parameters are accepted', () {
      expect(ecPrivateKeyFromPem(_sec1([7])).d, BigInt.from(7));
      expect(ecPrivateKeyFromPem(_sec1(Uint8List(31)..[30] = 9)).d, BigInt.from(9));
      expect(ecPrivateKeyFromPem(_sec1([0, ..._be32(BigInt.from(5))])).d, BigInt.from(5));
      final k = ecPrivateKeyFromPem(_sec1(_be32(BigInt.from(11)), params: false));
      expect(k.d, BigInt.from(11));
      expect(k.parameters!.domainName, 'secp256r1');
    });

    test('PKCS#8 with a two-element inner structure; malformed PKCS#8 is a FormatException', () {
      final inner = derSeq([derInt(BigInt.one), derOctets(_be32(BigInt.from(3)))]);
      final algo = derSeq([derOid('1.2.840.10045.2.1'), derOid('1.2.840.10045.3.1.7')]);
      expect(ecPrivateKeyFromPem(pemEncode('PRIVATE KEY', derSeq([derInt(BigInt.zero), algo, derOctets(inner)]))).d, BigInt.from(3));
      expect(() => ecPrivateKeyFromPem(pemEncode('PRIVATE KEY', derSeq([derInt(BigInt.zero), algo]))), throwsFormatException);
      expect(() => ecPrivateKeyFromPem(pemEncode('EC PRIVATE KEY', derSeq([]))), throwsFormatException);
      expect(() => ecPrivateKeyFromPem(pemEncode('EC PRIVATE KEY', derSeq([derInt(BigInt.two), derOctets([1])]))), throwsFormatException);
    });

    test('PEM negatives', () {
      expect(() => ecPrivateKeyFromPem('nothing'), throwsFormatException);
      expect(() => ecPrivateKeyFromPem('-----BEGIN EC PRIVATE KEY-----\n!!!\n-----END EC PRIVATE KEY-----'), throwsFormatException);
      expect(() => pemDecode('-----BEGIN A-----\nAAAA\n-----END B-----'), throwsFormatException);
      expect(() => pemDecode('-----BEGIN a-----\nAAAA\n-----END a-----'), throwsFormatException);
      expect(pemDecode('-----BEGIN A B-----\nAAAA\n-----END A B-----').$1, 'A B');
    });
  });

  test('two generated key pairs differ', () {
    expect(generateP256KeyPair().privateKey.d, isNot(generateP256KeyPair().privateKey.d));
  });
}
