import 'package:dio/dio.dart';

import '../../../core/app_log.dart';
import '../../../data/db/app_database.dart';
import '../../../core/online/google_thumb.dart';
import '../../covers/cover_store.dart';
import 'deezer_client.dart';
import 'deezer_match.dart';
import '../net/http_client.dart';
import 'itunes_client.dart';
import '../../../data/repositories/cover_rows_repository.dart';

bool _never() => false;

/// A header and nothing else is no picture: the smallest real JPEG or PNG is bigger.
const _minPicture = 100;

/// What [CoverFetcher.fetch] came to. [sourceHasNoFile]: the source answered
/// «no such cover» (not a network error); [failed]: a network or save error.
enum CoverResult { saved, albumHasCover, sourceHasNoFile, failed }

/// Cover files: downloaded from the sources and saved in the [CoverStore].
class CoverFetcher {
  CoverFetcher({
    required this.covers,
    required this.web,
    required this.coverRows,
    required this.itunes,
    this.deezer,
    this.useDeezer = _never,
    RateLimiter? limiter,
    DateTime Function()? now,
  }) : limiter = limiter ?? RateLimiter(), _now = now ?? DateTime.now;

  final DateTime Function() _now;

  final CoverStore covers;
  final WebClient web;
  final CoverRowsRepository coverRows;
  final ItunesClient itunes;
  final DeezerClient? deezer;
  final bool Function() useDeezer;

  /// The pause between online lookups, shared with the enrichment.
  final RateLimiter limiter;

  /// Downloads [url] and saves the file of [albumKey]; nothing is asked when
  /// the album has a file already (unless [replace]). A cancellation escapes.
  Future<CoverResult> fetch(String albumKey, String url,
      {bool replace = false, CancelToken? cancel}) async {
    final existing = CoverStore.coverKeyFor(albumKey);
    if (!replace && covers.fileFor(existing) != null) return CoverResult.albumHasCover;
    try {
      final bytes = await web.getBytes(url, maxBytes: CoverStore.maxBytes, cancel: cancel);
      if (bytes == null) return CoverResult.sourceHasNoFile;
      final key =
          await covers.saveFromBytes(albumKey, bytes, 'image/jpeg', overwrite: replace);
      return key == null ? CoverResult.failed : CoverResult.saved;
    } on DioException catch (e, st) {
      if (CancelToken.isCancel(e)) rethrow;
      AppLog.w('cover of $albumKey failed', e, st);
      return CoverResult.failed;
    }
  }

  /// Until this time the host is resting after a 403/429: [fetchStreamCover] asks for nothing.
  DateTime? _restUntil;

  /// Pictures only from the hosts the app's own sources give (YouTube, YouTube Music, SoundCloud).
  static bool pictureHost(Uri u) {
    final h = u.host;
    bool under(String s) => h.length > s.length + 1 && h.endsWith('.$s') && !h.startsWith('.');
    return u.scheme == 'https' && (h == 'i.ytimg.com' || under('googleusercontent.com') || under('ggpht.com') || under('sndcdn.com'));
  }

  /// The key a thumbnail of [albumKey] is saved under: never the album's real cover key, so a thumbnail
  /// is never taken for the real cover (`coverKeyFor(albumKey)` is always a real cover).
  static String thumbKeyOf(String albumKey) => CoverStore.coverKeyFor('thumb|$albumKey');

  /// What a saved stream of [albumKey] can show now without the network: the real cover file, else a thumbnail.
  ({String key, bool real})? _shown(String albumKey) {
    final real = CoverStore.coverKeyFor(albumKey);
    if (covers.fileFor(real) != null) return (key: real, real: true);
    final thumb = thumbKeyOf(albumKey);
    return covers.fileFor(thumb) != null ? (key: thumb, real: false) : null;
  }

  /// The cover of a saved stream from its thumbnail [url] (untrusted: an allowed picture host, https, at most
  /// [CoverStore.maxBytes], and a JPEG or PNG by its first bytes). Asks for the 544 px step of a Google picture.
  /// [albumKeyNow] is the album the row has now, or null when it no longer wants a cover (gone, has one,
  /// hand-picked); it is asked before and after the download and the file is saved under the second answer.
  /// Returns what the row shows: the album's real cover when its file exists (nothing is downloaded), else the
  /// thumbnail under [thumbKeyOf] (`real` false: the row keeps `hasCover` false and the enrichment still looks
  /// for the large cover); null when there is nothing. A network error is logged and gives null; a 403/429
  /// rests the fetcher for [DeezerClient.cooldown]; a cancel escapes.
  Future<({String key, bool real})?> fetchStreamCover(String url, Future<String?> Function() albumKeyNow, {CancelToken? cancel}) async {
    final now = _now();
    if (_restUntil?.isAfter(now) ?? false) return null;
    final uri = Uri.tryParse(url);
    if (uri == null || !pictureHost(uri)) return null;
    final first = await albumKeyNow();
    if (first == null) return null;
    final have = _shown(first);
    if (have != null) return have;
    try {
      final bytes = await web.getBytes(googleThumbAt(url, 544), maxBytes: CoverStore.maxBytes, cancel: cancel);
      final png = bytes != null && bytes.length > _minPicture && bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47;
      final jpeg = bytes != null && bytes.length > _minPicture && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
      if (bytes == null || !(png || jpeg)) return null;
      final album = await albumKeyNow();
      if (album == null) return null;
      final now2 = _shown(album); // the real cover may have come meanwhile; never go back to the small one
      if (now2 != null) return now2;
      final key = await covers.saveFromBytes('thumb|$album', bytes, png ? 'image/png' : 'image/jpeg');
      return key == null ? null : (key: key, real: false);
    } on RateLimitedException catch (e) {
      _restUntil = _now().add(DeezerClient.cooldown);
      AppLog.w('stream covers rest for ${DeezerClient.cooldown.inMinutes} min: $e');
      return null;
    } on DioException catch (e, st) {
      if (CancelToken.isCancel(e)) rethrow;
      if (e.type == DioExceptionType.connectionError) {
        AppLog.w('stream cover: no network ($url)');
      } else {
        AppLog.w('stream cover failed: $url', e, st);
      }
      return null;
    }
  }

  /// [fetch], then points every track of the album at the file.
  Future<CoverResult> apply(String albumKey, String url,
      {bool replace = false, CancelToken? cancel}) async {
    final r = await fetch(albumKey, url, replace: replace, cancel: cancel);
    if (r == CoverResult.saved) {
      await coverRows.setCoverForAlbum(albumKey, true, CoverStore.coverKeyFor(albumKey));
    }
    return r;
  }

  /// The cover of the album named in a playlist file, looked up by album and
  /// artist. Does nothing when the album already has one; true when saved.
  Future<bool> coverForAlbum(Track t, String album, String artist,
      {String? isrc, CancelToken? cancel}) async {
    if (covers.fileFor(CoverStore.coverKeyFor(t.albumKey)) != null) return false;
    final deezerUrl = isrc == null || isrc.isEmpty
        ? null
        : await _deezerCover(isrc, album, cancel);
    if (deezerUrl != null &&
        await apply(t.albumKey, deezerUrl, cancel: cancel) == CoverResult.saved) {
      return true;
    }
    await limiter.wait();
    final found = await itunes.searchAlbum(album, artist, cancel: cancel);
    final url = found?.artworkUrl;
    if (url == null) return false;
    return await apply(t.albumKey, url, cancel: cancel) == CoverResult.saved;
  }

  /// Deezer cover of the record the ISRC belongs to, only when that record is
  /// the CSV's album (not a compilation or box set); null otherwise.
  Future<String?> _deezerCover(
      String isrc, String csvAlbum, CancelToken? cancel) async {
    final dz = deezer;
    if (dz == null || !useDeezer() || dz.isResting) return null;
    try {
      await limiter.wait();
      final hit = await dz.trackByIsrc(isrc, cancel: cancel);
      final ref = hit?.album;
      if (ref == null) return null;
      final full = await dz.album(ref.id, cancel: cancel);
      if (full == null || !checkEdition(csvAlbum, full).albumUsable) return null;
      return full.coverXl;
    } on DeezerNetworkException catch (e) {
      AppLog.w('Deezer cover by ISRC failed: $e');
    } on RateLimitedException catch (e) {
      AppLog.w('Deezer cover by ISRC rate limited: $e');
    }
    return null;
  }
}
