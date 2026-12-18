import '../../../core/app_log.dart';
import '../../../core/text_utils.dart';
import 'innertube_json.dart';

final _playlistId = RegExp(r'^VL[A-Za-z0-9_-]+$');
const _playlistType = 'MUSIC_PAGE_TYPE_PLAYLIST';

/// A playlist published by a YouTube user, found by the playlists filter of
/// the search. [url] opens in the online playlist page (listed via yt-dlp).
/// The answer carries no track count (only «56K views»), so there is none.
typedef YtmPlaylistHit = ({String url, String title, String author, String? thumbnailUrl});

/// The playlists of a YouTube Music search filtered on community playlists,
/// best first. Second column: `Author • 56K views`. Never throws: an answer of
/// another shape is an empty list (the row is a bonus), logged.
List<YtmPlaylistHit> parsePlaylistSearch(Map data) {
  final contents = data['contents'];
  if (contents is! Map || !contents.containsKey('tabbedSearchResultsRenderer')) {
    AppLog.w('playlist search: answer of an unknown shape');
    return const [];
  }
  final out = <YtmPlaylistHit>[];
  final seen = <String>{};
  final items = collectRenderers(contents, 'musicResponsiveListItemRenderer');
  for (final item in items) {
    final nav = {'navigationEndpoint': item['navigationEndpoint']};
    final id = browseIdOf(nav);
    if (pageTypeOf(nav) != _playlistType || id == null || !_playlistId.hasMatch(id)) continue;
    final columns = [
      for (final c in item['flexColumns'] is List ? item['flexColumns'] as List : const [])
        if (c is Map && c['musicResponsiveListItemFlexColumnRenderer'] is Map)
          (c['musicResponsiveListItemFlexColumnRenderer'] as Map)['text'],
    ];
    final title = columns.isEmpty ? '' : htmlUnescape(runsText(columns[0])).trim();
    if (title.isEmpty) continue;
    final groups = bulletGroups(columns.length > 1 ? columns[1] : null);
    final url = 'https://www.youtube.com/playlist?list=${id.substring(2)}';
    if (!seen.add(url)) continue;
    out.add((
      url: url,
      title: title,
      author: groups.isEmpty ? '' : htmlUnescape(groupText(groups.first)),
      thumbnailUrl: pickThumbnail(item['thumbnail'], minWidth: 120),
    ));
  }
  if (out.isEmpty && items.isNotEmpty) AppLog.w('playlist search: ${items.length} items, none a playlist (filter degraded?)');
  return out;
}
