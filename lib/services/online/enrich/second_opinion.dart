import '../../../core/text/song_key.dart';
import 'package:dio/dio.dart';

import '../../../core/app_log.dart';
import '../../../core/import_row.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/track_repository.dart';
import '../../../data/library/track_matcher.dart';
import '../../covers/cover_store.dart' show TrackOwnCover;
import 'enrich_engine.dart';
import '../../../data/repositories/enrich_parts.dart';
import 'enrich_writer.dart';
import 'enrichment_proposal.dart';
import 'metadata_resolver.dart' show ResolvedMeta;
import '../catalog/innertube_client.dart';
import '../catalog/itunes_client.dart';
import '../catalog/musicbrainz_client.dart';
import '../../../core/online/yt_types.dart';
import '../catalog/ytm_song_parser.dart' show ytmMatches;
import '../catalog/ytm_catalog.dart';
import '../../../core/artist_key.dart';
import '../../../core/clock.dart';

enum SecondOpinionKind {
  /// YouTube Music answered and nothing in it is sure to be this song.
  notConfirmed,

  /// A result is certainly this song; whatever was missing got filled.
  confirmed,

  /// The search could not be made (offline, unreadable answer): ask again later.
  networkError,

  /// YouTube said «too many requests»: stop and leave the source alone.
  throttled,
}

class SecondOpinionOutcome {
  const SecondOpinionOutcome(
    this.kind, {
    this.written = const {},
    this.videoId,
  });

  final SecondOpinionKind kind;

  /// The fields filled in, empty when none.
  final Set<EnrichField> written;
  final String? videoId;
}

/// A second opinion from YouTube Music on a track the first sources left with
/// holes: the song is looked up by title and artist, and only a result that
/// is certainly the same recording (same length within 3 s, sure score) is
/// believed. Then, and only for empty fields, artist, album, cover, year,
/// track number, genre (MusicBrainz) and lyrics are filled in.
class SecondOpinion {
  SecondOpinion({
    required this.client,
    required this.catalog,
    required this.engine,
    required this.musicBrainz,
    required this.tracks,
    required this.hl,
  });

  final InnerTubeClient client;
  final YtmCatalog catalog;
  final EnrichEngine engine;
  final MusicBrainzClient musicBrainz;
  final TrackRepository tracks;
  final String Function() hl;

  static const _maxDuration = Duration(minutes: 20);
  static const _durationSlack = Duration(seconds: 3);

  Future<SecondOpinionOutcome> check(Track track, {CancelToken? cancel}) async {
    final t = await tracks.getById(track.id) ?? track;
    if (t.durationMs <= 0) {
      return const SecondOpinionOutcome(SecondOpinionKind.notConfirmed);
    }
    final List<YtResult> results;
    try {
      await engine.limiter.wait();
      final artist = (t.artist ?? '').trim();
      results = await client.searchSongs(
        '${t.title} $artist'.trim(),
        cancel: cancel,
      );
    } on YtException catch (e) {
      return _failed(e, e.kind == YtErrorKind.rateLimited);
    } on InnerTubeChanged catch (e) {
      return _failed(e, false);
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      return _failed(e, false);
    }
    final hit = _confirmed(t, results);
    if (hit == null) {
      return const SecondOpinionOutcome(SecondOpinionKind.notConfirmed);
    }
    return _fill(t, hit, cancel);
  }

  SecondOpinionOutcome _failed(Object e, bool rateLimited) {
    AppLog.w('second opinion search failed: $e');
    return SecondOpinionOutcome(
      rateLimited
          ? SecondOpinionKind.throttled
          : SecondOpinionKind.networkError,
    );
  }

  YtResult? _confirmed(Track t, List<YtResult> results) {
    final artist = (t.artist ?? '').trim();
    final row = ImportRow(
      index: 0,
      title: t.title,
      artists: [if (artist.isNotEmpty) artist],
      album: t.album,
      durationMs: t.durationMs,
    );
    final scored = [for (final r in results) (r, scoreCandidate(row, r))];
    YtResult? best;
    var bestScore = 0.0;
    for (final (r, score) in scored) {
      final d = r.duration;
      if (r.albumId == null || (d != null && d > _maxDuration)) continue;
      if (!ytmMatches(
        d,
        t.durationMs,
        slackMs: _durationSlack.inMilliseconds,
        titleOk: score >= sureThreshold,
      )) {
        continue;
      }
      if (artist.isEmpty) {
        // Homonyms: with no artist to compare, the title must be the same and
        // no other artist may sing a song just as good a match.
        if (songKey(r.title) != songKey(t.title)) continue;
        final who = matchKey(r.artists.firstOrNull ?? '');
        final rival = scored.any(
          (o) =>
              o.$2 >= sureThreshold &&
              matchKey(o.$1.artists.firstOrNull ?? '') != who,
        );
        if (rival) continue;
      }
      if (score > bestScore) {
        best = r;
        bestScore = score;
      }
    }
    return best;
  }

  Future<SecondOpinionOutcome> _fill(
    Track t,
    YtResult r,
    CancelToken? cancel,
  ) async {
    final fields = <EnrichField>{};
    var limited = false;
    final resultArtist = r.artists.firstOrNull;
    var artist = (t.artist ?? '').trim().isEmpty && !t.userEdited
        ? resultArtist
        : null;
    if (artist != null) fields.add(EnrichField.artist);
    // A local album that is another one: the song is the same but the file
    // belongs to a different release, so only the artist is believed.
    final differentAlbum =
        t.album != null &&
        (r.album == null || songKey(t.album!) != songKey(r.album!));
    String? album, cover, genre, lyrics;
    int? year, number;
    if (!differentAlbum) {
      if (t.album == null && r.album != null && !t.userEdited) {
        album = r.album;
        fields.add(EnrichField.album);
      }
      // A cover with no album would spread to the whole «unknown|dir» key.
      final wantCover = !t.hasCover && (album != null || t.album != null);
      if (t.year == null || t.trackNumber == null || wantCover) {
        try {
          final page = (await catalog.album(r.albumId!, hl())).value;
          if (t.year == null) year = int.tryParse(page.year ?? '');
          if (wantCover) cover = page.coverUrl;
          if (t.trackNumber == null) {
            number = page.tracks
                .where(
                  (x) =>
                      x.result.id == r.id ||
                      songKey(x.result.title) == songKey(r.title),
                )
                .firstOrNull
                ?.number;
          }
        } on YtException catch (e) {
          limited = e.kind == YtErrorKind.rateLimited;
          AppLog.w('second opinion album page failed: $e');
        } on InnerTubeChanged catch (e) {
          AppLog.w('second opinion album page failed: $e');
        } on DioException catch (e) {
          if (CancelToken.isCancel(e)) rethrow;
          AppLog.w('second opinion album page failed: $e');
        }
      }
      if (year != null) fields.add(EnrichField.year);
      if (cover != null) fields.add(EnrichField.cover);
      if (number != null) fields.add(EnrichField.trackNumber);
      if (t.genre == null && !musicBrainz.resting) {
        try {
          genre = await musicBrainz.genreFor(
            t.title,
            (t.artist ?? '').trim().isEmpty ? resultArtist ?? '' : t.artist!,
            t.durationMs,
            isrc: t.isrc,
            cancel: cancel,
          );
        } on Exception catch (e) {
          // MusicBrainz resting, refusing or down never stops the check.
          if (e is DioException && CancelToken.isCancel(e)) rethrow;
          AppLog.w('second opinion genre skipped: $e');
        }
        if (genre != null) fields.add(EnrichField.genre);
      }
      if (t.lyricsPlain == null && t.lyricsSynced == null && !limited) {
        try {
          await engine.limiter.wait();
          lyrics = await client.lyrics(r.id, cancel: cancel);
        } on YtException catch (e) {
          limited = e.kind == YtErrorKind.rateLimited;
          AppLog.w('second opinion lyrics failed: $e');
        } on InnerTubeChanged catch (e) {
          AppLog.w('second opinion lyrics failed: $e');
        } on DioException catch (e) {
          if (CancelToken.isCancel(e)) rethrow;
          AppLog.w('second opinion lyrics failed: $e');
        }
        if (lyrics != null) fields.add(EnrichField.lyrics);
      }
    }
    // The user may have edited the track meanwhile: drop what is filled now.
    final cur = await tracks.getById(t.id);
    if (cur != null) {
      if (cur.userEdited || (cur.artist ?? '').trim().isNotEmpty) {
        fields.remove(EnrichField.artist);
        artist = null;
      }
      if (cur.userEdited || cur.album != null) {
        fields.remove(EnrichField.album);
        album = null;
      }
      if (cur.trackNumber != null) fields.remove(EnrichField.trackNumber);
      if (cur.hasCover) fields.remove(EnrichField.cover);
      if (cur.year != null) fields.remove(EnrichField.year);
      if (cur.genre != null) fields.remove(EnrichField.genre);
      if (cur.lyricsPlain != null || cur.lyricsSynced != null) {
        fields.remove(EnrichField.lyrics);
      }
    }
    var wrote = false;
    try {
      wrote = await _write(t, fields, artist, album, year, number, genre, cover, lyrics, cancel);
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      AppLog.w('second opinion write failed: $e');
      return SecondOpinionOutcome(
        SecondOpinionKind.networkError,
        videoId: r.id,
      );
    }
    AppLog.i(
      'second opinion: ${r.id} confirmed, wrote ${fields.map((f) => f.name).join(', ')}',
    );
    return SecondOpinionOutcome(
      limited ? SecondOpinionKind.throttled : SecondOpinionKind.confirmed,
      written: wrote ? fields : const {},
      videoId: r.id,
    );
  }

  /// Writes through the engine's committer: the artist first (the commit only
  /// fills the empty fields of the row), the rest as one gather (D-683).
  Future<bool> _write(
    Track t,
    Set<EnrichField> fields,
    String? artist,
    String? album,
    int? year,
    int? number,
    String? genre,
    String? coverUrl,
    String? lyrics,
    CancelToken? cancel,
  ) async {
    if (fields.isEmpty) return false;
    final writer = EnrichWriter(engine.db, tracks);
    // The row as it is now: the user may have edited it since [t] was read.
    var cur = await tracks.getById(t.id);
    if (cur == null) return false; // deleted meanwhile
    if (artist != null && !cur.userEdited && (cur.artist ?? '').trim().isEmpty) {
      await writer.writeFields(
        cur,
        EnrichmentProposal(track: cur, meta: ItunesMatch(title: cur.title, artist: artist)),
        {EnrichField.artist},
      );
      cur = await tracks.getById(t.id) ?? cur;
    }
    final g = EnrichGather(t.id, {EnrichPart.meta: PartOutcome.found})
      ..track = cur
      ..now = nowMs()
      ..plain = lyrics;
    if (album != null || year != null || number != null || genre != null || coverUrl != null) {
      g.meta = ResolvedMeta(
        ItunesMatch(
          title: cur.title,
          artist: cur.artist ?? '',
          album: album,
          year: year,
          genre: genre,
          trackNumber: number,
          artworkUrl: coverUrl,
        ),
        'ytm',
      );
    }
    if (coverUrl != null && !cur.hasOwnCover && cur.coverSource == 0) {
      final key = writer.albumKeyOf(cur, null, album);
      g.cover = await engine.covers.fetch(key, coverUrl, cancel: cancel);
      g.coverAlbum = key;
    }
    final r = (await engine.commit([g])).single;
    // Lost write, or the track gone meanwhile (every part skipped): nothing was filled.
    return !r.lost && r.out[EnrichPart.meta] != PartOutcome.skipped;
  }
}
