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
  bool found = false, failed = false, limited = false;
}

/// The `genres` part (phase 273.3): MusicBrainz labels of recording, album and artist, and with the user's key
/// the Discogs styles of the album. The marks (label '') live in `genre_labels` beside the labels:
/// `t:` under [GenreSource.file] = the part is done; under a source = that source was asked for the song;
/// `ar:` / `al:` = the artist or album was asked, with the day in the (negative) weight.
class GenreEnricher {
  GenreEnricher(this.musicBrainz, this.discogs, this.repo, {int Function()? nowMs}) : _nowMs = nowMs ?? _clock;

  static int _clock() => nowMs();

  final MusicBrainzClient musicBrainz;
  final DiscogsClient discogs;
  final GenrePickRepository repo;
  final int Function() _nowMs;

  /// An artist is asked again after this long.
  static const artistAgeDays = 180;

  Future<bool> done(int trackId) async =>
      await repo.askedDay(GenrePickRepository.trackScope(trackId), GenreSource.file) != null;

  /// Asks what is missing for [t]; [mbid] is the recording id if the engine already has a sure one.
  Future<GenreGather> gather(Track t, {String? mbid, CancelToken? cancel}) async {
    final g = GenreGather();
    final song = GenrePickRepository.trackScope(t.id);
    final day = _nowMs() ~/ Duration.millisecondsPerDay;
    Map<String, int> marked(Map<String, int> labels) => {...labels, '': -day};
    void save(String scope, GenreSource source, Map<String, int> labels) {
      if (labels.isNotEmpty) g.found = true;
      g.saves.add((scope: scope, source: source, labels: marked(labels)));
    }

    final name = extractPrimaryArtist(t.artist ?? '').trim();
    final artist = isGenericArtist(name) || GenrePickRepository.isVariousArtists(artistKey(name)) ? null : name;
    final album = (t.album ?? '').trim();
    await _ask(g, 'musicbrainz', () async {
      if (await repo.askedDay(song, GenreSource.musicbrainz) != null) return;
      final artistScope = artist == null ? null : GenrePickRepository.artistScope(artist);
      final asked = artistScope == null ? null : await repo.askedDay(artistScope, GenreSource.musicbrainz);
      var artistDue = artistScope != null && (asked == null || day - asked >= artistAgeDays);
      final rec = mbid == null || mbid.isEmpty ? null : await musicBrainz.recordingGenres(mbid, cancel: cancel);
      if (rec != null) {
        for (final e in rec.albums.entries) {
          if (album.isNotEmpty && matchKey(e.key) == matchKey(album)) {
            save(GenrePickRepository.albumScope(t.albumKey), GenreSource.musicbrainz, e.value);
            break;
          }
        }
        // The artist comes in the same answer: no request of its own.
        if (artistDue && rec.artist.isNotEmpty && artistKey(rec.artistName) == artistKey(artist)) {
          save(artistScope, GenreSource.musicbrainz, rec.artist);
          artistDue = false;
        }
      }
      if (artistDue) save(artistScope!, GenreSource.musicbrainz, await musicBrainz.artistLabels(artist!, cancel: cancel));
      save(song, GenreSource.musicbrainz, rec?.song ?? const {});
    });
    var discogsLost = false;
    await _ask(g, 'discogs', () async {
      if (artist == null || album.isEmpty) return;
      final scope = GenrePickRepository.albumScope(t.albumKey);
      if (await repo.askedDay(scope, GenreSource.discogs) != null) return;
      try {
        final labels = await discogs.albumLabels(artist, album, cancel: cancel);
        if (labels != null) save(scope, GenreSource.discogs, labels);
      } on DiscogsKeyRefused {
        discogsLost = true; // not done; a next run goes without Discogs
      }
    });
    if (discogsLost) g.failed = true;
    if (!g.failed && !g.limited) g.saves.add((scope: song, source: GenreSource.file, labels: marked(const {})));
    return g;
  }

  Future<void> _ask(GenreGather g, String what, Future<void> Function() body) async {
    try {
      await body();
    } on MusicBrainzUnavailable catch (e) {
      AppLog.w('genres: $what resting', e);
      g.failed = g.limited = true;
    } on RateLimitedException catch (e) {
      AppLog.w('genres: $what refused', e);
      g.failed = g.limited = true;
    } on Object catch (e, st) {
      if (e is DioException && CancelToken.isCancel(e)) rethrow;
      if (e is Error) {
        AppLog.e('genres: $what failed', e, st);
      } else {
        AppLog.w('genres: $what failed', e, st);
      }
      g.failed = true;
    }
  }
}
