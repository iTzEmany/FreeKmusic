/// An id in the play queue: a library track row (> 0) or an online entry, radio station or LAN
/// source of this session (< 0). Stays an `int` on the wire (DB, prefs, `MediaItem.id`).
extension type const QueueId(int value) {
  /// Online entries, radio stations and LAN sources have negative ids; library rows are > 0.
  bool get isOnline => value < 0;

  /// The library row id, or null for an online entry (it has no row).
  TrackId? get trackId => value < 0 ? null : TrackId(value);
}

/// The id of a row of the tracks table: what the write APIs (favorite, playlist, listens, lyrics, tags) take.
extension type const TrackId(int value) implements int {}
