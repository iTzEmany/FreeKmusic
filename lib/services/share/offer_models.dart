import 'package:shelf/shelf.dart' show Request;

import '../../core/text_utils.dart';
import '../../data/repositories/stream_key.dart' show isStreamKey;
import '../../data/sync/track_meta.dart';

/// The wire models of an offer: a file, a stream row and the playlist they belong to.
const _audioExts = {
  'mp3', 'flac', 'wav', 'ogg', 'oga', 'opus', 'm4a', 'aac', 'aiff', 'aif',
  'wma', 'webm',
};

const maxOfferItems = 500;
class OfferItem {
  const OfferItem({
    required this.id,
    required this.title,
    this.artist,
    this.album,
    required this.sizeBytes,
    required this.ext,
    this.meta,
    this.hasCover = false,
  });

  final int id;
  final String title;
  final String? artist, album;
  final int sizeBytes;
  final String ext;
  final TrackMeta? meta;
  final bool hasCover;

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'sizeBytes': sizeBytes,
        'ext': ext,
        if (meta != null) 'meta': meta!.toJson(),
        if (hasCover) 'hasCover': true,
      };

  /// Strict parsing of untrusted input; returns null for anything odd.
  static OfferItem? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final size = raw['sizeBytes'];
    final ext = raw['ext'];
    final title = raw['title'];
    if (id is! int || size is! int || ext is! String || title is! String) {
      return null;
    }
    final e = ext.toLowerCase();
    if (!_audioExts.contains(e) || size < 0) return null;
    String? clip(Object? v, int max) =>
        v is String ? (v.length > max ? v.substring(0, max) : v) : null;
    return OfferItem(
      id: id,
      title: clip(title, 200) ?? '',
      artist: clip(raw['artist'], 200),
      album: clip(raw['album'], 200),
      sizeBytes: size,
      ext: e,
      meta: TrackMeta.tryParse(raw['meta']),
      hasCover: raw['hasCover'] == true,
    );
  }

  /// `Artist - Title`, sanitised; never a path.
  String get baseName => sanitizeFileName(
      artist == null || artist!.isEmpty ? title : '$artist - $title');
}

/// A saved stream offered without a file (D-674): the receiver saves the row.
/// Travels in the optional `streams` list, which older versions never read.
const _maxStreamMs = 24 * 3600 * 1000;

class StreamOffer {
  const StreamOffer({required this.key, required this.title, this.artist, this.album, this.durationMs = 0, this.meta, this.shadow = false});

  final String key, title;
  final String? artist, album;
  final int durationMs;
  final TrackMeta? meta;

  /// Not saved on the sender (a shadow row of a playlist, D-761): the receiver keeps it only inside the playlist.
  /// Never on the wire: shadow rows travel in `playlist.shadow`.
  final bool shadow;

  Map<String, Object?> toJson() => {
        'key': key,
        'title': title,
        'artist': artist,
        'album': album,
        'durationMs': durationMs,
        if (meta != null) 'meta': meta!.toJson(),
      };

  /// Strict parsing of untrusted input; null for anything odd.
  static StreamOffer? tryParse(Object? raw, {bool shadow = false}) {
    if (raw is! Map) return null;
    final key = raw['key'], title = raw['title'], dur = raw['durationMs'];
    if (key is! String || title is! String || title.isEmpty || !isStreamKey(key)) return null;
    String? clip(Object? v) => v is String ? (v.length > 200 ? v.substring(0, 200) : v) : null;
    return StreamOffer(
      key: key,
      title: clip(title) ?? '',
      artist: clip(raw['artist']),
      album: clip(raw['album']),
      durationMs: dur is int && dur >= 0 && dur <= _maxStreamMs ? dur : 0,
      meta: TrackMeta.tryParse(raw['meta']),
      shadow: shadow,
    );
  }
}

/// Control, zero-width and bidi-override characters: never part of a name shown to the user.
final _invisible = RegExp('[\u0000-\u001F\u007F-\u009F\u200B-\u200F\u202A-\u202E\u2060-\u2064\u2066-\u2069\uFEFF]');

/// One element of the playlist order: a file of `items` (by id) or a stream of `streams` (by key).
typedef OfferRef = ({int? item, String? stream});

/// The playlist an offer comes from (D-760): optional `playlist` field, which older versions never read.
/// Wire: `{"key": "token", "name": "...", "part": 1, "parts": 1, "order": [{"item": 12}, {"stream": "youtube:abc"}],
/// "shadow": [<stream offer>, ...]}`; `shadow` (unsaved rows, D-761) only when not empty, so older versions never see them.
/// A playlist over [maxOfferItems] travels as `parts` offers with the same `key` (D-762).
class OfferPlaylist {
  const OfferPlaylist({required this.key, required this.name, this.part = 1, this.parts = 1, required this.order, this.shadow = const []});

  final String key, name;
  final int part, parts;
  final List<OfferRef> order;

  /// Stream rows not saved on the sender; the order may cite them like the offer's `streams`.
  final List<StreamOffer> shadow;

  Map<String, Object?> toJson() => {
        'key': key,
        'name': name,
        'part': part,
        'parts': parts,
        'order': [
          for (final r in order)
            if (r.item != null) {'item': r.item} else {'stream': r.stream},
        ],
        if (shadow.isNotEmpty) 'shadow': [for (final s in shadow) s.toJson()],
      };

  /// Strict parsing of untrusted input: null for anything odd (the offer then stays a plain one).
  /// The order may cite ids of [itemIds] and keys of [streamKeys] or of the shadow list; any other element
  /// (unknown type, missing target) is skipped, so a newer sender can add kinds.
  static OfferPlaylist? tryParse(Object? raw, {required Set<int> itemIds, required Set<String> streamKeys}) {
    if (raw is! Map) return null;
    final key = raw['key'], name = raw['name'], part = raw['part'], parts = raw['parts'], order = raw['order'];
    if (key is! String || key.isEmpty || key.length > 64) return null;
    if (name is! String || name.length > 200) return null;
    final clean = name.replaceAll(_invisible, '').trim();
    if (clean.isEmpty) return null;
    if (part is! int || parts is! int || parts < 1 || parts > 1000 || part < 1 || part > parts) return null;
    if (order is! List || order.length > maxOfferItems) return null;
    final rawShadow = raw['shadow'];
    final known = {...streamKeys};
    final candidates = <String, StreamOffer>{
      if (rawShadow is List)
        for (final r in rawShadow.take(maxOfferItems))
          if (StreamOffer.tryParse(r, shadow: true) case final s? when !known.contains(s.key)) s.key: s,
    };
    final seen = {...known, ...candidates.keys};
    final refs = <OfferRef>[];
    for (final e in order) {
      if (e is! Map) continue;
      final item = e['item'], stream = e['stream'];
      if (item is int && stream == null && itemIds.contains(item)) {
        refs.add((item: item, stream: null));
      } else if (stream is String && item == null && seen.contains(stream)) {
        refs.add((item: null, stream: stream));
      }
    }
    // Only the shadow rows the order cites are kept.
    final cited = {for (final r in refs) ?r.stream};
    final shadow = [for (final s in candidates.values) if (cited.contains(s.key)) s];
    return OfferPlaylist(key: key, name: clean, part: part, parts: parts, order: refs, shadow: shadow);
  }
}

/// Context key: the fingerprint proven by a valid signature.
const kCallerKey = 'codecore.caller';

/// Who proved they sent [r] (a certificate fingerprint), or null.
String? callerFingerprint(Request r) => r.context[kCallerKey] as String?;
