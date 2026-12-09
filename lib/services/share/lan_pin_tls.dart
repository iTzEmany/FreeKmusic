import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

import '../net/http_factory.dart';
import 'device_identity.dart';

/// PIN mode over HTTPS (D-868). The PIN never travels: the client proves it with
/// `HMAC-SHA256(PIN, "pin-v1|nonce|serverFp")` where `nonce` is fresh from the server and `serverFp` is the
/// certificate fingerprint the client saw. The client sends the proof only on a connection whose certificate matches the one of the nonce call, so a relay
/// that swaps certificates gets nothing. Known limit: the nonce call trusts the first certificate it sees, so an active
/// relay answering both calls with its own certificate gets a proof it can brute-force offline (6 digits, no LanGuard).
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
  PinSessions({required this.pin, required this.fingerprint, Random? random, DateTime Function()? now, this.maxEntries = 64, this.maxPerIp = 4})
      : _random = random ?? Random.secure(),
        _now = now ?? DateTime.now;

  final String pin, fingerprint;
  final int maxEntries, maxPerIp;
  final Random _random;
  final DateTime Function() _now;
  static const nonceTtl = Duration(seconds: 30);
  final _nonces = <String, ({DateTime until, String who})>{}; // insertion order = age
  final _tokens = <String>{};

  String _rand() => base64Url.encode(List.generate(16, (_) => _random.nextInt(256)));

  /// Bounded per [who] and in total, so one flooder only evicts its own nonces first.
  String issueNonce([String who = '']) {
    final n = _rand();
    _nonces[n] = (until: _now().add(nonceTtl), who: who);
    final mine = [for (final e in _nonces.entries) if (e.value.who == who) e.key];
    for (final k in mine.take(max(0, mine.length - maxPerIp))) {
      _nonces.remove(k);
    }
    while (_nonces.length > maxEntries) {
      _nonces.remove(_nonces.keys.first);
    }
    return n;
  }

  /// Whether [nonce] was issued and has not expired or been spent (a stale one is not a PIN failure).
  bool isLive(String? nonce) {
    final e = nonce == null ? null : _nonces[nonce];
    return e != null && !_now().isAfter(e.until);
  }

  /// A token when [proof] is right for a nonce not used before (the nonce is spent either way), else null.
  String? login(String? nonce, String? proof) {
    final e = nonce == null ? null : _nonces.remove(nonce);
    if (e == null || proof == null || _now().isAfter(e.until)) return null;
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
/// (`wrongPin` 401, `blocked` 429, `failed` when the certificate differs between the calls: the later calls accept
/// only the certificate of the first, so no proof is ever sent to another one). A stale nonce (409) is retried once.
Future<PinSession> pinLogin(Dio base, String host, int tlsPort, String pin) async {
  String? seen;
  var mismatch = false;
  Dio dio() => cloneDio(base, badCertificate: (cert, h, p) {
        final f = DeviceIdentity.fingerprintOfDer(cert.der);
        seen ??= f; // first sight: what counts is the fingerprint inside the proof
        if (f == seen) return true;
        mismatch = true;
        return false;
      });
  Future<Response<Object?>> call(String method, String path, Object? data) async {
    final d = dio();
    try {
      return await d.request<Object?>('https://$host:$tlsPort$path', data: data, options: Options(method: method, contentType: data == null ? null : 'application/json'));
    } on DioException {
      throw PinLoginException(mismatch ? PinLoginError.failed : PinLoginError.unreachable);
    } finally {
      d.close(force: true);
    }
  }

  for (var attempt = 0; attempt < 2; attempt++) {
    final n = await call('GET', '/pin/nonce', null);
    if (n.statusCode == 429) throw const PinLoginException(PinLoginError.blocked);
    final nonce = n.data is Map ? (n.data as Map)['nonce'] : null;
    final fp = seen;
    if (n.statusCode != 200 || nonce is! String || fp == null) throw const PinLoginException(PinLoginError.failed);
    final r = await call('POST', '/pin/auth', jsonEncode({'nonce': nonce, 'proof': pinProof(pin, nonce, fp)}));
    if (r.statusCode == 409) continue;
    if (r.statusCode == 401) throw const PinLoginException(PinLoginError.wrongPin);
    if (r.statusCode == 429) throw const PinLoginException(PinLoginError.blocked);
    final token = r.data is Map ? (r.data as Map)['token'] : null;
    if (r.statusCode != 200 || token is! String || seen != fp) throw const PinLoginException(PinLoginError.failed);
    return PinSession(host, tlsPort, token, fp);
  }
  throw const PinLoginException(PinLoginError.failed);
}
