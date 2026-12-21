import '../../data/db/app_database.dart' show Track;
import '../export/playlist_exporter.dart' show streamUrlOf;
import '../../core/share/share_fragment.dart';

/// Rows named in the text before the "…" (the page and the links carry the rest).
const _maxListed = 10;

/// The row of [t] in the shared link (D-713): its YouTube video id (from a streamed row's address, which
/// wins as `videoId` may be old after a demote; else kept at download), else its artist + title for a search.
/// An invalid id counts as none. With [meta] an id row also carries the artist, title and whole seconds of the
/// track (FK3); the QR link leaves them out.
SharedRow shareRowOf(Track t, {bool meta = false}) {
  final id = Uri.tryParse(streamUrlOf(t) ?? '')?.queryParameters['v'] ?? t.videoId;
  final seconds = meta && t.durationMs > 0 ? (t.durationMs / 1000).round() : null;
  if (id == null || !isVideoId(id)) return SharedRow.search(t.artist ?? '', t.title, seconds: seconds);
  return meta ? SharedRow.id(id, artist: t.artist, title: t.title, seconds: seconds) : SharedRow.id(id);
}

/// The page link the app's scanner opens (D-713): [kSharePageUrl] and the fragment of [tracks], with their
/// artist, title and length (FK3) unless [meta] is false; above [_maxLinkChars] the fragment is trimmed (see [encodeShareFragment]).
String shareLink(SharedKind kind, String title, List<Track> tracks, {bool meta = true}) =>
    '$kSharePageUrl#${encodeShareFragment(SharedFragment(kind, title, [for (final t in tracks) shareRowOf(t, meta: meta)]), maxLength: _maxLinkChars - kSharePageUrl.length - 1)}';

/// The short text sent with the share card: the name ([untitled] when it has none) and the page link (no link without tracks);
/// with tracks but no QR on the card, [noQrNote] says why as a last line.
String buildShareCaption(SharedKind kind, String title, List<Track> tracks, {required String untitled, String? noQrNote}) {
  final name = title.trim().isEmpty ? untitled : title;
  if (tracks.isEmpty) return name;
  final note = noQrNote != null && shareCardLink(kind, title, tracks) == null ? '\n$noQrNote' : '';
  return '$name\n${shareLink(kind, title, tracks)}$note';
}

/// Longest link that is still shared as a link; above it an m3u8 file goes instead. Chosen so that
/// 50 tracks with ids fit and a long list of titles does not turn into a link a chat app may cut.
const _maxLinkChars = 2000;

/// Longest link whose QR a phone reads from a picture seen on another phone: 412 bytes is QR version 15
/// at level M (77 modules, about 6 px each at the card's 480 px). Version 20 left about 3.7 px per module. Above it the card has no QR.
const _maxQrLinkChars = 412;

/// True when a QR of [link] stays readable (the card shows it only then, D-713).
bool shareLinkFitsQr(String link) => link.length <= _maxQrLinkChars;

/// The link the card's QR holds: the page link, or null when there are no tracks or it is too long for a QR.
String? shareCardLink(SharedKind kind, String title, List<Track> tracks) {
  if (tracks.isEmpty) return null;
  final link = shareLink(kind, title, tracks, meta: false);
  return shareLinkFitsQr(link) ? link : null;
}

/// True when the tracks do not fit one link (D-702, D-713): more than [kMaxSharedTracks] of them
/// (local files count too) or a link above [_maxLinkChars]. Share an m3u8 file instead.
bool exceedsShareLimit(List<Track> tracks, {SharedKind kind = SharedKind.playlist, String title = ''}) =>
    tracks.length > kMaxSharedTracks || (tracks.isNotEmpty && shareLink(kind, title, tracks).length > _maxLinkChars);

String _label(Track t) => (t.artist ?? '').isEmpty ? t.title : '${t.artist} - ${t.title}';

/// Readable text for a track, album or playlist, within [kMaxSharedTracks] linked tracks:
/// the names, the YouTube Music links and the page link (a track without a video id is searched by name).
String buildShareText(SharedKind kind, String title, List<Track> tracks, {String? subtitle}) {
  final ids = [for (final r in tracks.map(shareRowOf)) ?r.id];
  final lines = <String>[];
  if (kind == SharedKind.track && tracks.isNotEmpty) {
    lines.add(_label(tracks.first));
    if (ids.isNotEmpty) lines.add('https://music.youtube.com/watch?v=${ids.first}');
  } else {
    final name = title.trim().isEmpty ? untitledShare : title;
    lines.add((subtitle ?? '').isEmpty ? name : '$name - $subtitle');
    for (var i = 0; i < tracks.length && i < _maxListed; i++) {
      lines.add('${i + 1}. ${_label(tracks[i])}');
    }
    if (tracks.length > _maxListed) lines.add('…');
    final browseId = tracks.map((t) => t.albumBrowseId).nonNulls.firstOrNull;
    if (kind == SharedKind.album && browseId != null) lines.add('https://music.youtube.com/browse/$browseId');
  }
  if (tracks.isNotEmpty) lines.add(shareLink(kind, title, tracks));
  return lines.join('\n');
}
