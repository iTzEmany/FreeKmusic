import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';

import '../../core/app_log.dart';
import '../../core/files/part_file.dart';
import '../../core/share/track_ref.dart';
import '../../core/text_utils.dart';
import '../net/http_factory.dart';
import '../../core/online/yt_types.dart' show DownloadProgress;
import 'device_identity.dart';
import 'lan_pin_tls.dart';
import 'offers.dart' show OfferItem;
import 'request_signing.dart';
import '../../data/sync/track_meta.dart';

class RemoteInfo {
  const RemoteInfo(this.name, {this.tlsPort, this.fingerprint, this.continueHere = false, this.moveHere = false});

  final String name;

  /// Set when the device answers over HTTPS too (version 3).
  final int? tlsPort;
  final String? fingerprint;

  /// The device speaks «Continua qui» (`continue` key of `/hello`).
  final bool continueHere;

  /// The device speaks the move (`move` key of `/hello`).
  final bool moveHere;
}

class RemoteTrack {
  const RemoteTrack({
    required this.id,
    required this.title,
    this.artist,
    this.album,
    required this.sizeBytes,
    required this.durationMs,
    required this.ext,
    this.meta,
  });

  factory RemoteTrack.fromJson(Map<String, dynamic> j) {
    // Same type and length checks as a track reference.
    final ref = TrackRef.tryParse({'title': j['title'], 'artist': j['artist']});
    if (ref == null) throw const FormatException('malformed track');
    return RemoteTrack._(j, ref);
  }

  factory RemoteTrack._(Map<String, dynamic> j, TrackRef ref) => RemoteTrack(
        id: j['id'] as int,
        title: ref.title,
        artist: ref.artist,
        album: j['album'] as String?,
        sizeBytes: (j['sizeBytes'] as num?)?.toInt() ?? 0,
        durationMs: (j['durationMs'] as num?)?.toInt() ?? 0,
        ext: j['ext'] as String? ?? 'mp3',
        meta: TrackMeta.tryParse(j['meta']),
      );

  final int id;
  final String title;
  final String? artist, album;
  final int sizeBytes, durationMs;
  final String ext;
  final TrackMeta? meta;

  /// `Artist - Title` (sanitised); used for the received file name.
  String get baseName => sanitizeFileName(
      artist == null || artist!.isEmpty ? title : '$artist - $title');
}

enum LanError { unreachable, wrongPin, blocked, notCodecore, failed, identityChanged }

class LanException implements Exception {
  const LanException(this.error);

  final LanError error;

  @override
  String toString() => 'LanException($error)';
}

/// The handshake failed because the certificate was not the pinned one.
bool _isCertificateRefusal(DioException e) =>
    e.type == DioExceptionType.badCertificate || e.error is HandshakeException || e.error is TlsException;

/// The answer to a [LanClient.securePost], with the certificate the server
/// really presented.
class SecureReply {
  const SecureReply(this.status, this.json, this.seenFingerprint);

  final int status;
  final Map<String, dynamic>? json;
  final String? seenFingerprint;
}

const maxOfferCoverBytes = 5 * 1024 * 1024;

/// Absolute ceiling of one received file: no song is this big, so a peer declaring more is refused (F-106).
const maxReceiveBytes = 2 * 1024 * 1024 * 1024;

/// A received stream is bigger than it declared, or than [maxReceiveBytes]: the transfer is cut and the `.part` removed.
class ReceiveTooLarge implements Exception {
  const ReceiveTooLarge(this.limit);

  final int limit;

  @override
  String toString() => 'ReceiveTooLarge(limit $limit)';
}

class LanClient {
  LanClient({Dio? dio, this.identity})
      : _dio = dio ??
            newDio(receive: const Duration(seconds: 30), validateStatus: acceptAnyStatus);

  final Dio _dio;

  /// PIN sessions over HTTPS by `host:port` of the plain endpoint, opened by [manifest] when the server advertises a
  /// `tlsPort`; [download] and [downloadCover] use them. No entry = plain HTTP with `X-Pin` (a 1.9.0 server).
  final _pinSessions = <String, PinSession>{};

  /// Signs the requests sent over HTTPS (so the receiver knows who calls). Set
  /// once the identity has been loaded.
  DeviceIdentity? identity;

  /// A client for HTTPS: the certificate is accepted if it hashes to [pin]; with
  /// no pin (a device not paired) any is accepted, the call is «unverified».
  Dio _secureDio(String? pin) => cloneDio(
    _dio,
    badCertificate: (cert, host, port) => pin == null || DeviceIdentity.fingerprintOfDer(cert.der) == pin,
  );

  /// A signed JSON request over HTTPS that also reports which certificate the
  /// server showed. Used by pairing, where the first call has no pin yet, and
  /// by the sync.
  Future<SecureReply> securePost(String host, int tlsPort, String path, Map<String, Object?> body,
          {String? pin, Duration? receiveTimeout}) =>
      _secureCall('POST', host, tlsPort, path, body: body, pin: pin, receiveTimeout: receiveTimeout);

  /// A signed GET over HTTPS pinned to [pin] whose body goes to [dest] (a big file). Returns the status;
  /// [dest] holds the body only for 200 (otherwise it is removed).
  Future<int> secureDownload(String host, int tlsPort, String path, File dest, {required String pin}) async {
    final dio = cloneDio(
      _dio,
      receive: const Duration(minutes: 10),
      badCertificate: (cert, h, p) => DeviceIdentity.fingerprintOfDer(cert.der) == pin,
    );
    final id = identity;
    try {
      final r = await dio.get<ResponseBody>(
        'https://$host:$tlsPort$path',
        options: Options(responseType: ResponseType.stream, headers: {if (id != null) ...signRequest(id, 'GET', path, const [])}),
      );
      if (r.statusCode != 200) {
        await _deleteQuiet(dest);
        return r.statusCode ?? 0;
      }
      final sink = dest.openWrite();
      try {
        await sink.addStream(r.data!.stream);
      } finally {
        await sink.close();
      }
      return 200;
    } on DioException catch (e) {
      await _deleteQuiet(dest);
      if (_isCertificateRefusal(e)) throw const LanException(LanError.identityChanged);
      throw const LanException(LanError.unreachable);
    } on Object {
      await _deleteQuiet(dest);
      rethrow;
    } finally {
      dio.close(force: true);
    }
  }

  /// A plain HTTP GET as a byte stream (the audio files of the move); [status] is the answer's code.
  Future<({int status, Stream<List<int>> body})> getStream(Uri url, {Map<String, String> headers = const {}}) async {
    try {
      final r = await _dio.getUri<ResponseBody>(url, options: Options(headers: headers, responseType: ResponseType.stream));
      return (status: r.statusCode ?? 0, body: r.data!.stream);
    } on DioException {
      throw const LanException(LanError.unreachable);
    }
  }

  /// [receiveTimeout] overrides the default one for a big answer.
  Future<SecureReply> secureGet(String host, int tlsPort, String path, {String? pin, Duration? receiveTimeout}) =>
      _secureCall('GET', host, tlsPort, path, pin: pin, receiveTimeout: receiveTimeout);

  Future<SecureReply> _secureCall(String method, String host, int tlsPort, String path,
      {Map<String, Object?>? body, String? pin, Duration? receiveTimeout}) async {
    String? seen;
    // A big answer (`/sync/collections`) is decoded in an isolate, not in the UI thread.
    final dio = cloneDio(
      _dio,
      transformer: BackgroundTransformer(),
      badCertificate: (cert, h, p) {
        seen = DeviceIdentity.fingerprintOfDer(cert.der);
        return pin == null || seen == pin;
      },
    );
    final text = body == null ? null : jsonEncode(body);
    final id = identity;
    try {
      final r = await dio.request<Object?>('https://$host:$tlsPort$path',
          data: text,
          options: Options(
            method: method,
            receiveTimeout: receiveTimeout,
            contentType: text == null ? null : 'application/json',
            headers: {if (id != null) ...signRequest(id, method, path, text == null ? const [] : utf8.encode(text))},
          ));
      final data = r.data;
      return SecureReply(r.statusCode ?? 0, data is Map<String, dynamic> ? data : null, seen);
    } on DioException catch (e) {
      if (pin != null && _isCertificateRefusal(e)) throw const LanException(LanError.identityChanged);
      throw const LanException(LanError.unreachable);
    } finally {
      dio.close(force: true);
    }
  }

  /// `https` when the peer has a [tlsPort], else the plain `http` it always had.
  Future<Response<Object?>> _post(
    String host,
    int port,
    int? tlsPort,
    String? pin,
    String path,
    String? body, {
    Map<String, String> headers = const {},
  }) async {
    final secure = tlsPort != null;
    final dio = secure ? _secureDio(pin) : _dio;
    final bytes = body == null ? const <int>[] : utf8.encode(body);
    final id = identity;
    try {
      return await dio.post<Object?>(
        '${secure ? 'https' : 'http'}://$host:${secure ? tlsPort : port}$path',
        data: body,
        options: Options(
          contentType: body == null ? null : 'application/json',
          headers: {...headers, if (secure && id != null) ...signRequest(id, 'POST', path, bytes)},
        ),
      );
    } on DioException catch (e) {
      if (secure && pin != null && _isCertificateRefusal(e)) {
        throw const LanException(LanError.identityChanged);
      }
      throw const LanException(LanError.unreachable);
    } finally {
      if (secure) dio.close(force: true); // the per-peer TLS client is not reused: do not leak it
    }
  }

  /// Accepts `host:port`, optionally with a `http://` prefix.
  static ({String host, int port})? parseAddress(String input) {
    var s = input.trim();
    s = s.replaceFirst(RegExp(r'^https?://'), '');
    s = s.split('/').first;
    final i = s.lastIndexOf(':');
    if (i <= 0) return null;
    final port = int.tryParse(s.substring(i + 1));
    final host = s.substring(0, i);
    if (port == null || port < 1 || port > 65535 || host.isEmpty) return null;
    return (host: host, port: port);
  }

  Options _options(String? pin, {ResponseType? type}) => Options(
        headers: {'X-Pin': ?pin},
        responseType: type,
      );

  Never _fail(Response<dynamic> r) {
    if (r.statusCode == 401) throw const LanException(LanError.wrongPin);
    if (r.statusCode == 429) throw const LanException(LanError.blocked);
    throw const LanException(LanError.failed);
  }

  Future<RemoteInfo> hello(String host, int port, {CancelToken? cancel}) async {
    try {
      final r = await _dio.get<Object?>('http://$host:$port/hello',
          cancelToken: cancel);
      final data = r.data;
      if (r.statusCode != 200 || data is! Map || data['app'] != 'codecore') {
        throw const LanException(LanError.notCodecore);
      }
      final tls = data['tlsPort'];
      return RemoteInfo(
        '${data['name'] ?? host}',
        tlsPort: tls is int && tls > 0 && tls < 65536 ? tls : null,
        fingerprint: data['fingerprint'] is String ? data['fingerprint'] as String : null,
        continueHere: data['continue'] == 1,
        moveHere: data['move'] == 1,
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      throw const LanException(LanError.unreachable);
    }
  }

  /// One malformed entry (bad types, over-cap fields) is skipped, never fails the whole manifest.
  static RemoteTrack? _remoteOrNull(Map<String, dynamic> e) {
    try {
      return RemoteTrack.fromJson(e);
    } on Object catch (err) {
      AppLog.w('lan: manifest entry skipped: $err');
      return null;
    }
  }

  /// With [tlsPort] (from [hello]) the PIN is proven over HTTPS and never sent; without it the 1.9.0 way (`X-Pin`).
  Future<List<RemoteTrack>> manifest(String host, int port, String pin,
      {CancelToken? cancel, int? tlsPort}) async {
    final key = '$host:$port';
    _pinSessions.remove(key);
    PinSession? session;
    if (tlsPort != null) {
      try {
        session = await pinLogin(_dio, host, tlsPort, pin);
      } on PinLoginException catch (e) {
        throw LanException(switch (e.error) {
          PinLoginError.unreachable => LanError.unreachable,
          PinLoginError.wrongPin => LanError.wrongPin,
          PinLoginError.blocked => LanError.blocked,
          PinLoginError.failed => LanError.failed,
        });
      }
    }
    if (session != null) _pinSessions[key] = session;
    final dio = session?.dio(_dio) ?? _dio;
    try {
      final r = await dio.get<Object?>(session?.url('/manifest') ?? 'http://$host:$port/manifest',
          options: session == null ? _options(pin) : Options(headers: session.headers), cancelToken: cancel);
      if (r.statusCode != 200) _fail(r);
      final data = r.data;
      if (data is! List) throw const LanException(LanError.failed);
      return [
        for (final e in data)
          if (e is Map<String, dynamic>)
            ?_remoteOrNull(e),
      ];
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      throw const LanException(LanError.unreachable);
    } finally {
      if (session != null) dio.close(force: true);
    }
  }

  /// Writes `<name>.<ext>.job<id>.part`, checks the length, then renames. The final
  /// event carries the path. On cancel or error nothing is left behind.
  Stream<DownloadProgress> download(
    String host,
    int port,
    String pin,
    RemoteTrack track,
    Directory outDir, {
    CancelToken? cancel,
  }) =>
      _fetch(
        url: _pinSessions['$host:$port']?.url('/file/${track.id}') ?? 'http://$host:$port/file/${track.id}',
        headers: _pinSessions['$host:$port']?.headers ?? {'X-Pin': pin},
        session: _pinSessions['$host:$port'],
        baseName: track.baseName,
        ext: track.ext,
        fallbackSize: track.sizeBytes,
        outDir: outDir,
        cancel: cancel,
      );

  /// Pulls one file of an accepted offer from the sender.
  Stream<DownloadProgress> downloadOfferItem(
    String host,
    int port,
    String offerId,
    String token,
    OfferItem item,
    Directory outDir, {
    CancelToken? cancel,
  }) =>
      _fetch(
        url: 'http://$host:$port/offer/$offerId/file/${item.id}',
        headers: {'X-Token': token},
        baseName: item.baseName,
        ext: item.ext,
        fallbackSize: item.sizeBytes,
        outDir: outDir,
        cancel: cancel,
      );

  /// The cover of one offered item, or null (one log line, no retry) when it
  /// is missing, over 5 MB, not a JPEG/PNG, or does not decode.
  Future<({Uint8List bytes, String mime})?> downloadOfferCover(String host,
          int port, String offerId, String token, int itemId) =>
      _fetchCover('http://$host:$port/offer/$offerId/cover/$itemId',
          {'X-Token': token}, 'offer cover $itemId');

  /// The cover of a track in the PIN list; null (silently when 404) like
  /// [downloadOfferCover].
  Future<({Uint8List bytes, String mime})?> downloadCover(
          String host, int port, String pin, int trackId) =>
      _fetchCover(_pinSessions['$host:$port']?.url('/cover/$trackId') ?? 'http://$host:$port/cover/$trackId',
          _pinSessions['$host:$port']?.headers ?? {'X-Pin': pin}, 'cover $trackId',
          session: _pinSessions['$host:$port']);

  Future<({Uint8List bytes, String mime})?> _fetchCover(
      String url, Map<String, String> headers, String label, {PinSession? session}) async {
    final dio = session?.dio(_dio) ?? _dio;
    try {
      final r = await dio.get<ResponseBody>(
        url,
        options: Options(
            headers: headers,
            responseType: ResponseType.stream,
            validateStatus: (s) => s != null && s < 500),
      );
      if (r.statusCode == 404) return null; // no cover: not worth a warning
      final mime = r.headers.value(Headers.contentTypeHeader)?.split(';').first;
      if (r.statusCode != 200 || (mime != 'image/jpeg' && mime != 'image/png')) {
        AppLog.w('$label: status ${r.statusCode}, type $mime');
        return null;
      }
      final buf = BytesBuilder(copy: false);
      await for (final chunk in r.data!.stream) {
        buf.add(chunk);
        if (buf.length > maxOfferCoverBytes) {
          AppLog.w('$label: over $maxOfferCoverBytes B, discarded');
          return null;
        }
      }
      final bytes = buf.takeBytes();
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 24);
      codec.dispose();
      return (bytes: bytes, mime: mime!);
    } on Object catch (e) {
      AppLog.w('$label failed: $e');
      return null;
    } finally {
      if (session != null) dio.close(force: true);
    }
  }

  /// Delivers an offer (metadata only) to a receiver; it stays pending there.
  /// Over HTTPS (signed) when the peer has a [tlsPort]; [pin] is the
  /// fingerprint saved for it, if it is paired.
  Future<void> sendOffer(String host, int port, Map<String, Object?> payload,
      {int? tlsPort, String? pin}) async {
    final r = await _post(host, port, tlsPort, pin, '/offer/', jsonEncode(payload));
    if (r.statusCode == 202) return;
    if (r.statusCode == 429) throw const LanException(LanError.blocked);
    throw const LanException(LanError.failed);
  }

  /// `accept`, `decline` or `done` towards the sender; `cancel` towards the
  /// receiver. All authenticated by the offer token.
  Future<void> offerAction(String host, int port, String offerId,
      String action, String token,
      {int? tlsPort, String? pin}) async {
    final r = await _post(host, port, tlsPort, pin, '/offer/$offerId/$action', null,
        headers: {'X-Token': token});
    if (r.statusCode != 200) throw const LanException(LanError.failed);
  }

  Stream<DownloadProgress> _fetch({
    required String url,
    required Map<String, String> headers,
    required String baseName,
    required String ext,
    required int fallbackSize,
    required Directory outDir,
    CancelToken? cancel,
    PinSession? session,
  }) async* {
    final dio = session?.dio(_dio, receive: const Duration(minutes: 10)) ?? _dio;
    final PartFile pf;
    try {
      await outDir.create(recursive: true);
      // The final name is taken now: two receptions of the same name never share a name or a `.part` (F-102).
      pf = await PartFile.reserve(outDir.path, baseName, ext);
    } on Object {
      if (session != null) dio.close(force: true);
      rethrow;
    }
    final target = pf.target;
    IOSink? sink;
    var done = false;
    try {
      final r = await dio.get<ResponseBody>(
        url,
        options: Options(headers: headers, responseType: ResponseType.stream),
        cancelToken: cancel,
      );
      if (r.statusCode != 200) _fail(r);
      final body = r.data!;
      final expected =
          int.tryParse(r.headers.value(Headers.contentLengthHeader) ?? '') ??
              fallbackSize;
      if (expected > maxReceiveBytes) {
        await body.stream.listen(null).cancel(); // hang up instead of leaving the response open
        throw const ReceiveTooLarge(maxReceiveBytes);
      }
      sink = pf.file.openWrite();
      var received = 0;
      await for (final chunk in body.stream) {
        if (cancel?.isCancelled ?? false) break;
        if (received + chunk.length > expected) throw ReceiveTooLarge(expected); // more than it declared
        sink.add(chunk);
        received += chunk.length;
        yield DownloadProgress(received: received, total: expected);
      }
      await sink.close();
      sink = null;
      if (cancel?.isCancelled ?? false) return;
      if (received != expected) throw const LanException(LanError.failed);
      await pf.commit();
      done = true;
      yield DownloadProgress(received: received, total: expected, path: target);
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) return;
      throw const LanException(LanError.unreachable);
    } finally {
      if (session != null) dio.close(force: true);
      // Also reached when the consumer cancels its subscription mid-transfer.
      if (!done) {
        try {
          await sink?.close();
        } on Object catch (e, st) {
          AppLog.w('lan: part sink not closed', e, st);
        }
        await pf.abort();
      }
    }
  }

  Future<void> _deleteQuiet(File f) async {
    if (await f.exists()) await f.delete();
  }

}
