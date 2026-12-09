import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';

import '../../core/app_log.dart';
import '../net/ranged_file_response.dart';
import '../../data/sync/track_meta.dart';
import 'device_identity.dart';
import 'lan_pin_tls.dart';

export '../net/ranged_file_response.dart' show RangeResult, parseRange;

/// One shared track. The client only ever sees [id]; [path] stays server-side.
class ShareEntry {
  const ShareEntry({
    required this.id,
    required this.path,
    required this.title,
    this.artist,
    this.album,
    required this.sizeBytes,
    required this.durationMs,
    required this.ext,
    this.coverPath,
    this.meta,
    this.streamKey,
    this.shadow = false,
  });

  final int id;
  final String path;
  final String title;
  final String? artist, album, coverPath;
  final int sizeBytes, durationMs;
  final String ext;

  /// Built once from the library row; travels with the track.
  final TrackMeta? meta;

  /// `<source>:<id>` of a saved stream: there is no file, only the key and metadata travel (D-674).
  final String? streamKey;

  /// A stream that is not saved here (shadow row of a playlist, D-761); travels only with the playlist.
  final bool shadow;

  Map<String, Object?> toManifestJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'sizeBytes': sizeBytes,
        'durationMs': durationMs,
        'ext': ext,
        if (meta != null) 'meta': meta!.toJson(),
      };
}

typedef ShareInfo = ({String host, int port, String pin});

class _Strikes {
  int count = 0;
  DateTime last;
  DateTime? blockedUntil;
  _Strikes(this.last);
}

class LanGuard {
  LanGuard({
    required this.pin,
    this.maxFailures = 5,
    this.blockFor = const Duration(seconds: 60),
    this.maxTracked = 1024,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final String pin;
  final int maxFailures;
  final Duration blockFor;

  /// Hard cap of the per-IP table (F-104): past it the oldest failure-only entries go first, a blocked IP last.
  final int maxTracked;
  final DateTime Function() _now;
  final _strikes = <String, _Strikes>{}; // insertion order = age

  int get trackedCount => _strikes.length;

  bool isBlocked(String ip) {
    final s = _strikes[ip];
    final until = s?.blockedUntil;
    if (until == null) return false;
    if (_now().isAfter(until)) {
      _strikes.remove(ip);
      return false;
    }
    return true;
  }

  /// True when [given] is the right PIN; counts failures per IP.
  bool check(String ip, String? given) =>
      attempt(ip, given != null && given.length == pin.length && constantTimeEquals(given, pin));

  /// Records one attempt of [ip] (already judged by the caller): false when blocked or [ok] is false.
  bool attempt(String ip, bool ok) {
    if (isBlocked(ip)) return false;
    if (ok) {
      _strikes.remove(ip);
      return true;
    }
    final now = _now();
    var s = _strikes.remove(ip); // re-inserted at the end
    // A failure older than the window no longer counts.
    if (s == null || now.difference(s.last) > blockFor) s = _Strikes(now);
    s.last = now;
    s.count++;
    if (s.count >= maxFailures) s.blockedUntil = now.add(blockFor);
    _strikes[ip] = s;
    if (_strikes.length > maxTracked) _prune(now);
    return false;
  }

  void _prune(DateTime now) {
    _strikes.removeWhere((_, s) => s.blockedUntil == null ? now.difference(s.last) > blockFor : now.isAfter(s.blockedUntil!));
    // Still over the cap: oldest failure-only entries, then (hard cap) the oldest blocked.
    for (final blocked in [false, true]) {
      for (final k in [for (final e in _strikes.entries) if ((e.value.blockedUntil != null) == blocked) e.key]) {
        if (_strikes.length <= maxTracked) return;
        _strikes.remove(k);
      }
    }
  }
}

/// Builds the request handler (kept separate from the socket for testing).
Handler buildShareHandler({
  required List<ShareEntry> entries,
  required LanGuard guard,
  required String deviceName,
  void Function()? onActivity,
  String Function(Request)? clientIp,
  PinSessions? sessions,
  int? tlsPort,
  String? fingerprint,
}) {
  // The PIN browse mode serves files only: a stream entry has none.
  entries = [for (final e in entries) if (e.streamKey == null) e];
  final byId = {for (final e in entries) e.id: e};
  final router = Router();

  String ip(Request r) {
    if (clientIp != null) return clientIp(r);
    final info = r.context['shelf.io.connection_info'];
    return info is HttpConnectionInfo ? info.remoteAddress.address : 'unknown';
  }

  Response? denied(Request r) {
    final who = ip(r);
    if (guard.isBlocked(who)) {
      AppLog.w('share: $who blocked');
      return Response(429, body: 'blocked');
    }
    // Over HTTPS (sessions set) the PIN is proven by `/pin/auth`; requests carry the session token it returned.
    final ok = sessions == null
        ? guard.check(who, r.headers['x-pin'])
        : guard.attempt(who, sessions.validToken(r.headers[kPinSessionHeader]));
    if (!ok) {
      AppLog.w('share: $who bad PIN for ${r.url.path}');
      return Response(401, body: 'unauthorized');
    }
    return null;
  }

  router.get('/hello', (Request r) {
    return Response.ok(
      // `tlsPort` tells a new client that PIN mode over HTTPS exists (1.9.0 servers do not send it).
      jsonEncode({'app': 'codecore', 'name': deviceName, 'v': 1, 'tlsPort': ?tlsPort, 'fingerprint': ?fingerprint}),
      headers: {'content-type': 'application/json'},
    );
  });

  if (sessions != null) {
    router.get('/pin/nonce', (Request r) {
      if (guard.isBlocked(ip(r))) return Response(429, body: 'blocked');
      return Response.ok(jsonEncode({'nonce': sessions.issueNonce(ip(r))}), headers: {'content-type': 'application/json'});
    });
    router.post('/pin/auth', (Request r) async {
      final who = ip(r);
      if (guard.isBlocked(who)) return Response(429, body: 'blocked');
      // The body is a nonce and a proof: 4 KB is plenty, more is refused before it is read in full.
      final len = r.contentLength;
      if (len != null && len > 4096) return Response(413, body: 'too large');
      final bytes = <int>[];
      await for (final c in r.read()) {
        bytes.addAll(c);
        if (bytes.length > 4096) return Response(413, body: 'too large');
      }
      Object? j;
      try {
        j = jsonDecode(utf8.decode(bytes));
      } on FormatException {
        j = null;
      }
      final m = j is Map ? j : const {};
      final nonce = m['nonce'], proof = m['proof'];
      if (!sessions.isLive(nonce is String ? nonce : null)) return Response(409, body: 'stale nonce');
      final token = sessions.login(nonce is String ? nonce : null, proof is String ? proof : null);
      if (!guard.attempt(who, token != null)) {
        AppLog.w('share: $who bad PIN proof');
        return Response(guard.isBlocked(who) ? 429 : 401, body: 'unauthorized');
      }
      return Response.ok(jsonEncode({'token': token}), headers: {'content-type': 'application/json'});
    });
  }

  router.get('/manifest', (Request r) {
    final d = denied(r);
    if (d != null) return d;
    return Response.ok(
      jsonEncode([for (final e in entries) e.toManifestJson()]),
      headers: {'content-type': 'application/json'},
    );
  });

  router.get('/file/<id>', (Request r, String id) async {
    final d = denied(r);
    if (d != null) return d;
    final entry = _lookup(byId, id);
    if (entry == null) return Response.notFound('not found');
    final file = File(entry.path);
    if (!await file.exists()) return Response.notFound('not found');
    AppLog.i('share: ${ip(r)} file ${entry.id} range=${r.headers['range']}');
    return rangedFileResponse(r, file);
  });

  router.get('/cover/<id>', (Request r, String id) async {
    final d = denied(r);
    if (d != null) return d;
    final entry = _lookup(byId, id);
    final cover = entry?.coverPath;
    if (entry == null || cover == null) return Response.notFound('not found');
    final file = File(cover);
    if (!await file.exists()) return Response.notFound('not found');
    return Response.ok(file.openRead(), headers: {
      'content-type': cover.endsWith('.png') ? 'image/png' : 'image/jpeg',
      'content-length': '${await file.length()}',
    });
  });

  return const Pipeline()
      .addMiddleware((inner) => (Request r) {
            onActivity?.call();
            return inner(r);
          })
      .addHandler(router.call);
}

ShareEntry? _lookup(Map<int, ShareEntry> byId, String raw) {
  final id = int.tryParse(raw);
  return id == null ? null : byId[id];
}

class LanServer {
  LanServer({this.idleTimeout = const Duration(minutes: 10)});

  final Duration idleTimeout;
  HttpServer? _server, _secure;
  Timer? _idle;
  void Function()? onIdleStop;

  bool get running => _server != null;

  static String generatePin([Random? random]) {
    final r = random ?? Random.secure();
    return List.generate(6, (_) => r.nextInt(10)).join();
  }

  Future<ShareInfo> start({
    required List<ShareEntry> entries,
    required String host,
    required String deviceName,
    DeviceIdentity? identity,
  }) async {
    await stop();
    final pin = generatePin();
    // One guard for both ports: brute force counts the same over HTTP and HTTPS.
    final guard = LanGuard(pin: pin);
    Handler handler({PinSessions? sessions, int? tlsPort}) => buildShareHandler(
          entries: entries,
          guard: guard,
          deviceName: deviceName,
          onActivity: _touch,
          sessions: sessions,
          tlsPort: tlsPort,
          fingerprint: identity?.fingerprint,
        );
    // Bound to all interfaces only while sharing. HTTPS first: the plain /hello announces its port. Without an
    // identity (could not be made) it is plain HTTP only, as in 1.9.0.
    if (identity != null) {
      try {
        _secure = await HttpServer.bindSecure(InternetAddress.anyIPv4, 0, identity.context());
        io.serveRequests(_secure!, handler(sessions: PinSessions(pin: pin, fingerprint: identity.fingerprint)));
      } on Object catch (e, st) {
        _secure = null;
        AppLog.w('share: HTTPS not started, plain HTTP only', e, st);
      }
    }
    final server = await io.serve(handler(tlsPort: _secure?.port), InternetAddress.anyIPv4, 0);
    _server = server;
    _touch();
    AppLog.i('share: started on port ${server.port}');
    return (host: host, port: server.port, pin: pin);
  }

  void _touch() {
    _idle?.cancel();
    _idle = Timer(idleTimeout, () async {
      AppLog.i('share: idle timeout');
      await stop();
      onIdleStop?.call();
    });
  }

  Future<void> stop() async {
    _idle?.cancel();
    _idle = null;
    final s = _server, t = _secure;
    _server = _secure = null;
    await t?.close(force: true);
    if (s != null) {
      await s.close(force: true);
      AppLog.i('share: stopped');
    }
  }
}
