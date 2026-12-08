import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../../core/app_log.dart';
import '../net/ranged_file_response.dart';
import 'lan_server.dart';
import 'offer_models.dart';
import 'offer_node.dart' show callerFingerprint;

export 'offer_models.dart';
export 'offer_node.dart' show OfferNode, callerFingerprint, kCallerKey;


const offerTtl = Duration(minutes: 10);

/// [all] cut in runs of [size] (a playlist over the limit travels as several offers, D-762).
List<List<T>> splitParts<T>(List<T> all, [int size = maxOfferItems]) =>
    [for (var i = 0; i < all.length; i += size) all.sublist(i, min(i + size, all.length))];

/// True for addresses that can only live on a local network (never the
/// public Internet): RFC1918, link-local and (optionally) loopback.
bool isLocalNetworkAddress(String address, {bool allowLoopback = false}) {
  final a = InternetAddress.tryParse(address);
  if (a == null) return false;
  if (a.isLoopback) return allowLoopback;
  if (a.isLinkLocal) return true;
  final b = a.rawAddress;
  if (a.type == InternetAddressType.IPv4) {
    if (b[0] == 10) return true;
    if (b[0] == 172 && b[1] >= 16 && b[1] <= 31) return true;
    if (b[0] == 192 && b[1] == 168) return true;
    return false;
  }
  return b[0] & 0xFE == 0xFC; // fc00::/7 unique local
}

String newToken([Random? random]) {
  final r = random ?? Random.secure();
  return List.generate(16, (_) => r.nextInt(256))
      .map((v) => v.toRadixString(16).padLeft(2, '0'))
      .join();
}

enum OfferStatus { pending, accepted, declined, cancelled, expired, done, failed }

class IncomingOffer {
  IncomingOffer({
    required this.offerId,
    required this.fromId,
    required this.fromName,
    required this.fromHost,
    required this.fromPort,
    this.fromTlsPort,
    this.callerFingerprint,
    required this.token,
    required this.items,
    this.streams = const [],
    this.playlist,
    DateTime? receivedAt,
  }) : receivedAt = receivedAt ?? DateTime.now();

  final String offerId, fromId, fromName, fromHost, token;
  final int fromPort;

  /// HTTPS port of the sender, when it has one: answers go there.
  final int? fromTlsPort;

  /// The certificate fingerprint that signed the request (null if it was not
  /// signed): who the sender really is, whatever it calls itself.
  final String? callerFingerprint;

  /// Set by the hub: the signer is a paired device with the id it claims.
  bool trusted = false;
  final List<OfferItem> items;

  /// Saved streams of the offer: no file, so they are not in [items] nor in [received].
  final List<StreamOffer> streams;

  /// The playlist this offer (or one part of it) comes from; null for a plain offer.
  final OfferPlaylist? playlist;
  final DateTime receivedAt;
  OfferStatus status = OfferStatus.pending;
  int received = 0; // files already stored
  double fileProgress = 0; // 0..1 of the file in flight: a lone big file must not sit at «0/1» (F-1007)

  int get totalBytes => items.fold(0, (a, b) => a + b.sizeBytes);
}

class OutgoingOffer {
  OutgoingOffer({
    required this.offerId,
    required this.toId,
    required this.toName,
    required this.token,
    required this.entries,
    this.playlist,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String offerId, toId, toName, token;
  final Map<int, ShareEntry> entries;
  final OfferPlaylist? playlist;
  final DateTime createdAt;

  /// Last sign of life of this offer or of another part of its playlist: expiry counts from here, so a slow
  /// first part does not expire the parts waiting behind it (D-762).
  late DateTime touched = createdAt;
  OfferStatus status = OfferStatus.pending;

  bool get open =>
      status == OfferStatus.pending || status == OfferStatus.accepted;
}

/// Offer state plus the HTTP routes both roles need:
/// receiver: `POST /` (new offer), `POST /<id>/cancel`;
/// sender:   `POST /<id>/accept|decline|done`, `GET /<id>/file/<n>`.
/// Mounted under `/offer` by [OfferNode].
class OfferService {
  OfferService({
    required this.deviceId,
    required this.deviceName,
    DateTime Function()? now,
    this.allowLoopback = false,
    this.maxPendingIncoming = 5,
    this.maxOffersPerMinute = 5,
  }) : _now = now ?? DateTime.now;

  final String deviceId, deviceName;
  final bool allowLoopback;
  final int maxPendingIncoming, maxOffersPerMinute;
  final DateTime Function() _now;

  final incoming = <String, IncomingOffer>{};
  final outgoing = <String, OutgoingOffer>{};
  final _changes = StreamController<void>.broadcast();
  final _recent = <String, List<DateTime>>{}; // ip -> offer timestamps

  /// Asked only when the limits are hit: is this the next part of a playlist already being received (D-762)?
  bool Function(String fromId, String host, String? fingerprint, String key, int part, int parts)? acceptsPart;

  /// The sender withdrew a pending offer.
  void Function(IncomingOffer offer)? onCancelled;

  /// Fired when a new valid offer arrives (the UI asks the user).
  void Function(IncomingOffer offer)? onIncoming;

  Stream<void> get changes => _changes.stream;

  bool get hasOpenOutgoing {
    expire();
    return outgoing.values.any((o) => o.open);
  }

  /// Marks [o] and the other parts of its playlist as alive now.
  void _touch(OutgoingOffer o) {
    final now = _now(), key = o.playlist?.key;
    for (final x in outgoing.values) {
      if (identical(x, o) || (key != null && x.playlist?.key == key)) x.touched = now;
    }
  }

  void notify() {
    if (!_changes.isClosed) _changes.add(null);
  }

  void dispose() => _changes.close();

  void expire() {
    final limit = _now().subtract(offerTtl);
    for (final o in outgoing.values) {
      if (o.open && o.touched.isBefore(limit)) o.status = OfferStatus.expired;
    }
    for (final o in incoming.values) {
      if (o.status == OfferStatus.pending && o.receivedAt.isBefore(limit)) {
        o.status = OfferStatus.expired;
      }
    }
  }

  // ---- sender side -------------------------------------------------------

  OutgoingOffer createOutgoing({
    required String toId,
    required String toName,
    required List<ShareEntry> entries,
    ({String key, String name, int part, int parts})? playlist,
  }) {
    final byId = {for (final e in entries) e.id: e};
    final offer = OutgoingOffer(
      offerId: newToken(),
      toId: toId,
      toName: toName,
      token: newToken(),
      entries: byId,
      playlist: playlist == null
          ? null
          : OfferPlaylist(
              key: playlist.key,
              name: playlist.name,
              part: playlist.part,
              parts: playlist.parts,
              order: [
                for (final e in byId.values)
                  if (e.streamKey != null) (item: null, stream: e.streamKey) else (item: e.id, stream: null),
              ],
              shadow: [
                for (final e in byId.values)
                  if (e.shadow && e.streamKey != null)
                    StreamOffer(
                        key: e.streamKey!,
                        title: e.title,
                        artist: e.artist,
                        album: e.album,
                        durationMs: e.durationMs,
                        meta: e.meta,
                        shadow: true),
              ],
            ),
      createdAt: _now(),
    );
    outgoing[offer.offerId] = offer;
    notify();
    return offer;
  }

  Map<String, Object?> offerPayload(OutgoingOffer o, int port, {int? tlsPort}) => {
        'offerId': o.offerId,
        'fromId': deviceId,
        'fromName': deviceName,
        'port': port,
        'tlsPort': ?tlsPort,
        'token': o.token,
        'items': [
          for (final e in o.entries.values)
            if (e.streamKey == null)
              OfferItem(
                id: e.id,
                title: e.title,
                artist: e.artist,
                album: e.album,
                sizeBytes: e.sizeBytes,
                ext: e.ext,
                meta: e.meta,
                hasCover: e.coverPath != null,
              ).toJson(),
        ],
        // Optional: an older receiver ignores it and sees only the files.
        if (o.entries.values.any((e) => e.streamKey != null && !e.shadow))
          'streams': [
            for (final e in o.entries.values)
              if (e.streamKey != null && !e.shadow)
                StreamOffer(
                  key: e.streamKey!,
                  title: e.title,
                  artist: e.artist,
                  album: e.album,
                  durationMs: e.durationMs,
                  meta: e.meta,
                ).toJson(),
          ],
        // Optional too: an older receiver sees only loose tracks.
        if (o.playlist != null) 'playlist': o.playlist!.toJson(),
      };

  // ---- HTTP ----------------------------------------------------------------

  String _ip(Request r, String Function(Request)? override) {
    if (override != null) return override(r);
    final info = r.context['shelf.io.connection_info'];
    return info is HttpConnectionInfo ? info.remoteAddress.address : 'unknown';
  }

  bool _tokenOk(String expected, String? given) {
    if (given == null || given.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < expected.length; i++) {
      diff |= expected.codeUnitAt(i) ^ given.codeUnitAt(i);
    }
    return diff == 0;
  }

  Router buildRouter({String Function(Request)? clientIp}) => Router()
    ..post('/', (Request r) => _onOffer(r, clientIp))
    ..post('/<id>/cancel', _onCancel)
    ..post('/<id>/accept', _onAccept)
    ..post('/<id>/decline', _onDecline)
    ..post('/<id>/done', _onDone)
    ..get('/<id>/cover/<n>', _onCover)
    ..get('/<id>/file/<n>', _onFile);

  /// Receiver: someone offers files.
  Future<Response> _onOffer(Request r, String Function(Request)? clientIp) async {
    final ip = _ip(r, clientIp);
    if (!isLocalNetworkAddress(ip, allowLoopback: allowLoopback)) {
      AppLog.w('offer: refused non-local $ip');
      return Response.forbidden('local network only');
    }
    expire();
    final times = _recent.putIfAbsent(ip, () => []);
    final cutoff = _now().subtract(const Duration(minutes: 1));
    times.removeWhere((t) => t.isBefore(cutoff));
    final pending =
        incoming.values.where((o) => o.status == OfferStatus.pending).length;
    final limited = times.length >= maxOffersPerMinute || pending >= maxPendingIncoming;
    Object? body;
    // Over the limits only the next part of a playlist already being received gets in (D-762).
    var exempt = false;
    try {
      body = jsonDecode(await r.readAsString());
      final b = body;
      final pl = b is Map ? b['playlist'] : null;
      if (limited && b is Map && pl is Map) {
        final fromId = b['fromId'], key = pl['key'], part = pl['part'], parts = pl['parts'];
        exempt = fromId is String &&
            key is String &&
            part is int &&
            parts is int &&
            (acceptsPart?.call(fromId, ip, callerFingerprint(r), key, part, parts) ?? false);
      }
    } on FormatException {
      return limited ? Response(429, body: 'too many offers') : Response(400, body: 'bad json');
    }
    if (limited && !exempt) return Response(429, body: 'too many offers');
    if (body is! Map) return Response(400, body: 'bad request');
    final offerId = body['offerId'], fromId = body['fromId'];
    final fromName = body['fromName'], port = body['port'];
    final token = body['token'], rawItems = body['items'];
    final tlsRaw = body['tlsPort'];
    // Optional and lenient: a bad entry is skipped, an absent list is no streams.
    final rawStreams = body['streams'];
    final streams = <StreamOffer>[
      if (rawStreams is List)
        for (final raw in rawStreams.take(maxOfferItems))
          ?StreamOffer.tryParse(raw),
    ];
    final tlsPort = tlsRaw is int && tlsRaw > 0 && tlsRaw < 65536 ? tlsRaw : null;
    if (offerId is! String ||
        fromId is! String ||
        fromName is! String ||
        port is! int ||
        token is! String ||
        rawItems is! List ||
        offerId.isEmpty ||
        offerId.length > 64 ||
        token.length < 8 ||
        token.length > 64 ||
        port < 1 ||
        port > 65535 ||
        rawItems.length + streams.length > maxOfferItems) {
      return Response(400, body: 'bad request');
    }
    final items = <OfferItem>[];
    for (final raw in rawItems) {
      final it = OfferItem.tryParse(raw);
      if (it != null) items.add(it);
    }
    if (items.length != rawItems.length) {
      return Response(400, body: 'invalid items');
    }
    // Optional and lenient: a bad field is no playlist, the offer stays valid.
    final playlist = OfferPlaylist.tryParse(
      body['playlist'],
      itemIds: {for (final i in items) i.id},
      streamKeys: {for (final s in streams) s.key},
    );
    // Shadow rows exist only inside a valid playlist (D-761); the receiver sees them with the other streams.
    final shadow = playlist?.shadow ?? const <StreamOffer>[];
    if (rawItems.length + streams.length + shadow.length > maxOfferItems) return Response(400, body: 'bad request');
    if (rawItems.isEmpty && streams.isEmpty && shadow.isEmpty) return Response(400, body: 'bad request');
    if (incoming.containsKey(offerId)) {
      return Response(409, body: 'duplicate');
    }
    if (!exempt) times.add(_now());
    final offer = IncomingOffer(
      offerId: offerId,
      fromId: fromId,
      // The name is only a label; it is shown, never trusted.
      fromName: fromName.length > 60 ? fromName.substring(0, 60) : fromName,
      // Where to pull from: the observed address, not a claimed one.
      fromHost: ip,
      fromPort: port,
      fromTlsPort: tlsPort,
      callerFingerprint: callerFingerprint(r),
      token: token,
      items: items,
      streams: [...streams, ...shadow],
      playlist: playlist,
      receivedAt: _now(),
    );
    incoming[offerId] = offer;
    notify();
    AppLog.i('offer: ${items.length} items from $ip');
    onIncoming?.call(offer);
    return Response(202,
        body: jsonEncode({'status': 'pending'}),
        headers: {'content-type': 'application/json'});
  }

  /// Receiver: the sender withdraws a pending offer.
  Response _onCancel(Request r, String id) {
    final o = incoming[id];
    if (o == null) return Response.notFound('not found');
    if (!_tokenOk(o.token, r.headers['x-token'])) {
      return Response(401, body: 'unauthorized');
    }
    if (o.status == OfferStatus.pending) {
      o.status = OfferStatus.cancelled;
      onCancelled?.call(o);
    }
    notify();
    return Response.ok('ok');
  }

  OutgoingOffer? _authorised(Request r, String id) {
    final o = outgoing[id];
    if (o == null || !_tokenOk(o.token, r.headers['x-token'])) return null;
    return o;
  }

  /// Sender: the receiver answers.
  Response _onAccept(Request r, String id) {
    expire();
    final o = _authorised(r, id);
    if (o == null) return Response(401, body: 'unauthorized');
    if (o.status != OfferStatus.pending) {
      return Response(409, body: 'not pending');
    }
    o.status = OfferStatus.accepted;
    _touch(o);
    notify();
    return Response.ok('ok');
  }

  Response _onDecline(Request r, String id) {
    final o = _authorised(r, id);
    if (o == null) return Response(401, body: 'unauthorized');
    if (o.status == OfferStatus.pending) o.status = OfferStatus.declined;
    notify();
    return Response.ok('ok');
  }

  Response _onDone(Request r, String id) {
    final o = _authorised(r, id);
    if (o == null) return Response(401, body: 'unauthorized');
    if (o.status == OfferStatus.accepted) o.status = OfferStatus.done;
    _touch(o);
    notify();
    return Response.ok('ok');
  }

  /// Sender: the cover of one item of an accepted offer.
  Future<Response> _onCover(Request r, String id, String n) async {
    expire();
    final o = _authorised(r, id);
    if (o == null) return Response(401, body: 'unauthorized');
    if (o.status != OfferStatus.accepted) {
      return Response.forbidden('offer not accepted');
    }
    _touch(o);
    final itemId = int.tryParse(n);
    final cover = itemId == null ? null : o.entries[itemId]?.coverPath;
    if (cover == null) return Response.notFound('not found');
    final file = File(cover);
    if (!await file.exists()) return Response.notFound('not found');
    return Response.ok(file.openRead(), headers: {
      'content-type': cover.endsWith('.png') ? 'image/png' : 'image/jpeg',
      'content-length': '${await file.length()}',
    });
  }

  /// Sender: stream one file of an accepted offer.
  Future<Response> _onFile(Request r, String id, String n) async {
    expire();
    final o = _authorised(r, id);
    if (o == null) return Response(401, body: 'unauthorized');
    if (o.status != OfferStatus.accepted) {
      return Response.forbidden('offer not accepted');
    }
    _touch(o);
    final itemId = int.tryParse(n);
    final entry = itemId == null ? null : o.entries[itemId];
    if (entry == null) return Response.notFound('not found');
    final file = File(entry.path);
    if (!await file.exists()) return Response.notFound('not found');
    return rangedFileResponse(r, file);
  }
}

/// The HTTP endpoint of this device while discovery/receiving is on.
/// Bound to all interfaces; every route refuses non-local peers.
