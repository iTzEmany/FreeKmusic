enum PlaylistKind { normal, smart }

/// A playlist by kind and id (plain and smart ids overlap), and the one place that spells the strings saved
/// for it: `'<id>'` / `'smart:<id>'` in the per-playlist maps, `'p:<uuid>'` / `'s:<id>'` in `offlinePlaylists`.
class PlaylistRef {
  const PlaylistRef(this.kind, this.id);

  final PlaylistKind kind;
  final int id;

  /// Key in `playlistSorts` and `playlistShuffles` (also the id of a library entry and of a selection).
  String get settingsKey => kind == PlaylistKind.smart ? 'smart:$id' : '$id';

  /// The mark in `offlinePlaylists`; a normal playlist is marked by its [uuid] (null while it has none).
  String? offlineMark([String? uuid]) => switch (kind) {
    PlaylistKind.smart => '$smartPrefix$id',
    PlaylistKind.normal => uuid == null ? null : playlistMark(uuid),
  };

  /// Reads a [settingsKey] back; null for anything else.
  static PlaylistRef? parse(String key) {
    final smart = key.startsWith('smart:');
    final digits = smart ? key.substring(6) : key;
    // Canonical ids only, so that [settingsKey] gives back the key it was read from.
    if (!RegExp(r'^(0|[1-9]\d*)$').hasMatch(digits)) return null;
    final id = int.tryParse(digits);
    return id == null ? null : PlaylistRef(smart ? PlaylistKind.smart : PlaylistKind.normal, id);
  }

  /// Prefixes of the marks in `offlinePlaylists`.
  static const playlistPrefix = 'p:', smartPrefix = 's:', albumPrefix = 'a:';

  static String playlistMark(String uuid) => '$playlistPrefix$uuid';
  static String albumMark(String albumKey) => '$albumPrefix$albumKey';

  @override
  bool operator ==(Object other) => other is PlaylistRef && other.kind == kind && other.id == id;

  @override
  int get hashCode => Object.hash(kind, id);
}
