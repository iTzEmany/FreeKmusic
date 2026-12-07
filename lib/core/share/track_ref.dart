/// Longest folder, path or title of a track reference (a deep path is longer than a key).
const kMaxPathLength = 4096;

/// Longest key or title read from another device or a backup (honest ones are far shorter).
const kMaxKeyLength = 512;

Map<String, Object?> _nonNull(Map<String, Object?> m) =>
    {for (final e in m.entries) if (e.value != null) e.key: e.value};

class TrackRef {
  const TrackRef({
    required this.title,
    this.folder,
    this.relPath,
    this.artist,
    this.durationMs = 0,
    this.sha256,
    this.streamKey,
  });

  /// Root folder the track was found under. For a track outside every folder
  /// it holds the absolute file path and [relPath] is null.
  final String? folder;

  /// Path relative to [folder] (`/` separators).
  final String? relPath;
  final String title;
  final String? artist;
  final int durationMs;
  final String? sha256;

  /// `<source>:<id>` of a streamed track kept in a playlist (its shadow row, D-524);
  /// then [folder] and [relPath] are null. Absent in older backups, and an older app
  /// ignores it and finds the track by title and artist.
  final String? streamKey;

  Map<String, Object?> toJson() => _nonNull({
        'streamKey': streamKey,
        'folder': folder,
        'relPath': relPath,
        'title': title,
        'artist': artist,
        'durationMs': durationMs,
        'sha256': sha256,
      });

  /// Throws [FormatException] on anything [tryParse] rejects.
  factory TrackRef.fromJson(Map<String, dynamic> j, {bool capped = true}) =>
      tryParse(j, capped: capped) ?? (throw const FormatException('malformed track'));

  /// The one reader of a track reference from outside (LAN, backup, Continue): null when a field has the wrong
  /// type, is over its length cap or [durationMs] is not finite. A backup is written by this app from uncapped
  /// tags, so it reads with `capped: false` (the type checks stay).
  static TrackRef? tryParse(Object? j, {bool capped = true}) {
    if (j is! Map) return null;
    String? str(String k, int max) {
      final v = j[k];
      return v is String && (!capped || v.length <= max) ? v : null;
    }

    for (final e in const {
      'title': kMaxPathLength,
      'artist': kMaxKeyLength,
      'folder': kMaxPathLength,
      'relPath': kMaxPathLength,
      'sha256': kMaxKeyLength,
      'streamKey': kMaxKeyLength,
    }.entries) {
      if (j[e.key] != null && str(e.key, e.value) == null) return null;
    }
    final d = j['durationMs'];
    if (d != null && (d is! num || !d.isFinite)) return null;
    return TrackRef(
      folder: j['folder'] as String?,
      relPath: j['relPath'] as String?,
      title: j['title'] as String? ?? '',
      artist: j['artist'] as String?,
      durationMs: (d as num?)?.toInt() ?? 0,
      sha256: j['sha256'] as String?,
      streamKey: j['streamKey'] as String?,
    );
  }
}
