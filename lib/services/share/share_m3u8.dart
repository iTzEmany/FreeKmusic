import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/text_utils.dart' show sanitizeFileName, oneLine;
import '../../data/db/app_database.dart' show Track;
import '../../data/sync/track_meta.dart' show TrackMeta;
import 'external_share_text.dart' show shareRowOf;
import 'shared_m3u8_reader.dart' show kMaxM3u8FileBytes, kMaxM3u8LineChars;

/// Most bytes of `#FK-META` lines in one file.
const kMaxShareMetaBytes = 6 * 1024 * 1024;

/// The m3u8 of every row of [tracks], as the link has them (D-713): a YouTube Music link for a row with
/// a video id, else a search of its artist + title (local paths mean nothing to the receiver).
///
/// With [metas] (by track id) each row gets a `#FK-META:<base64url of TrackMeta JSON>` line after its
/// `#EXTINF`, before the URL: other readers skip unknown `#` lines. Past [kMaxShareMetaBytes] of such lines
/// the remaining rows go without. [metas] null: the plain file (the clipboard copy).
String shareM3u8Body(String name, List<Track> tracks, {Map<int, TrackMeta>? metas}) {
  // The whole file must stay within the reader's cap: metas get what the rows leave (and a margin).
  final budget = metas == null
      ? 0
      : [kMaxShareMetaBytes, kMaxM3u8FileBytes - utf8.encode(shareM3u8Body(name, tracks)).length - 4096].reduce((a, b) => a < b ? a : b);
  final b = StringBuffer('#EXTM3U\n#PLAYLIST:${oneLine(name)}\n');
  var metaBytes = 0;
  for (final t in tracks) {
    final r = shareRowOf(t);
    final url = r.id != null
        ? 'https://music.youtube.com/watch?v=${r.id}'
        : 'https://music.youtube.com/search?q=${Uri.encodeQueryComponent('${r.artist} ${r.title}'.trim())}';
    final secs = t.durationMs > 0 ? (t.durationMs / 1000).round() : -1;
    b.write('#EXTINF:$secs,${oneLine((t.artist ?? '').isEmpty ? t.title : '${t.artist} - ${t.title}')}\n');
    if ((t.album ?? '').trim().isNotEmpty) b.write('#EXTALB:${oneLine(t.album!)}\n');
    final m = metas?[t.id];
    if (m != null && metaBytes < budget) {
      // base64url has no newline, whatever the text holds.
      final line = '#FK-META:${base64Url.encode(utf8.encode(jsonEncode(m.toJson())))}\n';
      // A line the reader would drop (its cap) goes unwritten: the row keeps its title without meta.
      if (line.length <= kMaxM3u8LineChars && metaBytes + line.length <= budget) {
        metaBytes += line.length;
        b.write(line);
      }
    }
    b.write('$url\n');
  }
  return b.toString();
}

/// Writes [shareM3u8Body] in [dir], which is ours alone: what an earlier share left there is deleted first.
/// The file appears whole or not at all: a temp file, then a rename ([rename] is for tests).
Future<File> writeShareM3u8(Directory dir, String name, List<Track> tracks, {Map<int, TrackMeta>? metas, Future<File> Function(File tmp, String to)? rename}) async {
  if (await dir.exists()) await dir.delete(recursive: true);
  await dir.create(recursive: true);
  final to = p.join(dir.path, '${sanitizeFileName(name)}.m3u8');
  final tmp = File('$to.tmp');
  try {
    await tmp.writeAsString(shareM3u8Body(name, tracks, metas: metas), flush: true);
    return await (rename?.call(tmp, to) ?? tmp.rename(to));
  } on Object {
    if (await tmp.exists()) await tmp.delete();
    rethrow;
  }
}
