import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data' show BytesBuilder;

import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/share/share_fragment.dart' show cleanShareText, isVideoId;
import '../../data/sync/track_meta.dart';
import '../online/ytdlp/youtube_urls.dart' show youtubeVideoId;

const kMaxM3u8FileBytes = 8 * 1024 * 1024;
const kMaxM3u8Rows = 5000;
const kMaxM3u8LineChars = 128 * 1024;
const kMaxM3u8MetaBytes = 128 * 1024;
const _maxText = 200, _maxName = 120; // title/artist/query, playlist name
const _maxSeconds = 86400;

class SharedM3u8Row {
  const SharedM3u8Row({required this.title, required this.artist, this.seconds, this.videoId, this.query, this.meta});
  final String title;
  final String artist;
  final int? seconds;
  final String? videoId;

  /// Set for a row without [videoId]: what to search for.
  final String? query;
  final TrackMeta? meta;
}

class SharedM3u8 {
  const SharedM3u8(this.name, this.rows, {int? totalRows}) : _total = totalRows;
  final String name;
  final List<SharedM3u8Row> rows;

  /// Rows the file has, also those past [kMaxM3u8Rows] that [rows] does not keep.
  int get totalRows => _total ?? rows.length;
  final int? _total;
}

/// Reads [path] only when it is at most 8 MB (checked while reading); null when too big or unreadable.
Future<SharedM3u8?> readSharedM3u8File(String path) async {
  try {
    // Bounded stream: a FIFO or special file may lie about length().
    final b = BytesBuilder(copy: false);
    await for (final c in File(path).openRead()) {
      b.add(c);
      if (b.length > kMaxM3u8FileBytes) return null;
    }
    final bytes = b.takeBytes();
    final name = p.basenameWithoutExtension(path);
    // Up to 8 MB: decoded and parsed off the UI isolate.
    return await Isolate.run(() => readSharedM3u8(name, utf8.decode(bytes, allowMalformed: true)));
  } catch (e, st) {
    AppLog.w('m3u8: cannot read the file', e, st);
    return null;
  }
}

/// Parses a received m3u/m3u8. Hostile input: it never touches the disk, no line is ever opened as a path.
SharedM3u8 readSharedM3u8(String name, String text) {
  final rows = <SharedM3u8Row>[];
  var listName = '';
  String? extTitle, extArtist;
  int? extSeconds;
  var hasExt = false, total = 0;
  TrackMeta? meta;
  var start = text.startsWith('\uFEFF') ? 1 : 0;
  while (start <= text.length) {
    var end = text.indexOf('\n', start);
    if (end < 0) end = text.length;
    final raw = text.substring(start, end);
    start = end + 1;
    if (raw.length > kMaxM3u8LineChars) {
      // An oversize `#` line is dropped alone; an oversize URL line closes the pending row.
      if (!raw.trimLeft().startsWith('#')) {
        hasExt = false;
        meta = null;
      }
      continue;
    }
    final line = raw.trim();
    if (line.isEmpty) continue;
    if (line.startsWith('#')) {
      if (line.startsWith('#PLAYLIST:')) {
        if (listName.isEmpty) listName = cleanShareText(line.substring(10), _maxName);
      } else if (line.startsWith('#EXTINF:')) {
        final rest = line.substring(8);
        final comma = rest.indexOf(',');
        final head = comma < 0 ? rest : rest.substring(0, comma);
        final s = double.tryParse(head.trim().split(' ').first);
        extSeconds = s != null && s.isFinite && s > 0 && s <= _maxSeconds ? s.round() : null;
        final label = comma < 0 ? '' : rest.substring(comma + 1).trim();
        final dash = label.indexOf(' - ');
        extArtist = dash < 0 ? '' : cleanShareText(label.substring(0, dash), _maxText);
        extTitle = cleanShareText(dash < 0 ? label : label.substring(dash + 3), _maxText);
        hasExt = true;
        meta = null;
      } else if (line.startsWith('#FK-META:')) {
        meta = _decodeMeta(line.substring(9).trim());
      }
      continue;
    }
    // A URL-or-path line: it closes the pending #EXTINF / #FK-META whatever it is.
    final title = hasExt ? extTitle! : '';
    final artist = hasExt ? extArtist! : '';
    final label = hasExt ? (artist.isEmpty ? title : '$artist $title') : '';
    final secs = hasExt ? extSeconds : null;
    final m = meta;
    hasExt = false;
    meta = null;
    final id = youtubeVideoId(line);
    if (id != null && isVideoId(id)) {
      total++;
      if (rows.length < kMaxM3u8Rows) rows.add(SharedM3u8Row(title: title, artist: artist, seconds: secs, videoId: id, meta: m));
      continue;
    }
    final sq = _searchQuery(line);
    final q = sq ?? (label.isEmpty ? null : label);
    if (q == null || q.isEmpty) continue;
    total++;
    if (rows.length < kMaxM3u8Rows) {
      rows.add(SharedM3u8Row(title: title.isEmpty ? q : title, artist: artist, seconds: secs, query: q, meta: m));
    }
  }
  return SharedM3u8(listName.isNotEmpty ? listName : name, rows, totalRows: total);
}

String? _searchQuery(String line) {
  try {
    final u = Uri.tryParse(line);
    if (u == null || u.scheme != 'https' || u.host != 'music.youtube.com' || u.path != '/search') return null;
    final q = cleanShareText(u.queryParameters['q'] ?? '', _maxText);
    return q.isEmpty ? null : q;
  } on FormatException {
    return null; // a bad %-escape (`q=%FF`): this row only
  }
}

TrackMeta? _decodeMeta(String b64) {
  if (b64.isEmpty || b64.length > kMaxM3u8MetaBytes * 4 ~/ 3 + 4) return null;
  try {
    final bytes = base64Url.decode(base64Url.normalize(b64));
    if (bytes.length > kMaxM3u8MetaBytes) return null;
    return TrackMeta.tryParse(jsonDecode(utf8.decode(bytes)));
  } catch (e) {
    AppLog.d('m3u8: bad #FK-META, row kept without it: $e');
    return null;
  }
}
