import 'package:dio/dio.dart';

import '../net/http_client.dart';
import '../search/query_cleaner.dart';
import '../../../core/text_utils.dart' show normalize;
import '../../../core/artist_key.dart';

class LyricsResult {
  const LyricsResult({this.plain, this.synced, this.instrumental = false});

  final String? plain, synced;

  /// LRCLIB says the track has no lyrics because it is instrumental (D-684).
  final bool instrumental;

  bool get isEmpty =>
      (plain == null || plain!.isEmpty) && (synced == null || synced!.isEmpty);
}

class LrclibClient {
  LrclibClient(this._web);

  final WebClient _web;

  static const _base = 'https://lrclib.net/api';

  Future<LyricsResult?> find({
    required String title,
    required String artist,
    String? album,
    int? durationSec,
    CancelToken? cancel,
    bool strict = false,
    bool ignoreDuration = false,
  }) async {
    if (artist.trim().isEmpty) return null;
    final primary = extractPrimaryArtist(artist);
    final core = coreTitle(title);
    final attempts = <(String, String)>[(artist, title)];
    if (primary != artist || core != title) attempts.add((primary, core));
    // A karaoke video runs a different length from the song: only /search, no duration.
    if (!ignoreDuration) {
      for (final (a, t) in attempts) {
        final get = await _web.getJson(
          '$_base/get',
          query: {
            'artist_name': a,
            'track_name': t,
            if (album != null && album.isNotEmpty) 'album_name': album,
            if (durationSec != null) 'duration': '$durationSec',
          },
          cancel: cancel,
          strict: strict,
        );
        final direct = _validated(get, artist, durationSec);
        if (direct != null) return direct;
      }
    }
    for (final (a, t) in attempts) {
      final search = await _web.getJson(
        '$_base/search',
        query: {'track_name': t, 'artist_name': a},
        cancel: cancel,
        strict: strict,
      );
      if (search is List) {
        for (final item in search) {
          final ok = _validated(
            item,
            artist,
            ignoreDuration ? null : durationSec,
            title: ignoreDuration ? t : null,
            flagTitle: t,
          );
          if (ok != null) return ok;
        }
      }
    }
    return null;
  }

  /// [title]: with no duration to check, the title must be the one asked for.
  LyricsResult? _validated(
    Object? item,
    String artist,
    int? durationSec, {
    String? title,
    String? flagTitle,
  }) {
    if (item is! Map) return null;
    final by = '${item['artistName'] ?? ''}'.toLowerCase().trim();
    final want = artist.toLowerCase().trim();
    if (by.isEmpty || !(by == want || by.contains(want) || want.contains(by))) {
      return null;
    }
    if (title != null) {
      final got = _titleKey('${item['trackName'] ?? ''}');
      final want = _titleKey(title);
      if (want.isEmpty || got != want) return null;
    }
    final d = item['duration'];
    if (durationSec != null && d is num) {
      if ((d - durationSec).abs() > 3) return null;
    }
    if (item['instrumental'] == true) {
      // From /search the flag counts only for the same title (D-700): an interlude is not the song.
      if (flagTitle != null && _titleKey('${item['trackName'] ?? ''}') != _titleKey(flagTitle)) {
        return null;
      }
      return const LyricsResult(instrumental: true);
    }
    final result = LyricsResult(
      plain: item['plainLyrics'] as String?,
      synced: item['syncedLyrics'] as String?,
    );
    return result.isEmpty ? null : result;
  }
}

final _remaster = RegExp(r'[\(\[][^\)\]]*remaster[^\)\]]*[\)\]]', caseSensitive: false);
final _nonAlnum = RegExp(r'[^\p{L}\p{N}]', unicode: true);

/// Letters and digits only, «&» as «and»: «Mr. Brightside» = «Mr Brightside».
String _titleKey(String t) => normalize(
  coreTitle(t.replaceAll(_remaster, ' ')),
).replaceAll('&', 'and').replaceAll(_nonAlnum, '');
