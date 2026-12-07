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

/// Reads a SEC1 (`EC PRIVATE KEY`) or PKCS#8 (`PRIVATE KEY`) P-256 key.
ECPrivateKey ecPrivateKeyFromPem(String pem) {
  final (label, der) = pemDecode(pem);
  var seq = parseDer(der).children;
  if (label == 'PRIVATE KEY') seq = parseDer(seq[2].content).children; // PKCS#8 wraps the SEC1 structure
  if (seq.length < 3 || seq[0].intValue != BigInt.one) throw const FormatException('EC key: bad structure');
  return ECPrivateKey(seq[1].intValue, _curve);
}

/// SubjectPublicKeyInfo DER of [k].
Uint8List ecPublicKeyToSpki(ECPublicKey k) => derSeq([
      derSeq([derOid(_oidEcPublicKey), derOid(_oidP256)]),
      derBitString(k.Q!.getEncoded(false)),
    ]);

ECPublicKey ecPublicKeyFromSpki(List<int> der) {
  final n = parseDer(der).children;
  final point = n[1].content.sublist(1); // after the «unused bits» byte
  final q = _curve.curve.decodePoint(point);
  if (q == null) throw const FormatException('EC key: bad point');
  return ECPublicKey(q, _curve);
}

/// ECDSA over SHA-256, the signature as DER `SEQUENCE { r, s }`.
Uint8List ecSignDer(ECPrivateKey key, Uint8List data) {
  final s = Signer(_sha256Ecdsa) as ECDSASigner
    ..init(true, ParametersWithRandom(PrivateKeyParameter<ECPrivateKey>(key), _secureRandom()));
  final sig = s.generateSignature(data) as ECSignature;
  return derSeq([derInt(sig.r), derInt(sig.s)]);
}

bool ecVerifyDer(ECPublicKey key, Uint8List data, List<int> signature) {
  try {
    final rs = parseDer(signature).children;
    final v = Signer(_sha256Ecdsa) as ECDSASigner..init(false, PublicKeyParameter<ECPublicKey>(key));
    return v.verifySignature(data, ECSignature(rs[0].intValue, rs[1].intValue));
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
ECPublicKey certificatePublicKey(List<int> certDer) {
  final tbs = parseDer(certDer).children.first.children;
  final i = tbs.first.tag == 0xA0 ? 6 : 5;
  return ecPublicKeyFromSpki(tbs[i].bytes);
}
