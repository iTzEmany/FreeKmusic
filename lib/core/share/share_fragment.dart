import 'dart:convert';
import 'dart:typed_data' show BytesBuilder, ByteData, Endian, Uint8List;
import 'dart:io';

/// Max tracks in one shared link or text (D-702); above it we fall back to m3u8.
const int kMaxSharedTracks = 50;

const int _maxTitle = 120;
// A search row (D-713) keeps the artist and the title short: 50 rows must stay a short link.
const int _maxRowArtist = 60;
const int _maxRowTitle = 80;
const int _maxDecompressed = 64 * 1024;
const int _maxSeconds = 86400;
final _secondsChars = RegExp(r'^[0-9]{1,6}$');
const _idLen = 11;

/// The page that opens a shared link (D-702); the fragment after `#` carries the tracks.
const kSharePageUrl = 'https://itzemany.github.io/FreeKmusic/';
final _idChars = RegExp(r'^[A-Za-z0-9_-]+$');

/// A YouTube video id: 11 url-safe characters.
bool isVideoId(String s) => s.length == _idLen && _idChars.hasMatch(s);
// Control, bidi and zero-width characters a title or an artist must not carry (U+200C and U+200D stay: Persian and other scripts, emoji sequences).
// The same set is removed by docs/site/fragment.js.
final _unsafeChars = RegExp(r'[\u0000-\u001F\u007F-\u009F\u200B\u200E\u200F\u202A-\u202E\u2066-\u2069]');
String _clean(String s) => s.replaceAll(_unsafeChars, '');

/// [s] without control/bidi characters, one line, at most [max] characters (what a received .m3u8 text gets).
String cleanShareText(String s, int max) => _clip(_clean(s), max);
// Nothing but spaces and joiners: counts as empty.
bool _blank(String s) => s.replaceAll(RegExp('[\u200C\u200D]'), '').trim().isEmpty;
final _b64Body = RegExp(r'^([A-Za-z0-9_-]+)(={0,2})$');

/// Title of a collection without a name.
const untitledShare = 'Senza titolo';

enum SharedKind {
  track('t'),
  album('a'),
  playlist('p');

  const SharedKind(this.code);
  final String code;
}

/// One track of a shared link: a YouTube video [id] (with optional [artist], [title], [seconds] from FK3), or (no id)
/// an [artist] + [title] to search for (D-713). [seconds] is 0..86400 or null.
class SharedRow {
  const SharedRow.id(String this.id, {this.artist, this.title, this.seconds});
  const SharedRow.search(String this.artist, String this.title, {this.seconds}) : id = null;
  final String? id, artist, title;
  final int? seconds;

  @override
  bool operator ==(Object other) =>
      other is SharedRow && other.id == id && other.artist == artist && other.title == title && other.seconds == seconds;
  @override
  int get hashCode => Object.hash(id, artist, title, seconds);
}

class SharedFragment {
  const SharedFragment(this.kind, this.title, this.rows);
  final SharedKind kind;
  final String title;
  final List<SharedRow> rows;
}

class ShareFragmentError implements Exception {
  const ShareFragmentError(this.message);
  final String message;
  @override
  String toString() => 'ShareFragmentError: $message';
}

String _clip(String s, int max) => String.fromCharCodes(s.replaceAll(RegExp(r'[\r\n\t]'), ' ').trim().runes.take(max));

SharedRow _normalized(SharedRow r) {
  final sec = r.seconds != null && r.seconds! >= 0 && r.seconds! <= _maxSeconds ? r.seconds : null;
  if (r.id == null) {
    final title = _clip(r.title!, _maxRowTitle);
    return SharedRow.search(_clip(r.artist!, _maxRowArtist), title.isEmpty ? untitledShare : title, seconds: sec);
  }
  final artist = _clip(r.artist ?? '', _maxRowArtist), title = _clip(r.title ?? '', _maxRowTitle);
  return SharedRow.id(r.id!, artist: artist.isEmpty ? null : artist, title: title.isEmpty ? null : title, seconds: sec);
}

/// The row without what an over-long link may lose: [step] 0 title, 1 artist, 2 seconds. A search row only loses its
/// seconds (artist and title are its key), so a list that fitted a link before FK3 still does.
SharedRow _strip(SharedRow r, int step) {
  if (r.id == null) return step == 2 ? SharedRow.search(r.artist!, r.title!) : r;
  return switch (step) {
    0 => SharedRow.id(r.id!, artist: r.artist, seconds: r.seconds),
    1 => SharedRow.id(r.id!, title: r.title, seconds: r.seconds),
    _ => SharedRow.id(r.id!, artist: r.artist, title: r.title),
  };
}

String _encodeRows(String head, List<SharedRow> rows) {
  final fk3 = rows.any((r) => r.seconds != null || (r.id != null && (r.artist != null || r.title != null)));
  final payload = fk3
      ? 'FK3\n$head\n${rows.map((r) => '${r.id ?? '~'}\t${r.seconds ?? ''}\t${r.artist ?? ''}\t${r.title ?? ''}').join('\n')}'
      : rows.every((r) => r.id != null)
      ? 'FK1\n$head\n${rows.map((r) => r.id).join()}'
      : 'FK2\n$head\n${rows.map((r) => r.id ?? '~${r.artist}\t${r.title}').join('\n')}';
  return base64Url.encode(gzip.encode(utf8.encode(payload))).replaceAll('=', '');
}

/// `FK1\n<kind>\n<title>\n<ids>` (all rows are ids), with a search row (D-713)
/// `FK2\n<kind>\n<title>\n<row>\n<row>…` where a row is an id or `~<artist>\t<title>`, or, when a row carries
/// metadata (an id row's artist or title, or any row's seconds), `FK3\n<kind>\n<title>\n<row>…` with a row
/// `<id or ~>\t<seconds>\t<artist>\t<title>`; -> gzip -> base64url without padding. The title is non-blank and at most
/// 120 chars; a blank one becomes "Senza titolo". A row keeps at most 60 (artist) + 80 (title) chars; a search row's blank title becomes "Senza titolo".
/// With [maxLength] and a longer result, from the last row to the first the titles, then the artists of id rows, then the seconds of every row are
/// dropped, stopping as soon as it fits (still longer when nothing is left to drop: the caller then sends a file).
String encodeShareFragment(SharedFragment f, {int? maxLength}) {
  final rows = [for (final r in f.rows) _normalized(r)];
  _validate(rows);
  final title = _clip(f.title, _maxTitle);
  final head = '${f.kind.code}\n${title.isEmpty ? untitledShare : title}';
  var out = _encodeRows(head, rows);
  if (maxLength == null) return out;
  for (var step = 0; step < 3 && out.length > maxLength; step++) {
    for (var i = rows.length - 1; i >= 0 && out.length > maxLength; i--) {
      final stripped = _strip(rows[i], step);
      if (stripped == rows[i]) continue;
      rows[i] = stripped;
      out = _encodeRows(head, rows);
    }
  }
  return out;
}

SharedFragment decodeShareFragment(String fragment) {
  try {
    return _decode(fragment);
  } on ShareFragmentError {
    rethrow;
  } on Object catch (e) {
    // base64, gzip and utf8 failures all surface as one typed error.
    throw ShareFragmentError('illegible fragment: ${e.runtimeType}'); // never the text: it quotes the link
  }
}

SharedFragment _decode(String fragment) {
  final m = _b64Body.firstMatch(
    fragment.startsWith('#') ? fragment.substring(1) : fragment,
  );
  if (m == null) throw const ShareFragmentError('bad base64url');
  final body = m[1]!;
  final pad = m[2]!.length;
  // Padding is optional, but when present it must be the canonical amount.
  if (body.length % 4 == 1 || (pad != 0 && pad != (4 - body.length % 4) % 4)) {
    throw const ShareFragmentError('bad base64url padding');
  }
  final bytes = base64Url.decode(base64Url.normalize(body));
  final out = BytesBuilder(copy: false);
  final dec = gzip.decoder.startChunkedConversion(_LimitSink(out));
  dec.add(bytes);
  dec.close();
  final raw = out.takeBytes();
  _checkGzipTrailer(bytes, raw);
  // utf8.decode would drop a leading BOM silently; the web page keeps it and refuses the link.
  if (raw.length >= 3 && raw[0] == 0xEF && raw[1] == 0xBB && raw[2] == 0xBF) throw const ShareFragmentError('BOM');
  final lines = utf8.decode(raw).split('\n');
  if (lines.length < 4 || (lines[0] != 'FK1' && lines[0] != 'FK2' && lines[0] != 'FK3') || (lines[0] == 'FK1' && lines.length != 4)) {
    throw const ShareFragmentError('bad prefix or layout');
  }
  final kind = SharedKind.values.firstWhere(
    (k) => k.code == lines[1],
    orElse: () => throw const ShareFragmentError('unknown kind'),
  );
  final title = _clean(lines[2]);
  if (_blank(title) || lines[2].runes.length > _maxTitle) {
    throw const ShareFragmentError('bad title');
  }
  final rows = switch (lines[0]) {
    'FK1' => _idRows(lines[3]),
    'FK2' => [for (final l in lines.skip(3)) _row(l)],
    _ => [for (final l in lines.skip(3)) _row3(l)],
  };
  _validate(rows);
  if (kind == SharedKind.track && rows.length != 1) throw const ShareFragmentError('a track link holds one row');
  return SharedFragment(kind, title, rows);
}

List<SharedRow> _idRows(String s) {
  if (s.isNotEmpty && !_idChars.hasMatch(s)) {
    throw const ShareFragmentError('invalid id characters');
  }
  if (s.length % _idLen != 0) throw const ShareFragmentError('bad ids length');
  return [for (var i = 0; i < s.length; i += _idLen) SharedRow.id(s.substring(i, i + _idLen))];
}

SharedRow _row(String l) {
  if (!l.startsWith('~')) {
    if (!isVideoId(l)) throw const ShareFragmentError('bad row');
    return SharedRow.id(l);
  }
  final parts = l.substring(1).split('\t');
  final title = parts.length == 2 ? _clean(parts[1]) : '';
  if (parts.length != 2 || _blank(title) || parts[1].runes.length > _maxRowTitle || parts[0].runes.length > _maxRowArtist) {
    throw const ShareFragmentError('bad search row');
  }
  return SharedRow.search(_clean(parts[0]), title);
}

/// `<id or ~>\t<seconds>\t<artist>\t<title>`: exactly 4 fields; seconds empty or 1-6 ASCII digits, at most 86400.
SharedRow _row3(String l) {
  final p = l.split('\t');
  if (p.length != 4) throw const ShareFragmentError('bad FK3 row');
  final id = p[0], sec = p[1], artist = _clean(p[2]), title = _clean(p[3]);
  if (sec.isNotEmpty && !_secondsChars.hasMatch(sec)) throw const ShareFragmentError('bad seconds');
  final seconds = sec.isEmpty ? null : int.parse(sec);
  if (seconds != null && seconds > _maxSeconds) throw const ShareFragmentError('bad seconds');
  if (p[2].runes.length > _maxRowArtist || p[3].runes.length > _maxRowTitle) throw const ShareFragmentError('bad row length');
  if (id == '~') {
    if (_blank(title)) throw const ShareFragmentError('bad search row');
    return SharedRow.search(artist, title, seconds: seconds);
  }
  if (!isVideoId(id)) throw const ShareFragmentError('bad row');
  return SharedRow.id(id, artist: artist.isEmpty ? null : artist, title: title.isEmpty ? null : title, seconds: seconds);
}

/// dart:io does not check the gzip trailer: a truncated stream, trailing bytes or
/// a zlib stream would pass. Require the last 8 bytes to be CRC32 + ISIZE of [raw].
void _checkGzipTrailer(Uint8List gz, Uint8List raw) {
  if (gz.length < 18 || gz[0] != 0x1f || gz[1] != 0x8b || gz[2] != 8) {
    throw const ShareFragmentError('not gzip');
  }
  final t = ByteData.sublistView(gz, gz.length - 8);
  if (t.getUint32(0, Endian.little) != _crc32(raw) ||
      t.getUint32(4, Endian.little) != raw.length) {
    throw const ShareFragmentError('bad gzip trailer');
  }
}

int _crc32(Uint8List data) {
  var c = 0xFFFFFFFF;
  for (final b in data) {
    c ^= b;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? (c >> 1) ^ 0xEDB88320 : c >> 1;
    }
  }
  return c ^ 0xFFFFFFFF;
}

void _validate(List<SharedRow> rows) {
  if (rows.isEmpty) throw const ShareFragmentError('no ids');
  if (rows.length > kMaxSharedTracks) {
    throw const ShareFragmentError('too many tracks');
  }
  for (final r in rows) {
    final id = r.id;
    if (id != null && !isVideoId(id)) throw ShareFragmentError('invalid id: $id');
  }
}

class _LimitSink extends ByteConversionSinkBase {
  _LimitSink(this._out);
  final BytesBuilder _out;

  @override
  void add(List<int> chunk) {
    _out.add(chunk);
    if (_out.length > _maxDecompressed) {
      throw const ShareFragmentError('payload too large');
    }
  }

  @override
  void close() {}
}
