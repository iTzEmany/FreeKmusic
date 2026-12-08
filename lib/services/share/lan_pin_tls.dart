import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

import '../net/http_factory.dart';
import 'device_identity.dart';

/// PIN mode over HTTPS (D-868). The PIN never travels: the client proves it with
/// `HMAC-SHA256(PIN, "pin-v1|nonce|serverFp")` where `nonce` is fresh from the server and `serverFp` is the
/// certificate fingerprint the client saw. A relay with another certificate gets a proof for ITS fingerprint, useless
/// against the real server. Known limit: an active relay can brute-force a 6-digit PIN offline from the proof it got.
String pinProof(String pin, String nonce, String serverFp) =>
    Hmac(sha256, utf8.encode(pin)).convert(utf8.encode('pin-v1|$nonce|$serverFp')).toString();

/// Equal strings without stopping at the first difference.
bool constantTimeEquals(String a, String b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return diff == 0;
}

const kPinSessionHeader = 'x-pin-session';

/// The server's side: single-use nonces and the session tokens handed out for a right proof.
class PinSessions {
  PinSessions({required this.pin, required this.fingerprint, Random? random, DateTime Function()? now, this.maxEntries = 64})
      : _random = random ?? Random.secure(),
        _now = now ?? DateTime.now;

  final String pin, fingerprint;
  final int maxEntries;
  final Random _random;
  final DateTime Function() _now;
  static const nonceTtl = Duration(seconds: 30);
  final _nonces = <String, DateTime>{}; // insertion order = age
  final _tokens = <String>{};

  String _rand() => base64Url.encode(List.generate(16, (_) => _random.nextInt(256)));

  String issueNonce() {
    final n = _rand();
    _nonces[n] = _now().add(nonceTtl);
    while (_nonces.length > maxEntries) {
      _nonces.remove(_nonces.keys.first);
    }
    return n;
  }

  /// A token when [proof] is right for a nonce not used before (the nonce is spent either way), else null.
  String? login(String? nonce, String? proof) {
    final until = nonce == null ? null : _nonces.remove(nonce);
    if (until == null || proof == null || _now().isAfter(until)) return null;
    if (!constantTimeEquals(proof, pinProof(pin, nonce!, fingerprint))) return null;
    final t = _rand();
    _tokens.add(t);
    while (_tokens.length > maxEntries) {
      _tokens.remove(_tokens.first);
    }
    return t;
  }

  bool validToken(String? token) => token != null && _tokens.any((t) => constantTimeEquals(t, token));
}

/// The client's side: the HTTPS endpoint of a PIN share, pinned to the certificate that took part in the proof.
class PinSession {
  const PinSession(this.host, this.tlsPort, this.token, this.fingerprint);

  final String host, token, fingerprint;
  final int tlsPort;

  Map<String, String> get headers => {kPinSessionHeader: token};
  String url(String path) => 'https://$host:$tlsPort$path';

  /// The caller owns it and closes it.
  Dio dio(Dio base, {Duration? receive}) => cloneDio(
        base,
        receive: receive,
        badCertificate: (cert, h, p) => DeviceIdentity.fingerprintOfDer(cert.der) == fingerprint,
      );
}

enum PinLoginError { unreachable, wrongPin, blocked, failed }

class PinLoginException implements Exception {
  const PinLoginException(this.error);
  final PinLoginError error;
}

/// Asks a nonce, proves the PIN against the fingerprint seen, returns the session. Throws [PinLoginException]
/// (`wrongPin` 401, `blocked` 429, `failed` when the certificate differs between the two calls).
Future<PinSession> pinLogin(Dio base, String host, int tlsPort, String pin) async {
  String? seen;
  Dio dio() => cloneDio(base, badCertificate: (cert, h, p) {
        seen = DeviceIdentity.fingerprintOfDer(cert.der);
        return true; // pinned right below: what counts is the fingerprint inside the proof
      });
  Future<Response<Object?>> call(String method, String path, Object? data) async {
    final d = dio();
    try {
      return await d.request<Object?>('https://$host:$tlsPort$path', data: data, options: Options(method: method, contentType: data == null ? null : 'application/json'));
    } on DioException {
      throw const PinLoginException(PinLoginError.unreachable);
    } finally {
      d.close(force: true);
    }
  }

  final n = await call('GET', '/pin/nonce', null);
  if (n.statusCode == 429) throw const PinLoginException(PinLoginError.blocked);
  final nonce = n.data is Map ? (n.data as Map)['nonce'] : null;
  final fp = seen;
  if (n.statusCode != 200 || nonce is! String || fp == null) throw const PinLoginException(PinLoginError.failed);
  final r = await call('POST', '/pin/auth', jsonEncode({'nonce': nonce, 'proof': pinProof(pin, nonce, fp)}));
  if (r.statusCode == 401) throw const PinLoginException(PinLoginError.wrongPin);
  if (r.statusCode == 429) throw const PinLoginException(PinLoginError.blocked);
  final token = r.data is Map ? (r.data as Map)['token'] : null;
  if (r.statusCode != 200 || token is! String || seen != fp) throw const PinLoginException(PinLoginError.failed);
  return PinSession(host, tlsPort, token, fp);
}
