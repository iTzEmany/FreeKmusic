import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../../core/app_log.dart';
import 'continue_leases.dart';
import 'continue_limits.dart';
import 'continue_snapshot.dart';
import 'discovery.dart' show Peer;
import 'lan_client.dart';
import '../net/ranged_file_response.dart';
import 'offer_models.dart' show callerFingerprint;

enum ContinueFailure { unreachable, refused, timeout, jam, busy, outdated, nothingPlaying, notRestored }

class ContinueException implements Exception {
  const ContinueException(this.failure);

  final ContinueFailure failure;

  @override
  String toString() => 'ContinueException($failure)';
}

/// What the hub asks of the device when a `/continue` call comes in. The controller registers itself on the hub
/// (not the other way round: the hub reading the controller would be a provider cycle).
abstract class ContinueHost {
  bool get jamActive;
  /// [leaseFor]: fingerprint of the arrival that will fetch the missing files; the snapshot then carries a lease.
  Future<ContinueSnapshot?> currentSnapshot({String? leaseFor});

  /// What plays here, light (no refs, no lease); null when nothing does.
  Future<ContinueNow?> nowPlaying();

  /// [callerFp] is the fingerprint of the sender, to name it in the arrival notice.
  Future<bool> acceptTake(ContinueSnapshot s, String callerFp, [String? callerHost]);
  Future<void> handleRelease(String callerFp);
}

/// `GET /continue/now`: what a device plays, in four fields. [key] is the same for the same song on any device.
class ContinueNow {
  const ContinueNow({required this.playing, required this.title, required this.artist, required this.key});

  final bool playing;
  final String title, artist, key;

  Map<String, Object> toJson() => {'playing': playing, 'title': title, 'artist': artist, 'trackKey': key};

  static ContinueNow? fromJson(Object? j) => j is Map && j['title'] is String && j['trackKey'] is String
      ? ContinueNow(
          playing: j['playing'] == true,
          title: j['title'] as String,
          artist: j['artist'] is String ? j['artist'] as String : '',
          key: j['trackKey'] as String)
      : null;
}

/// Identity of a track across devices: the stream key, else title and artist.
String continueTrackKey(String title, String? artist, String? streamKey) => streamKey ?? '$title\u0000${artist ?? ''}';

Future<ContinueNow?> _noNow() async => null;

/// The «Continua qui» routes, mounted at `/continue` on the HTTPS server only; every call needs a signer that
/// is one of **my** devices (403 otherwise).
///
/// * `GET /state` — `{snapshot}`: what plays here, `null` when nothing does.
/// * `GET /state/lan` — the same, with a lease for the caller to fetch the files it lacks (`lan`).
/// * `GET /now` — `{now}`: `{playing, title, artist, trackKey}` of the current track, `null` when nothing plays.
/// * `POST /take` — the snapshot to continue here; answers only when [onTake] said it plays (true) or not (422).
/// * `POST /release` — «I play it now»: [onRelease] pauses here.
///
/// With a Jam active here the answer is 409 `jam`; one handover at a time (take/release), the other gets 409 `busy`.
Handler buildContinueRouter({
  required bool Function(String fp) isMine,
  required bool Function() jamActive,
  required Future<ContinueSnapshot?> Function({String? leaseFor}) snapshot,
  Future<ContinueNow?> Function() now = _noNow,
  /// [callerHost]: the address the sender called from, to fetch its files when it is not discovered yet.
  required Future<bool> Function(ContinueSnapshot s, String callerFp, String? callerHost) onTake,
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
  Future<Response> state(Request r, {required bool lan}) => guarded(r, (fp) async {
        final ContinueSnapshot? s;
        try {
          s = await snapshot(leaseFor: lan ? fp : null);
        } catch (e, st) {
          AppLog.w('continue: could not read what plays', e, st);
          return json(500, {'error': 'failed'});
        }
        return json(200, {'snapshot': s?.toJson()});
      });
  router.get('/state', (Request r) => state(r, lan: false));
  router.get('/state/lan', (Request r) => state(r, lan: true));
  router.get('/now', (Request r) => guarded(r, (fp) async => json(200, {'now': (await now())?.toJson()})));
  router.post('/take', (Request r) => guarded(exclusive: true, r, (fp) async {
        final Object? body;
        try {
          body = jsonDecode(await r.readAsString());
        } on FormatException {
          return json(400, {'error': 'bad json'});
        }
        final s = ContinueSnapshot.fromJson(body is Map ? body['snapshot'] : null);
        if (s == null) return json(400, {'error': 'bad request'});
        final info = r.context['shelf.io.connection_info'];
        final host = info is HttpConnectionInfo ? info.remoteAddress.address : null;
        return await onTake(s, fp, host) ? json(200, {'ok': true}) : json(422, {'error': 'not playing'});
      }));
  router.post('/release', (Request r) => guarded(exclusive: true, r, (fp) async {
        await onRelease(fp);
        return json(200, {'ok': true});
      }));
  return router.call;
}

/// `GET /<lease>/file/<n>` on the plain HTTP node (the file stream is in clear like the Jam's, D-779): the file
/// of track `n` of the snapshot the lease was granted for, with `Range`. Wrong, expired or unknown lease 403;
/// `n` out of range, not servable or gone 404.
final _canonicalN = RegExp(r'^(0|[1-9]\d{0,5})$');

Handler buildContinueFileRouter(ContinueLeases leases) {
  final router = Router();
  router.get('/<lease>/file/<n>', (Request r, String lease, String n) async {
    final i = _canonicalN.hasMatch(n) ? int.parse(n) : null; // no 0x0, +0, 00, -0
    final found = leases.lookup(lease, r.headers[continueFileHeader], i ?? -1);
    final path = found.path;
    if (path == null) return Response(found.status, body: found.status == 403 ? 'forbidden' : 'not found');
    final file = File(path);
    if (!await file.exists()) return Response.notFound('not found');
    return rangedFileResponse(r, file, onServe: () => leases.served(lease));
  });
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

  /// What plays on [peer], or null when nothing does. [lan]: ask for a lease on its files too (a take).
  Future<ContinueSnapshot?> state(Peer peer, {String? pin, bool lan = false}) async {
    final j = await _call(peer, pin, 'GET', lan ? '/state/lan' : '/state');
    if (j['snapshot'] == null) return null;
    return ContinueSnapshot.fromJson(j['snapshot']) ?? (throw const ContinueException(ContinueFailure.unreachable));
  }

  /// What [peer] plays, or null when nothing does (light: the poll of the suggestion).
  Future<ContinueNow?> now(Peer peer, {String? pin}) async => ContinueNow.fromJson((await _call(peer, pin, 'GET', '/now'))['now']);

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

/// Asks [peer] to pause. A lost answer (no reply, or a timeout after [wait]) is asked once more: the release is
/// idempotent, also on 1.9.0, and giving up leaves its lease alive for nothing. A clear refusal is final; `busy`
/// on the second ask means the first one is still being handled there, so it is as good as done.
Future<void> releaseWithRetry(ContinueClient client, Peer peer, String? pin, Duration wait) async {
  try {
    return await client.release(peer, pin: pin).timeout(wait);
  } on Object catch (e) {
    final lost = e is TimeoutException || (e is ContinueException && e.failure == ContinueFailure.unreachable);
    if (!lost) rethrow;
    AppLog.w('continue: release not confirmed, asking again', e);
  }
  try {
    await client.release(peer, pin: pin).timeout(wait);
  } on ContinueException catch (e) {
    if (e.failure != ContinueFailure.busy) rethrow;
    AppLog.w('continue: the first release is still being handled there');
  }
}
