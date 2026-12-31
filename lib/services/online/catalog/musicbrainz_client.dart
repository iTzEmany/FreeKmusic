import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/app_log.dart';
import '../../../core/clock.dart';
import '../../../core/online/credits.dart';
import '../net/http_client.dart';
import 'wikipedia_client.dart';
import '../../../core/artist_key.dart';
import '../../../core/genres/genre_table.dart';
import 'musicbrainz_models.dart';
export 'musicbrainz_models.dart';
export 'wikidata_client.dart';

part 'musicbrainz_genres.dart';

/// MusicBrainz, the open music database: it says *which* song and *which*
/// artist a title is, with links to Wikidata, from where the exact Wikipedia
/// pages follow. No key; at most one request per second (the rules of the
/// service), so every call waits its turn.
class MusicBrainzClient {
  MusicBrainzClient(
    this._web, {
    Future<void> Function(Duration)? pause,
    DateTime Function()? now,
  }) : _pause = pause ?? Future<void>.delayed,
       _now = now ?? (() => DateTime.fromMillisecondsSinceEpoch(nowMs()));

  final WebClient _web;
  final Future<void> Function(Duration) _pause;
  final DateTime Function() _now;

  static const _base = 'https://musicbrainz.org/ws/2';

  /// A little over one second between two requests.
  static const gap = Duration(milliseconds: 1100);

  /// Rest after the 1st, 2nd, 3rd (and later) 503 in a row (D-683).
  static const rests = [Duration(minutes: 1), Duration(minutes: 5), Duration(minutes: 15)];

  /// Waits between the tries of a 503 that is everybody's load (D-1557).
  static const busyWaits = [gap, Duration(seconds: 2), Duration(seconds: 4), Duration(seconds: 6)];

  /// Most time one request waits in place, and longest `retry-after` waited there.
  static const busyBudget = Duration(seconds: 15), longRetryAfter = Duration(seconds: 10);

  /// How long an answer, «not found» included, is remembered.
  static const cacheTtl = Duration(hours: 6);

  /// Runs [body] with the cache skipped for reading (the answers still refresh it): a forced
  /// or manual refresh must see MusicBrainz as it is now. Zone value, so it reaches every call inside.
  static Future<T> fresh<T>(Future<T> Function() body) =>
      runZoned(body, zoneValues: {#mbFresh: true});

  DateTime? _last, _restUntil;
  var _strikes = 0;
  Future<void> _tail = Future<void>.value();
  /// Most answers kept; LinkedHashMap order is the use order, the oldest goes first.
  static const cacheMax = 500;
  final _cache = <String, ({DateTime at, Map? value})>{};

  /// When the resting after a 503 ends; null when the client is not resting.
  DateTime? get restUntil {
    final until = _restUntil;
    return until != null && _now().isBefore(until) ? until : null;
  }

  bool get resting => restUntil != null;

  /// One request at a time, in call order; throws [MusicBrainzUnavailable] on a 503 / no network
  /// and while resting. Null is a 404.
  Future<Map?> _get(String path, Map<String, String> query, CancelToken? cancel) {
    final turn = _tail.then((_) => _fetch(path, query, cancel));
    _tail = turn.then<void>((_) {}, onError: (_) {}); // the error goes to the caller, not the queue
    return turn;
  }

  Future<Map?> _fetch(String path, Map<String, String> query, CancelToken? cancel) async {
    // Cancelled while queued: no request (as dio does).
    if (cancel != null && cancel.isCancelled) {
      throw cancel.cancelError ?? DioException.requestCancelled(requestOptions: RequestOptions(), reason: 'cancelled');
    }
    final key = '$path?${(query.entries.toList()..sort((a, b) => a.key.compareTo(b.key))).map((e) => '${e.key}=${e.value}').join('&')}';
    final hit = _cache.remove(key);
    if (hit != null && _now().difference(hit.at) < cacheTtl) {
      _cache[key] = hit; // reinserted: most recently used
      if (Zone.current[#mbFresh] != true) return hit.value;
    }
    final until = restUntil;
    if (until != null) throw MusicBrainzUnavailable('$path (resting until $until)');
    final last = _last;
    if (last != null) {
      final wait = gap - _now().difference(last);
      if (wait > Duration.zero) await _wait(wait, cancel);
    }
    var waited = Duration.zero;
    for (var tries = 0;; tries++) {
      _last = _now();
      try {
        final res = await _web.getJson(
          '$_base/$path',
          query: {...query, 'fmt': 'json'},
          cancel: cancel,
          strict: true,
        );
        _strikes = 0;
        return _remember(key, res is Map ? res : null);
      } on WebUnavailableException catch (e) {
        if (e.statusCode == 400) return _remember(key, null); // a query it does not take: «not found»
        if (e.statusCode != 503) rethrow; // timeout, network, other 5xx: the caller's error, no rest
        if (!_sharedLoad(e)) throw _rest(path, e);
        final after = e.retryAfter ?? Duration.zero;
        if (after > longRetryAfter) throw _rest(path, e, after);
        if (tries == busyWaits.length) throw _rest(path, e, rests.first);
        final wait = after > busyWaits[tries] ? after : busyWaits[tries];
        waited += wait;
        if (waited > busyBudget) throw _rest(path, e, rests.first);
        await _wait(wait, cancel);
      } on RateLimitedException catch (e) {
        throw _rest(path, e);
      }
    }
  }

  /// A 503 because the whole service is busy, not because of our rate. A header
  /// naming another limit (per address, per User-Agent) means it is ours.
  static bool _sharedLoad(WebUnavailableException e) {
    final who = e.who, zone = e.zone;
    if (who != null) return who == 'global' || who.endsWith('-shed');
    if (zone != null) return zone == 'global';
    return e.retryAfter != null;
  }

  /// Pauses for [d]; a cancel ends the pause at once and throws.
  Future<void> _wait(Duration d, CancelToken? cancel) async {
    await Future.any<void>([_pause(d), if (cancel != null) cancel.whenCancel]);
    final error = cancel?.cancelError;
    if (error != null) throw error;
  }

  Map? _remember(String key, Map? value) {
    _cache.remove(key);
    _cache[key] = (at: _now(), value: value);
    if (_cache.length > cacheMax) _cache.remove(_cache.keys.first);
    return value;
  }

  /// Rests and tells the caller. Our own limit (503, 429, 403) climbs 1-5-15
  /// minutes; shared load passes its [fixed] rest, which does not climb.
  MusicBrainzUnavailable _rest(String path, Object e, [Duration? fixed]) {
    final rest = fixed ?? rests[_strikes < rests.length ? _strikes : rests.length - 1];
    if (fixed == null) _strikes++;
    _restUntil = _now().add(rest);
    AppLog.w('musicbrainz $path: $e, resting ${rest.inSeconds} s');
    return MusicBrainzUnavailable(path);
  }

  /// The credits of recording [mbid] in one request. Empty when unknown;
  /// throws [MusicBrainzUnavailable] when the service does not answer after
  /// a 503 or while resting (network, timeout, 5xx); an unknown mbid (404) is just empty.
  Future<List<TrackCredit>> recordingCredits(
    String mbid, {
    CancelToken? cancel,
  }) async {
    final data = await _get(
      'recording/$mbid',
      {'inc': 'artist-rels+work-rels+work-level-rels'},
      cancel,
    );
    return data == null
        ? const []
        : parseMbCredits(Map<String, dynamic>.from(data));
  }

  /// The recordings called [title] by [artist], best first: the ones whose
  /// title and credit are the same as asked (compared without accents and case).
  /// With [studioOnly] the search leaves out live recordings and bootlegs.
  Future<List<MbRecording>> recordings(
    String title,
    String artist, {
    bool studioOnly = false,
    CancelToken? cancel,
  }) async {
    final t = title.replaceAll('"', ' ').trim();
    if (t.isEmpty) return const [];
    final by = artist.replaceAll('"', ' ').trim();
    final data = await _get('recording', {
      'query':
          '${by.isEmpty ? 'recording:"$t"' : 'recording:"$t" AND artist:"$by"'}'
          '${studioOnly ? ' AND status:official AND primarytype:album AND NOT secondarytype:live' : ''}',
      'limit': '8',
    }, cancel);
    final list = data?['recordings'];
    if (list is! List) return const [];
    final wantTitle = matchKey(title);
    final wantArtist = artistKey(artist);
    final out = <MbRecording>[];
    for (final r in list) {
      if (r is! Map || r['title'] is! String) continue;
      if (matchKey(r['title'] as String) != wantTitle) continue;
      final credit = r['artist-credit'];
      if (credit is! List) continue;
      for (final c in credit) {
        final a = c is Map ? c['artist'] : null;
        if (a is! Map || a['id'] is! String || a['name'] is! String) continue;
        // With an artist asked for, the credit has to be that artist.
        if (wantArtist.isNotEmpty &&
            matchKey(a['name'] as String) != wantArtist) {
          continue;
        }
        out.add(
          MbRecording(
            id: r['id'] as String,
            title: r['title'] as String,
            artistId: a['id'] as String,
            artistName: a['name'] as String,
            length: r['length'] is num ? (r['length'] as num).toInt() : null,
          ),
        );
        break;
      }
    }
    return out;
  }

  /// The recordings that carry [isrc], the one closest in length to
  /// [durationMs] first (those with no length last). Empty when unknown.
  /// A recording counts only if its title or its first artist is the local
  /// [title] / [artist] (an ISRC is sometimes reused for another song).
  Future<List<MbRecording>> recordingsByIsrc(
    String isrc,
    int durationMs, {
    String? title,
    String? artist,
    CancelToken? cancel,
    @Deprecated('every request is strict now') bool strict = false,
  }) async {
    final code = isrc.trim().toUpperCase();
    if (code.isEmpty) return const [];
    // A 404 is an unknown ISRC (empty); a 503 throws, so «nothing found» is never remembered by mistake.
    final data = await _get('isrc/$code', {'inc': 'artist-credits'}, cancel);
    final list = data?['recordings'];
    if (list is! List) return const [];
    // Without a [title] and an [artist] (dirty tags) nothing is filtered out.
    final filter = title != null && artist != null;
    final wantTitle = matchKey(title ?? '');
    final wantArtist = artistKey(artist);
    final out = <MbRecording>[];
    for (final r in list) {
      if (r is! Map || r['id'] is! String || r['title'] is! String) continue;
      final credit = r['artist-credit'];
      final a = credit is List && credit.isNotEmpty && credit.first is Map
          ? (credit.first as Map)['artist']
          : null;
      if (a is! Map || a['id'] is! String || a['name'] is! String) {
        AppLog.i(
          'musicbrainz isrc $code: recording ${r['id']} has no artist credit',
        );
        continue;
      }
      if (filter &&
          matchKey(r['title'] as String) != wantTitle &&
          matchKey(a['name'] as String) != wantArtist) {
        AppLog.i(
          'musicbrainz isrc $code: recording ${r['id']} is another song, skipped',
        );
        continue;
      }
      out.add(
        MbRecording(
          id: r['id'] as String,
          title: r['title'] as String,
          artistId: a['id'] as String,
          artistName: a['name'] as String,
          length: r['length'] is num ? (r['length'] as num).toInt() : null,
        ),
      );
    }
    int gap(MbRecording r) =>
        r.length == null ? 1 << 40 : (r.length! - durationMs).abs();
    out.sort((a, b) => gap(a).compareTo(gap(b)));
    return out;
  }

  /// The recording [mbid] with its ISRCs, release years and works; null when
  /// MusicBrainz does not know it. A 503 or no network ends in
  /// [MusicBrainzUnavailable] after the second try.
  Future<MbRecordingDetail?> recordingById(
    String mbid, {
    CancelToken? cancel,
  }) async {
    final r = await _get(
      'recording/$mbid',
      {'inc': 'isrcs+artist-credits+releases+work-rels'},
      cancel,
    );
    if (r == null || r['id'] is! String || r['title'] is! String) return null;
    final credit = r['artist-credit'];
    final artist = credit is List
        ? credit
              .whereType<Map>()
              .map((c) => '${c['name'] ?? ''}${c['joinphrase'] ?? ''}')
              .join()
              .trim()
        : '';
    int? year;
    for (final rel
        in r['releases'] is List ? r['releases'] as List : const []) {
      final y = rel is Map && rel['date'] is String
          ? int.tryParse((rel['date'] as String).split('-').first)
          : null;
      if (y != null && (year == null || y < year)) year = y;
    }
    final works = <MbWorkLink>[];
    for (final rel
        in r['relations'] is List ? r['relations'] as List : const []) {
      final w = rel is Map ? rel['work'] : null;
      if (w is! Map || w['id'] is! String) continue;
      works.add(MbWorkLink(w['id'] as String, cover: _isCover(rel)));
    }
    return MbRecordingDetail(
      id: r['id'] as String,
      title: r['title'] as String,
      artist: artist,
      length: r['length'] is num ? (r['length'] as num).toInt() : null,
      isrcs: [
        for (final i in r['isrcs'] is List ? r['isrcs'] as List : const [])
          if (i is String) i,
      ],
      year: year,
      works: works,
    );
  }

  /// The original recording of the work [workId]: of those not marked as a
  /// cover, the one first released earliest (ties: the first listed). Null when
  /// MusicBrainz has none with a date. One browse request (69e.0 point 5);
  /// `work-rels` is there only to read the cover mark of each recording.
  // shortcut: one page of 100 recordings, no paging; a work with more may miss its original, upgrade if one is seen.
  Future<MbRecording?> workOriginal(
    String workId, {
    CancelToken? cancel,
  }) async {
    final data = await _get(
      'recording',
      {'work': workId, 'inc': 'artist-credits+work-rels', 'limit': '100'},
      cancel,
    );
    final list = data?['recordings'];
    if (list is! List) return null;
    MbRecording? best;
    String? bestDate;
    for (final r in list) {
      if (r is! Map ||
          r['id'] is! String ||
          r['title'] is! String ||
          r['first-release-date'] is! String) {
        continue;
      }
      final date = r['first-release-date'] as String;
      if (date.isEmpty || (bestDate != null && date.compareTo(bestDate) >= 0)) {
        continue;
      }
      final rels = r['relations'] is List ? r['relations'] as List : const [];
      if (rels.any(
        (rel) =>
            rel is Map &&
            rel['work'] is Map &&
            (rel['work'] as Map)['id'] == workId &&
            _isCover(rel),
      )) {
        continue;
      }
      final credit = r['artist-credit'];
      final a = credit is List && credit.isNotEmpty && credit.first is Map
          ? (credit.first as Map)['artist']
          : null;
      if (a is! Map || a['id'] is! String || a['name'] is! String) continue;
      bestDate = date;
      best = MbRecording(
        id: r['id'] as String,
        title: r['title'] as String,
        artistId: a['id'] as String,
        artistName: a['name'] as String,
        length: r['length'] is num ? (r['length'] as num).toInt() : null,
      );
    }
    return best;
  }

  static bool _isCover(Map rel) =>
      rel['attributes'] is List &&
      (rel['attributes'] as List).contains('cover');

  /// The genre of a recording of [title] by [artist] that lasts [durationMs]
  /// (within 3 s when MusicBrainz knows its length), null when none is sure.
  /// The recording's own genre counts with 2 votes or more; otherwise the
  /// artist's most voted one stands in. Capitalised like Wikipedia's titles.
  /// With an [isrc] the recording is looked up by it first, by text otherwise.
  Future<String?> genreFor(
    String title,
    String artist,
    int durationMs, {
    String? isrc,
    CancelToken? cancel,
  }) async {
    bool near(MbRecording r) =>
        r.length == null || (r.length! - durationMs).abs() <= 3000;
    final byIsrc = isrc == null
        ? const <MbRecording>[]
        : await recordingsByIsrc(
            isrc,
            durationMs,
            title: title,
            artist: artist,
            cancel: cancel,
          );
    // No ISRC match of the right length: the text search decides.
    final rec =
        byIsrc.where(near).firstOrNull ??
        (await recordings(
          title,
          artist,
          studioOnly: true,
          cancel: cancel,
        )).where(near).firstOrNull;
    if (rec == null) return null;
    final own = _topGenre(
      await _get('recording/${rec.id}', {'inc': 'genres'}, cancel),
      2,
    );
    final name =
        own ??
        _topGenre(
          await _get('artist/${rec.artistId}', {'inc': 'genres'}, cancel),
          1,
        );
    return name == null ? null : WikipediaClient.titleCase(name);
  }

  static String? _topGenre(Map? data, int minVotes) {
    final genres = data?['genres'];
    if (genres is! List) return null;
    String? best;
    var votes = minVotes - 1;
    for (final g in genres) {
      if (g is! Map || g['name'] is! String || g['count'] is! num) continue;
      if ((g['count'] as num) > votes) {
        best = g['name'] as String;
        votes = (g['count'] as num).toInt();
      }
    }
    return best;
  }

  /// The artist called [name], when MusicBrainz is sure (an exact name and a
  /// high score); null otherwise.
  Future<({String id, String name})?> artist(
    String name, {
    CancelToken? cancel,
  }) async {
    final n = name.replaceAll('"', ' ').trim();
    if (n.isEmpty) return null;
    final a = _artistHit(
      await _get('artist', {'query': 'artist:"$n"', 'limit': '5'}, cancel),
      n,
    );
    return a == null
        ? null
        : (id: a['id'] as String, name: a['name'] as String);
  }

  static Map? _artistHit(Map? data, String name) {
    final list = data?['artists'];
    if (list is! List) return null;
    final want = matchKey(name);
    for (final a in list) {
      if (a is! Map || a['id'] is! String || a['name'] is! String) continue;
      final score = a['score'];
      if (matchKey(a['name'] as String) == want &&
          (score is! num || score >= 90)) {
        return a;
      }
    }
    return null;
  }

  /// Where the artist [name] comes from (D-390): the ISO country of the search hit
  /// (MusicBrainz fills `country` even when the area is a city), else the ISO code of
  /// its area; with neither, the Wikidata item of its links. Null when no artist is sure.
  /// Strict: a 503 or no network throws [MusicBrainzUnavailable], so "not found" is never a guess.
  Future<MbArtistOrigin?> artistOrigin(
    String name, {
    CancelToken? cancel,
  }) async {
    final n = name.replaceAll('"', ' ').trim();
    if (n.isEmpty) return null;
    final a = _artistHit(
      await _get(
        'artist',
        {'query': 'artist:"$n"', 'limit': '5'},
        cancel,
      ),
      n,
    );
    if (a == null) return null;
    final area = a['area'];
    final country =
        _iso(a['country']) ??
        _iso(
          area is Map && area['iso-3166-1-codes'] is List
              ? (area['iso-3166-1-codes'] as List).firstOrNull
              : null,
        );
    if (country != null) return MbArtistOrigin(country: country);
    final links = await _get(
      'artist/${a['id']}',
      {'inc': 'url-rels'},
      cancel,
    );
    return MbArtistOrigin(wikidata: _wikidataOf(links));
  }

  // shortcut: every X?? code (XW worldwide, XE Europe...) is dropped, Kosovo (XK) with them; upgrade if one is missed.
  static String? _iso(Object? code) {
    if (code is! String ||
        !RegExp(r'^[A-Za-z]{2}$').hasMatch(code) ||
        code.toUpperCase().startsWith('X')) {
      return null;
    }
    return code.toUpperCase();
  }

  /// The Wikidata item of the artist (`Q…`), or null.
  Future<String?> artistWikidata(String artistId, {CancelToken? cancel}) async {
    final data = await _get('artist/$artistId', {'inc': 'url-rels'}, cancel);
    return _wikidataOf(data);
  }

  /// The Wikidata item of the *song* a recording is a performance of, or null
  /// (many recordings have no work, and many works no page).
  Future<String?> songWikidata(
    String recordingId, {
    CancelToken? cancel,
  }) async {
    final rec = await _get('recording/$recordingId', {
      'inc': 'work-rels',
    }, cancel);
    final rels = rec?['relations'];
    if (rels is! List) return null;
    for (final r in rels) {
      final work = r is Map ? r['work'] : null;
      if (work is! Map || work['id'] is! String) continue;
      final data = await _get('work/${work['id']}', {
        'inc': 'url-rels',
      }, cancel);
      final q = _wikidataOf(data);
      if (q != null) return q;
    }
    return null;
  }

  static final _qid = RegExp(r'/(Q\d+)$');

  static String? _wikidataOf(Map? data) {
    final rels = data?['relations'];
    if (rels is! List) return null;
    for (final r in rels) {
      if (r is! Map || r['type'] != 'wikidata') continue;
      final url = r['url'];
      final res = url is Map ? url['resource'] : null;
      final m = res is String ? _qid.firstMatch(res) : null;
      if (m != null) return m.group(1);
    }
    return null;
  }
}
