import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../../core/app_log.dart';
import 'continue_snapshot.dart';
import 'discovery.dart' show Peer;
import 'lan_client.dart';
import 'offer_node.dart' show callerFingerprint;

enum ContinueFailure { unreachable, refused, timeout, jam, busy, outdated, nothingPlaying }

class ContinueException implements Exception {
  const ContinueException(this.failure);

  final ContinueFailure failure;

  @override
  String toString() => 'ContinueException($failure)';
}

/// Longest a route works for its caller; then the lock is freed and the answer is an error, so a hung player
/// never keeps the device «busy» for good.
const kContinueServeTimeout = Duration(seconds: 20);

/// What the hub asks of the device when a `/continue` call comes in. The controller registers itself on the hub
/// (not the other way round: the hub reading the controller would be a provider cycle).
abstract class ContinueHost {
  bool get jamActive;
  Future<ContinueSnapshot?> currentSnapshot();

  /// [callerFp] is the fingerprint of the sender, to name it in the arrival notice.
  Future<bool> acceptTake(ContinueSnapshot s, String callerFp);
  Future<void> handleRelease(String callerFp);
}

/// Key of `/hello` that says a device speaks «Continua qui»; absent on older versions.
const kContinueCapability = 'continue';

/// The «Continua qui» routes, mounted at `/continue` on the HTTPS server only; every call needs a signer that
/// is one of **my** devices (403 otherwise).
///
/// * `GET /state` — `{snapshot}`: what plays here, `null` when nothing does.
/// * `POST /take` — the snapshot to continue here; answers only when [onTake] said it plays (true) or not (422).
/// * `POST /release` — «I play it now»: [onRelease] pauses here.
///
/// With a Jam active here the answer is 409 `jam`; one handover at a time (take/release), the other gets 409 `busy`.
Handler buildContinueRouter({
  required bool Function(String fp) isMine,
  required bool Function() jamActive,
  required Future<ContinueSnapshot?> Function() snapshot,
  required Future<bool> Function(ContinueSnapshot s, String callerFp) onTake,
  required Future<void> Function(String callerFp) onRelease,
  Duration timeout = kContinueServeTimeout,
}) {
  Response json(int code, Object body) =>
      Response(code, body: jsonEncode(body), headers: {'content-type': 'application/json'});

  var busy = false;
  // [body] runs only when the caller is mine, no Jam is on and no other handover is under way.
  Future<Response> guarded(Request r, Future<Response> Function(String fp) body,
      {bool exclusive = false}) async {
    final fp = callerFingerprint(r);
    if (fp == null || !isMine(fp)) return json(403, {'error': 'not mine'});
    if (jamActive()) return json(409, {'error': 'jam'});
    if (busy && exclusive) return json(409, {'error': 'busy'});
    if (exclusive) busy = true;
    try {
      return await body(fp).timeout(timeout);
    } on ContinueException catch (e) {
      return json(409, {'error': e.failure == ContinueFailure.jam ? 'jam' : 'busy'});
    } catch (e, st) {
      AppLog.w('continue: handover failed', e, st);
      return json(500, {'error': 'failed'});
    } finally {
      if (exclusive) busy = false;
    }
  }

  final router = Router();
  router.get('/state', (Request r) => guarded(r, (fp) async {
        final ContinueSnapshot? s;
        try {
          s = await snapshot();
        } catch (e, st) {
          AppLog.w('continue: could not read what plays', e, st);
          return json(500, {'error': 'failed'});
        }
        return json(200, {'snapshot': s?.toJson()});
      }));
  router.post('/take', (Request r) => guarded(exclusive: true, r, (fp) async {
        final Object? body;
        try {
          body = jsonDecode(await r.readAsString());
        } on FormatException {
          return json(400, {'error': 'bad json'});
        }
        final s = ContinueSnapshot.fromJson(body is Map ? body['snapshot'] : null);
        if (s == null) return json(400, {'error': 'bad request'});
        return await onTake(s, fp) ? json(200, {'ok': true}) : json(422, {'error': 'not playing'});
      }));
  router.post('/release', (Request r) => guarded(exclusive: true, r, (fp) async {
        await onRelease(fp);
        return json(200, {'ok': true});
      }));
  return router.call;
}

/// The initiator side: always over HTTPS, signed and pinned to [pin] (the saved fingerprint of the device).
class ContinueClient {
  ContinueClient(this._client);

  final LanClient _client;

  Future<Map<String, dynamic>> _call(Peer peer, String? pin, String method, String path, [Map<String, Object?>? body]) async {
    final tls = peer.tlsPort;
    if (tls == null) throw const ContinueException(ContinueFailure.outdated);
    final SecureReply r;
    try {
      r = method == 'GET'
          ? await _client.secureGet(peer.host, tls, '/continue$path', pin: pin)
          : await _client.securePost(peer.host, tls, '/continue$path', body ?? const {}, pin: pin);
    } on LanException catch (e) {
      AppLog.w('continue: $path failed (${e.error})');
      throw const ContinueException(ContinueFailure.unreachable);
    }
    final j = r.json;
    switch (r.status) {
      case 200:
        if (j != null) return j;
      case 403 || 413 || 422:
        throw const ContinueException(ContinueFailure.refused);
      case 404:
        throw const ContinueException(ContinueFailure.outdated);
      case 409:
        throw ContinueException(j?['error'] == 'jam' ? ContinueFailure.jam : ContinueFailure.busy);
    }
    throw const ContinueException(ContinueFailure.unreachable);
  }

  /// What plays on [peer], or null when nothing does.
  Future<ContinueSnapshot?> state(Peer peer, {String? pin}) async {
    final j = await _call(peer, pin, 'GET', '/state');
    if (j['snapshot'] == null) return null;
    return ContinueSnapshot.fromJson(j['snapshot']) ?? (throw const ContinueException(ContinueFailure.unreachable));
  }

  /// Returns when [peer] plays [s].
  Future<void> take(Peer peer, ContinueSnapshot s, {String? pin}) =>
      _call(peer, pin, 'POST', '/take', {'snapshot': s.toJson()});

  Future<void> release(Peer peer, {String? pin}) => _call(peer, pin, 'POST', '/release');

  /// Whether [peer] announces «Continua qui» in `/hello`.
  /// Throws [ContinueFailure.unreachable] when it does not answer (not the same as an old version).
  Future<bool> capable(Peer peer) async {
    try {
      return (await _client.hello(peer.host, peer.port)).continueHere;
    } on LanException {
      throw const ContinueException(ContinueFailure.unreachable);
    }
  }
}
