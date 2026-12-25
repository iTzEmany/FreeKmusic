import 'dart:io';

import '../../core/app_log.dart';
import '../../core/online/google_thumb.dart';
import '../../core/online/yt_types.dart';
import '../lyrics/json_entry_store.dart';
import '../net/web_client.dart';
import 'cover_store.dart';

const artistPhotosFileName = 'artist_photos.json';

/// How long «no photo» is believed before asking again.
const kArtistPhotoRetryAfter = Duration(days: 30);

/// The rest after a 429; it survives a restart (D-124).
const kArtistPhotoPause = Duration(hours: 24);

/// Artists one visit of a page may ask the network about.
const kArtistPhotosPerVisit = 10;

/// The entry of the state file that holds when the 429 came (no artist key is empty).
const _pauseKey = '';

/// An artist of a ranking: the library key and the name shown.
typedef PhotoArtist = ({String key, String name});

/// What one page asks for. [close] drops what it asked and nobody else wants.
class ArtistPhotoVisit {
  ArtistPhotoVisit._(this._service);

  final ArtistPhotoService _service;
  final _asked = <String>{};
  var _used = 0;
  var _closed = false;

  var _last = const <PhotoArtist>[];

  /// Safe to repeat: each artist is asked once per visit, unless the network
  /// was not allowed. Completes when the queue is done.
  Future<void> request(List<PhotoArtist> artists) => _service._enqueue(this, _last = artists);

  /// Asks again for what the network rule refused (the network changed).
  Future<void> retry() => _closed ? Future.value() : _service._enqueue(this, _last);

  void close() => _closed = true;
}

/// Artist photos from YouTube Music, downloaded once into the covers folder
/// under [coverKeyOf]: no database row, not in the backup. Only «no photo» and
/// the pause are remembered (`artist_photos.json`); a photo is its file.
class ArtistPhotoService {
  ArtistPhotoService({
    required this.covers,
    required this.web,
    required this.limiter,
    required this.search,
    required this.known,
    required this.allowed,
    required this.liveKeys,
    required Future<File> Function() file,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       _store = JsonEntryStore<int>(
         label: 'artist photos',
         file: file,
         parse: _parse,
         dump: _dump,
         maxEntries: 2000,
         atOf: _at,
       );

  final CoverStore covers;
  final WebClient web;
  final RateLimiter limiter;
  /// The picture address of the only profile with this name, else null (one search).
  final Future<String?> Function(String name) search;

  /// The picture address already stored for this name, without a request.
  final Future<String?> Function(String name) known;

  /// Whether the network may be used now (setting, offline, mobile data).
  final Future<bool> Function() allowed;

  /// The artist keys still in the library, to prune the state file.
  final Future<Set<String>> Function() liveKeys;
  final DateTime Function() _now;
  final JsonEntryStore<int> _store;

  static String coverKeyOf(String artistKey) => CoverStore.coverKeyFor('${CoverStore.artistPhotoSource}$artistKey');

  static int _at(int at) => at;

  static Map<String, int> _parse(Object? json) {
    if (json is! Map || json['v'] != 1) return {};
    final none = json['none'], pause = json['pause'];
    return {
      if (none is Map)
        for (final e in none.entries)
          if (e.value is int) '${e.key}': e.value as int,
      if (pause is int) _pauseKey: pause,
    };
  }

  static Object? _dump(Map<String, int> m) => {
    'v': 1,
    'pause': ?m[_pauseKey],
    'none': {
      for (final e in m.entries)
        if (e.key != _pauseKey) e.key: e.value,
    },
  };

  ArtistPhotoVisit visit() => ArtistPhotoVisit._(this);

  // One entry per artist until it is done, so two callers share one download.
  final _queue = <String, ({String name, Set<ArtistPhotoVisit> visits})>{};
  Future<void>? _worker;
  var _disposed = false;

  void dispose() => _disposed = true;

  Future<void> _enqueue(ArtistPhotoVisit visit, List<PhotoArtist> artists) {
    for (final a in artists) {
      if (a.key.isEmpty || !visit._asked.add(a.key)) continue;
      (_queue[a.key] ??= (name: a.name, visits: <ArtistPhotoVisit>{})).visits.add(visit);
    }
    if (_queue.isEmpty) return _worker ?? Future.value();
    return _worker ??= _drain();
  }

  Future<void> _drain() async {
    try {
      await _prune();
      while (!_disposed && _queue.isNotEmpty) {
        final key = _queue.keys.first;
        try {
          await _one(key, _queue[key]!.name, _queue[key]!.visits);
        } on Object catch (e, st) {
          // A network error is not recorded: the next visit asks again.
          AppLog.w('artist photo failed: $key', e, st);
          if (e is RateLimitedException || (e is YtException && e.kind == YtErrorKind.rateLimited)) {
            await _store.put(_pauseKey, _now().millisecondsSinceEpoch);
            _queue.clear();
          }
        }
        _queue.remove(key);
      }
    } finally {
      _worker = null;
    }
  }

  Future<void> _prune() async {
    try {
      final m = await _store.load();
      final live = m.isEmpty ? const <String>{} : await liveKeys();
      if (live.isEmpty) return; // an empty library answer is not believed
      final before = m.length;
      m.removeWhere((k, _) => k != _pauseKey && !live.contains(k));
      if (m.length != before) await _store.flush();
    } on Object catch (e, st) {
      AppLog.w('artist photos not pruned', e, st);
    }
  }

  /// A stamp in the future (clock set back) is as good as expired.
  bool _within(int? at, Duration d) {
    if (at == null) return false;
    final age = _now().millisecondsSinceEpoch - at;
    return age >= 0 && age < d.inMilliseconds;
  }

  Future<void> _one(String key, String name, Set<ArtistPhotoVisit> visits) async {
    if (covers.fileFor(coverKeyOf(key)) != null) return;
    final state = await _store.load();
    final now = _now().millisecondsSinceEpoch;
    var pause = state[_pauseKey];
    // A clock set back must not drop the pause, nor stretch it past 24 h from now.
    if (pause != null && pause > now) await _store.put(_pauseKey, pause = now);
    if (_within(pause, kArtistPhotoPause)) return;
    if (_within(state[key], kArtistPhotoRetryAfter)) return;
    // Not allowed is not asked: the same visit may try again.
    void unasked() {
      for (final v in visits) {
        v._asked.remove(key);
      }
    }

    if (!await allowed()) return unasked();
    bool open(ArtistPhotoVisit v) => !v._closed && v._used < kArtistPhotosPerVisit;
    if (!visits.any(open)) return;
    await limiter.wait();
    // The wait can be long (shared with the enrichment): the network may have changed.
    if (!await allowed()) return unasked();
    final visit = visits.where(open).firstOrNull;
    if (visit == null || _disposed) return; // the page left while waiting
    visit._used++;
    final stored = _picture(await known(name));
    var bytes = stored == null ? null : await _download(stored);
    if (bytes == null) {
      // No stored address, or one that no longer answers: one search.
      final found = _picture(await search(name));
      if (found != null && found != stored) bytes = await _download(found);
    }
    final mime = bytes == null ? null : pictureMime(bytes);
    if (mime == null) {
      await _store.put(key, _now().millisecondsSinceEpoch);
    } else {
      await covers.saveFromBytes('${CoverStore.artistPhotoSource}$key', bytes!, mime);
    }
  }

  /// Null when there is no picture to have there. A refused one (403) is just
  /// that; a 429 rests everything.
  Future<List<int>?> _download(String url) async {
    try {
      return await web.getBytes(googleThumbAt(url, 544), maxBytes: CoverStore.maxBytes);
    } on RateLimitedException catch (e) {
      if (e.statusCode != 403) rethrow;
      return null;
    }
  }

  /// [url] when it is one the app downloads pictures from.
  static String? _picture(String? url) {
    final uri = url == null ? null : Uri.tryParse(url);
    return uri != null && isPictureHost(uri) ? url : null;
  }
}
