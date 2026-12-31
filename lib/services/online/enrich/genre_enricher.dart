import 'package:dio/dio.dart';

import '../../../core/app_log.dart';
import '../../../core/artist_key.dart';
import '../../../core/clock.dart';
import '../../../core/genres/genre_pick.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/genre_pick_repository.dart';
import '../catalog/discogs_client.dart';
import '../catalog/musicbrainz_client.dart';
import '../net/http_client.dart' show RateLimitedException;
import '../search/query_cleaner.dart' show isGenericArtist;

/// Labels to save under one scope.
typedef GenreSave = ({String scope, GenreSource source, Map<String, int> labels});

/// What the genre part gathered for one track: written by the commit, also when a source did not answer.
class GenreGather {
  final saves = <GenreSave>[];
  /// [failed]: not done, asked again later. [limited]: no source can be asked now. [broken]: a request went wrong.
  bool found = false, failed = false, limited = false, broken = false;

  /// The sources left alone or refused for this track.
  final resting = <String>{};
  bool get rested => resting.isNotEmpty;

  /// Something was left out because it failed a little while ago.
  bool waiting = false;
}

class _Waiting implements Exception {
  const _Waiting();
}

class _Down implements Exception {
  const _Down();
}

/// The `genres` part (phase 273.3): MusicBrainz labels of recording, album and artist, and with the user's key
/// the Discogs styles of the album. The marks (label '') live in `genre_labels` beside the labels:
/// `t:` under [GenreSource.file] = the part is done; under a source = that source was asked for the song;
/// `ar:` / `al:` = the artist or album was asked, with the day in the weight: negative, or positive when no
/// artist of that name was found.
class GenreEnricher {
  GenreEnricher(this.musicBrainz, this.discogs, this.repo, {int Function()? nowMs}) : _nowMs = nowMs ?? _clock;

  static int _clock() => nowMs();

  final MusicBrainzClient musicBrainz;
  final DiscogsClient discogs;
  final GenrePickRepository repo;
  final int Function() _nowMs;

  /// Discogs answers by album scope: the mark is written only when the block commits.
  final _albums = <String, Map<String, int>>{};

  /// An artist is asked again after this long.
  static const artistAgeDays = 180;

  /// A request that failed is not made again for this long: its songs wait, the others go on.
  static const failedRest = Duration(hours: 1);

  /// Different requests failing in a row: the source itself is down, and rests.
  static const downAfter = 3;
  final _failedAt = <String, int>{};
  final _inARow = <String, int>{};
  final _downUntil = <String, int>{};

  /// «Ricontrolla i generi»: nothing remembered from before.
  void forget() {
    _albums.clear();
    _failedAt.clear();
    _inARow.clear();
    _downUntil.clear();
  }

  /// Until the first resting source can be asked again; null when none says.
  Duration? get restsFor {
    final ends = [musicBrainz.restUntil, discogs.restUntil].nonNulls.toList()..sort();
    return ends.isEmpty ? null : ends.first.difference(DateTime.fromMillisecondsSinceEpoch(_nowMs()));
  }

  bool _down(String source) {
    final until = _downUntil[source];
    if (until == null) return false;
    if (_nowMs() < until) return true;
    _downUntil.remove(source);
    _inARow.remove(source);
    return false;
  }

  Future<T> _request<T>(String source, String what, Future<T> Function() ask) async {
    if (_down(source)) throw const _Down();
    final key = '$source $what';
    final at = _failedAt[key];
    if (at != null && _nowMs() - at < failedRest.inMilliseconds) throw const _Waiting();
    try {
      final answer = await ask();
      _inARow.remove(source);
      return answer;
    } on Object catch (e) {
      // A rest, a refusal and a cancel have their own rules.
      if (e is! MusicBrainzUnavailable &&
          e is! RateLimitedException &&
          e is! DiscogsKeyRefused &&
          !(e is DioException && CancelToken.isCancel(e))) {
        _failedAt[key] = _nowMs();
        if (_inARow.update(source, (n) => n + 1, ifAbsent: () => 1) >= downAfter) {
          _downUntil[source] = _nowMs() + failedRest.inMilliseconds;
        }
      }
      rethrow;
    }
  }

  Future<bool> done(int trackId) async =>
      await repo.askedDay(GenrePickRepository.trackScope(trackId), GenreSource.file) != null;

  /// Asks what is missing for [t]; [mbid] is the recording id if the engine already has a sure one.
  Future<GenreGather> gather(Track t, {String? mbid, CancelToken? cancel}) async {
    final g = GenreGather();
    final song = GenrePickRepository.trackScope(t.id);
    final day = _nowMs() ~/ Duration.millisecondsPerDay;
    Map<String, int> marked(Map<String, int> labels, {bool notFound = false}) =>
        {...labels, '': notFound ? day : -day};
    void save(String scope, GenreSource source, Map<String, int>? labels) {
      if (labels?.isNotEmpty ?? false) g.found = true;
      g.saves.add((scope: scope, source: source, labels: marked(labels ?? const {}, notFound: labels == null)));
    }

    final full = (t.artist ?? '').trim();
    final name = extractPrimaryArtist(full).trim();
    final artist = isGenericArtist(name) || GenrePickRepository.isVariousArtists(artistKey(name)) ? null : name;
    final album = (t.album ?? '').trim();
    await _ask(g, 'musicbrainz', () async {
      if (await repo.askedDay(song, GenreSource.musicbrainz) != null) return;
      // The whole credit and its first name are two keys; with one name they are the same.
      final credit = artist == null ? null : GenrePickRepository.creditScope(full);
      final first = artist == null ? null : GenrePickRepository.artistScope(artist);
      Future<bool> due(String? scope) async {
        if (scope == null) return false;
        final asked = await repo.askedDay(scope, GenreSource.musicbrainz);
        return asked == null || day - asked >= artistAgeDays;
      }

      var creditDue = await due(credit);
      var firstDue = first != credit && await due(first);
      bool? creditFound; // what this run learnt about the whole credit, before it is written
      Future<MbLabels?> byName(String scope, String name) =>
          _request('musicbrainz', scope, () => musicBrainz.artistLabels(name, cancel: cancel));
      final rec = mbid == null || mbid.isEmpty
          ? null
          : await _request('musicbrainz', mbid, () => musicBrainz.recordingGenres(mbid, cancel: cancel));
      if (rec != null) {
        for (final e in rec.albums.entries) {
          if (album.isNotEmpty && matchKey(e.key) == matchKey(album)) {
            save(GenrePickRepository.albumScope(t.albumKey), GenreSource.musicbrainz, e.value);
            break;
          }
        }
        // The artist comes in the same answer: no request of its own.
        final by = matchKey(rec.artistName ?? '');
        if (rec.artist.isNotEmpty && creditDue && by == matchKey(full)) {
          save(credit!, GenreSource.musicbrainz, rec.artist);
          creditDue = false;
          creditFound = true;
        } else if (rec.artist.isNotEmpty && firstDue && by == matchKey(artist!)) {
          save(first!, GenreSource.musicbrainz, rec.artist);
          firstDue = false;
        }
      }
      // «Earth, Wind & Fire» is one band: the whole credit first, its first name only when no artist is called so.
      if (creditDue) {
        final found = await byName(credit!, full);
        save(credit, GenreSource.musicbrainz, found);
        creditFound = found != null;
      }
      if (firstDue && !(creditFound ?? !await repo.notFound(credit!, GenreSource.musicbrainz))) {
        save(first!, GenreSource.musicbrainz, await byName(first, artist!));
      }
      save(song, GenreSource.musicbrainz, rec?.song ?? const {});
    });
    var discogsLost = false;
    await _ask(g, 'discogs', () async {
      final albumArtist = (t.albumArtist ?? '').trim();
      final names = albumArtist.isEmpty
          ? {if (artist != null) ...[full, artist]}
          : {if (!GenrePickRepository.isVariousArtists(artistKey(albumArtist))) albumArtist};
      if (names.isEmpty || album.isEmpty) return;
      final scope = GenrePickRepository.albumScope(t.albumKey);
      if (await repo.askedDay(scope, GenreSource.discogs) != null) return;
      try {
        var labels = _albums[scope];
        if (labels == null) {
          for (final n in names) {
            labels = await _request('discogs', '$n - $album', () => discogs.albumLabels(n, album, cancel: cancel));
            if (labels == null || labels.isNotEmpty) break;
          }
          if (labels != null) _albums[scope] = labels;
        }
        if (labels != null) save(scope, GenreSource.discogs, labels);
      } on DiscogsKeyRefused {
        discogsLost = true; // not done; a next run goes without Discogs
      }
    });
    if (discogsLost) g.failed = g.broken = true;
    // The pass ends only when no source is left to ask.
    if (g.rested) {
      g.limited = (g.resting.contains('musicbrainz') || musicBrainz.resting || _down('musicbrainz')) &&
          (g.resting.contains('discogs') || !await discogs.usable || discogs.resting || _down('discogs'));
    }
    if (!g.failed && !g.limited && !g.waiting) g.saves.add((scope: song, source: GenreSource.file, labels: marked(const {})));
    return g;
  }

  Future<void> _ask(GenreGather g, String what, Future<void> Function() body) async {
    try {
      await body();
    } on MusicBrainzUnavailable catch (e) {
      AppLog.w('genres: $what resting', e);
      g.failed = true;
      g.resting.add(what);
    } on _Down {
      g.failed = true;
      g.resting.add(what);
    } on _Waiting {
      g.waiting = true;
    } on RateLimitedException catch (e) {
      AppLog.w('genres: $what refused', e);
      g.failed = true;
      g.resting.add(what);
    } on Object catch (e, st) {
      if (e is DioException && CancelToken.isCancel(e)) rethrow;
      if (e is Error) {
        AppLog.e('genres: $what failed', e, st);
      } else {
        AppLog.w('genres: $what failed', e, st);
      }
      g.failed = g.broken = true;
      if (_down(what)) g.resting.add(what);
    }
  }
}
