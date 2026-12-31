import 'package:dio/dio.dart';

import '../../../core/app_log.dart';
import '../../../core/artist_key.dart';
import '../../../core/clock.dart';
import '../../net/http_factory.dart';
import '../net/http_client.dart' show RateLimitedException, WebUnavailableException;
import 'discogs_key.dart';

/// Discogs refused the user's key (401/403): nothing more is asked until it changes.
class DiscogsKeyRefused implements Exception {
  const DiscogsKeyRefused();

  @override
  String toString() => 'DiscogsKeyRefused';
}

/// What «Prova la chiave» came to.
enum DiscogsCheck { works, refused, unreachable }

/// Discogs, only with the user's own token (phase 273): the styles of an album and the notes of its *master*
/// (the notes of single releases speak of the packaging). The token travels in a header and never in a URL, a
/// log line or an error.
class DiscogsClient {
  DiscogsClient(this.key, {Dio? dio, Future<void> Function(Duration)? pause, DateTime Function()? now})
    : _dio = dio ?? newDio(userAgent: apiUserAgent, validateStatus: acceptAnyStatus),
      _pause = pause ?? Future<void>.delayed,
      _now = now ?? (() => DateTime.fromMillisecondsSinceEpoch(nowMs()));

  final DiscogsKeyStore key;
  final Dio _dio;
  final Future<void> Function(Duration) _pause;
  final DateTime Function() _now;

  static const _base = 'https://api.discogs.com';

  /// 60 requests a minute with a token.
  static const gap = Duration(milliseconds: 1100);
  static const rest = Duration(minutes: 1);

  DateTime? _last, _restUntil;
  Future<void> _tail = Future<void>.value();

  /// Resting after a 429.
  bool get resting => _restUntil != null && _now().isBefore(_restUntil!);

  /// When the resting after a 429 ends; null when not resting.
  DateTime? get restUntil => resting ? _restUntil : null;

  /// There is a key and Discogs has not refused it.
  Future<bool> get usable async => await _token() != null;

  Future<String?> _token() async {
    final k = await key.read();
    return k == null || k.refused ? null : k.token;
  }

  /// `GET /oauth/identity` with [token]: 200 works, 401/403 refused.
  Future<DiscogsCheck> check(String token, {CancelToken? cancel}) async {
    try {
      final res = await _request('oauth/identity', const {}, token, cancel);
      if (res.statusCode == 200) return DiscogsCheck.works;
      if (res.statusCode == 401 || res.statusCode == 403) return DiscogsCheck.refused;
      AppLog.w('discogs check: HTTP ${res.statusCode}');
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      AppLog.w('discogs check failed: ${e.type.name}');
    }
    return DiscogsCheck.unreachable;
  }

  /// One at a time, [gap] apart.
  Future<Response<Object?>> _request(String path, Map<String, String> query, String token, CancelToken? cancel) {
    final turn = _tail.then((_) async {
      final last = _last;
      if (last != null) {
        final wait = gap - _now().difference(last);
        if (wait > Duration.zero) await _pause(wait);
      }
      _last = _now();
      return _dio.get<Object?>(
        '$_base/$path',
        queryParameters: query,
        cancelToken: cancel,
        options: Options(headers: {'Authorization': 'Discogs token=$token'}, responseType: ResponseType.json),
      );
    });
    _tail = turn.then<void>((_) {}, onError: (_) {});
    return turn;
  }

  /// Null when there is no usable key, or on a 404. 429 rests ([RateLimitedException]), 401/403 marks the key
  /// refused ([DiscogsKeyRefused]), anything else is [WebUnavailableException].
  Future<Map?> _get(String path, Map<String, String> query, CancelToken? cancel) async {
    final token = await _token();
    if (token == null) return null;
    final until = _restUntil;
    if (until != null && _now().isBefore(until)) throw const RateLimitedException(429);
    final Response<Object?> res;
    try {
      res = await _request(path, query, token, cancel);
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      AppLog.w('discogs $path: ${e.type.name}');
      throw WebUnavailableException('$_base/$path');
    }
    final code = res.statusCode;
    if (code == 401 || code == 403) {
      AppLog.w('discogs: key refused (HTTP $code)');
      await key.markRefused(token);
      throw const DiscogsKeyRefused();
    }
    if (code == 429) {
      _restUntil = _now().add(rest);
      AppLog.w('discogs: too many requests, resting ${rest.inSeconds} s');
      throw const RateLimitedException(429);
    }
    if (code == 404) return null;
    final body = res.data;
    if (code != 200 || body is! Map) throw WebUnavailableException('$_base/$path', code);
    return body;
  }

  /// The styles and genres of [album] by [artist]: its master, else a release (one more request). Name → weight;
  /// empty when no result is surely that album; null without a usable key.
  Future<Map<String, int>?> albumLabels(String artist, String album, {CancelToken? cancel}) async {
    if (await _token() == null) return null;
    for (final type in const ['master', 'release']) {
      final data = await _get('database/search', {
        'type': type,
        'artist': artist,
        'release_title': album,
        'per_page': '10',
      }, cancel);
      final results = data?['results'];
      if (results is! List) continue;
      for (final r in results) {
        if (r is! Map || r['title'] is! String || !_isAlbum(r['title'] as String, artist, album)) continue;
        // A style says more than the genre above it.
        return {
          for (final g in r['genre'] is List ? r['genre'] as List : const []) if (g is String) g: 1,
          for (final s in r['style'] is List ? r['style'] as List : const []) if (s is String) s: 2,
        };
      }
    }
    return const {};
  }

  /// Search titles read «Artist - Album»; homonyms carry « (2)», name variants «*».
  static bool _isAlbum(String title, String artist, String album) {
    final at = title.indexOf(' - ');
    if (at < 0) return false;
    final by = title.substring(0, at).replaceAll(RegExp(r'\*|\s\(\d+\)'), '');
    return matchKey(by) == matchKey(artist) && matchKey(title.substring(at + 3)) == matchKey(album);
  }

  /// The notes of master [id] without Discogs' BBCode, null when there are none or without a usable key.
  Future<String?> master(int id, {CancelToken? cancel}) async {
    final Map? data;
    try {
      data = await _get('masters/$id', const {}, cancel);
    } on DiscogsKeyRefused {
      return null; // Settings says it; the curiosity just has one source less
    }
    final notes = data?['notes'];
    if (notes is! String) return null;
    final clean = stripBbcode(notes);
    return clean.isEmpty ? null : clean;
  }

  /// `[url=…]text[/url]` → text, `[a=Name]` → Name, bare ids (`[a123]`) and
  /// formatting tags (`[b]`, `[i]`…) vanish.
  static String stripBbcode(String s) => s
      .replaceAllMapped(RegExp(r'\[(?:a|l|r|m|url)=([^\]]*)\]'), (m) => m[0]!.startsWith('[url=') ? '' : m[1]!)
      .replaceAll(RegExp(r'\[/?[a-z]+\d*(?:=[^\]]*)?\]', caseSensitive: false), '')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r' ?\n ?'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}
