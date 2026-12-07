import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

import 'der.dart';

// Same OIDs and shapes the v1.9.0 code (basic_utils) wrote, so peers keep verifying.
const _oidEcPublicKey = '1.2.840.10045.2.1', _oidP256 = '1.2.840.10045.3.1.7';
const _oidEcdsaSha256 = '1.2.840.10045.4.3.2', _oidCommonName = '2.5.4.3', _oidOrganization = '2.5.4.10';
const _oidSubjectAltName = '2.5.29.17';
const _sha256Ecdsa = 'SHA-256/ECDSA';

final _curve = ECCurve_secp256r1();
final _p = BigInt.parse('ffffffff00000001000000000000000000000000ffffffffffffffffffffffff', radix: 16);
final _b = BigInt.parse('5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b', radix: 16);
BigInt _big(List<int> b) => b.fold(BigInt.zero, (a, x) => (a << 8) | BigInt.from(x));

SecureRandom _secureRandom() {
  final r = Random.secure();
  return FortunaRandom()..seed(KeyParameter(Uint8List.fromList([for (var i = 0; i < 32; i++) r.nextInt(256)])));
}

AsymmetricKeyPair<ECPublicKey, ECPrivateKey> generateP256KeyPair() {
  final g = ECKeyGenerator()..init(ParametersWithRandom(ECKeyGeneratorParameters(_curve), _secureRandom()));
  final pair = g.generateKeyPair();
  return pair;
}

Uint8List _d32(BigInt d) => Uint8List.fromList([
      for (var i = 31; i >= 0; i--) ((d >> (8 * i)) & BigInt.from(0xff)).toInt(),
    ]);

/// SEC1 `EC PRIVATE KEY` PEM, as the 1.9.0 code wrote it (what `key.pem` holds today).
String ecPrivateKeyToPem(ECPrivateKey k) {
  final q = (_curve.G * k.d)!.getEncoded(false);
  return pemEncode(
    'EC PRIVATE KEY',
    derSeq([
      derInt(BigInt.one),
      derOctets(_d32(k.d!)),
      derContext(0, derOid(_oidP256)),
      derContext(1, derBitString(q)),
    ]),
  );
}

/// Runs [f], turning any structural error (RangeError, StateError, ...) into a FormatException.
T _fmt<T>(String what, T Function() f) {
  try {
    return f();
  } on FormatException {
    rethrow;
  } on Object catch (e) {
    throw FormatException('$what: malformed ($e)');
  }
}

/// Reads a SEC1 (`EC PRIVATE KEY`) or PKCS#8 (`PRIVATE KEY`) P-256 key; 1..32 byte scalars in [1, n-1].
ECPrivateKey ecPrivateKeyFromPem(String pem) => _fmt('EC key', () {
      final (label, der) = pemDecode(pem);
      var seq = parseDer(der).children;
      if (label == 'PRIVATE KEY') seq = parseDer(seq[2].content).children; // PKCS#8 wraps the SEC1 structure
      // [0] parameters and [1] public key are optional; the curve is P-256 either way.
      if (seq.length < 2 || seq[0].intValue != BigInt.one || seq[1].tag != kTagOctetString) {
        throw const FormatException('EC key: bad structure');
      }
      final d = seq[1].intValue; // leading zeros do not count, so an over-long encoding is fine if it fits
      if (d <= BigInt.zero || d >= _curve.n) throw const FormatException('EC key: scalar out of range');
      return ECPrivateKey(d, _curve);
    });

/// SubjectPublicKeyInfo DER of [k].
Uint8List ecPublicKeyToSpki(ECPublicKey k) => derSeq([
      derSeq([derOid(_oidEcPublicKey), derOid(_oidP256)]),
      derBitString(k.Q!.getEncoded(false)),
    ]);

/// Strict: id-ecPublicKey + prime256v1, no unused bits, a point on the curve (not infinity).
ECPublicKey ecPublicKeyFromSpki(List<int> der) => _fmt('EC key', () {
      final n = parseDer(der).children;
      final algo = n[0].children;
      if (n.length != 2 || algo.length != 2 || !_same(algo[0].bytes, derOid(_oidEcPublicKey)) || !_same(algo[1].bytes, derOid(_oidP256))) {
        throw const FormatException('EC key: not a P-256 key');
      }
      final bits = n[1].content;
      if (n[1].tag != kTagBitString || bits.isEmpty || bits[0] != 0) throw const FormatException('EC key: bad bit string');
      final point = bits.sublist(1);
      final ok = (point.length == 65 && point[0] == 4) || (point.length == 33 && (point[0] == 2 || point[0] == 3));
      if (!ok) throw const FormatException('EC key: bad point encoding');
      final q = _curve.curve.decodePoint(point); // throws on x >= p or a non-residue
      if (q == null || q.isInfinity || q.x == null || q.y == null) throw const FormatException('EC key: bad point');
      final xy = q.getEncoded(false); // 0x04 || X || Y, also for a decoded compressed point
      final x = _big(xy.sublist(1, 33)), y = _big(xy.sublist(33));
      if (y * y % _p != (x * x * x - BigInt.from(3) * x + _b) % _p) throw const FormatException('EC key: point not on the curve');
      return ECPublicKey(q, _curve);
    });

bool _same(List<int> a, List<int> b) => a.length == b.length && Iterable<int>.generate(a.length).every((i) => a[i] == b[i]);

/// ECDSA over SHA-256, the signature as DER `SEQUENCE { r, s }`.
Uint8List ecSignDer(ECPrivateKey key, Uint8List data) {
  final s = Signer(_sha256Ecdsa) as ECDSASigner
    ..init(true, ParametersWithRandom(PrivateKeyParameter<ECPrivateKey>(key), _secureRandom()));
  final sig = s.generateSignature(data) as ECSignature;
  return derSeq([derInt(sig.r), derInt(sig.s)]);
}

/// An INTEGER in [1, n-1], minimal DER.
BigInt _sigInt(DerNode x) {
  final c = x.content;
  if (x.tag != kTagInteger || c.isEmpty || c[0] & 0x80 != 0 || (c.length > 1 && c[0] == 0 && c[1] & 0x80 == 0)) {
    throw const FormatException('signature: bad INTEGER');
  }
  final v = x.intValue;
  if (v <= BigInt.zero || v >= _curve.n) throw const FormatException('signature: out of range');
  return v;
}

/// True only for `SEQUENCE { INTEGER r, INTEGER s }` in minimal DER with 1 <= r,s < n that verifies; (r, n-s) is accepted like before.
bool ecVerifyDer(ECPublicKey key, Uint8List data, List<int> signature) {
  try {
    if (key.Q == null || key.Q!.isInfinity) return false;
    final top = parseDer(signature);
    final rs = top.children;
    if (top.tag != kTagSequence || rs.length != 2) return false;
    final v = Signer(_sha256Ecdsa) as ECDSASigner..init(false, PublicKeyParameter<ECPublicKey>(key));
    return v.verifySignature(data, ECSignature(_sigInt(rs[0]), _sigInt(rs[1])));
  } on Object {
    return false;
  }
}

Uint8List _name(String cn, String o) => derSeq([
      for (final (oid, v) in [(_oidCommonName, cn), (_oidOrganization, o)])
        derSet([derSeq([derOid(oid), derPrintable(v)])]),
    ]);

/// The TBSCertificate of a self-signed v3 certificate (subject = issuer), as 1.9.0 built it.
Uint8List tbsSelfSigned(ECPublicKey pub, {required String cn, required String org, required DateTime notBefore, required int days, required String san}) {
  final algo = derSeq([derOid(_oidEcdsaSha256), derNull()]);
  return derSeq([
    derContext(0, derInt(BigInt.two)),
    derInt(BigInt.one),
    algo,
    _name(cn, org),
    derSeq([derTime(notBefore), derTime(notBefore.add(Duration(days: days)))]),
    _name(cn, org),
    ecPublicKeyToSpki(pub),
    derContext(3, derSeq([
      derSeq([
        derOid(_oidSubjectAltName),
        derOctets(derSeq([derTlv(0x82, san.codeUnits)])), // dNSName
      ]),
    ])),
  ]);
}

/// Self-signed certificate PEM for [pair]: CN/O «FreeKmusic», DNS SAN `localhost`, 20 years.
String selfSignedCertificatePem(AsymmetricKeyPair<ECPublicKey, ECPrivateKey> pair, {DateTime? notBefore}) {
  final tbs = tbsSelfSigned(pair.publicKey,
      cn: 'FreeKmusic', org: 'FreeKmusic', notBefore: notBefore ?? DateTime.now(), days: 365 * 20, san: 'localhost');
  final sig = ecSignDer(pair.privateKey, tbs);
  return pemEncode(
    'CERTIFICATE',
    derSeq([tbs, derSeq([derOid(_oidEcdsaSha256), derNull()]), derBitString(sig)]),
  );
}

/// The public key of a DER certificate (SubjectPublicKeyInfo is the 7th field, 6th without the version).
ECPublicKey certificatePublicKey(List<int> certDer) => _fmt('certificate', () {
      final tbs = parseDer(certDer).children.first.children;
      final i = tbs.first.tag == 0xA0 ? 6 : 5;
      return ecPublicKeyFromSpki(tbs[i].bytes);
    });
