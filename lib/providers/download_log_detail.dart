import '../core/online/yt_types.dart';
import '../services/online/ytdlp/download_queue.dart';
import 'add_to_playlist_tag.dart';
import 'episode_download.dart';

/// What a download needs of an address: no user and password, no fragment, of the query only `v`
/// (YouTube). Anything else may be a secret, and the line goes into the backups.
String? _safeUrl(String? url) {
  final u = url == null ? null : Uri.tryParse(url);
  if (u == null || !u.hasAuthority) return null;
  final v = u.query.split('&').where((q) => q.startsWith('v=')).firstOrNull;
  return Uri(scheme: u.scheme, host: u.host, port: u.hasPort ? u.port : null, path: u.path, query: v).toString();
}

/// What the line of a failed download keeps: the cause and enough of the request to do it again.
/// Never the error message: it may hold addresses or paths.
Map<String, Object?> downloadDetail(DownloadItem d) {
  final r = d.result;
  return {
    if (d.error != null) 'reason': d.error!.name,
    'yt': {
      'id': r.id,
      'title': r.title,
      'channel': r.channel,
      'durationMs': r.duration?.inMilliseconds,
      'source': r.source.name,
      'artists': r.artists,
      'album': r.album,
      'thumbnailUrl': _safeUrl(r.thumbnailUrl),
      'webpageUrl': _safeUrl(r.webpageUrl),
      'downloadName': r.downloadName,
      'subdir': r.subdir,
    },
    if (parseAddToPlaylistTag(d.tag).isNotEmpty) 'tag': d.tag,
  };
}

/// The same for an episode; `fromYt` tells which enum [EpisodeDownload] `reason` names.
Map<String, Object?> episodeDetail(EpisodeDownload d) => {
  'kindOf': 'podcast',
  'episodeId': d.episodeId,
  if (d.ytError != null || d.error != null) 'reason': d.ytError?.name ?? d.error!.name,
  if (d.ytError != null) 'fromYt': true,
};

/// The request kept in a line's `detail`; null when it has none or cannot be trusted.
YtResult? ytResultFromDetail(Map<String, Object?>? detail) {
  final m = detail?['yt'];
  if (m is! Map) return null;
  String? s(String k) => m[k] is String ? m[k] as String : null;
  final id = s('id'), title = s('title'), channel = s('channel');
  final source = MediaSource.values.asNameMap()[s('source')];
  if (id == null || id.isEmpty || title == null || channel == null || source == null) return null;
  final ms = m['durationMs'];
  final artists = m['artists'];
  return YtResult(
    id: id,
    title: title,
    channel: channel,
    duration: ms is int ? Duration(milliseconds: ms) : null,
    source: source,
    artists: artists is List ? artists.whereType<String>().toList() : const [],
    album: s('album'),
    thumbnailUrl: s('thumbnailUrl'),
    webpageUrl: s('webpageUrl'),
    downloadName: s('downloadName'),
    subdir: s('subdir'),
  );
}
