/// One criterion of «Ordina per», for every kind of list.
enum SortKey {
  /// «Ordine personale» for playlists and radios, «Predefinito» for tracks.
  personal,
  title,
  artist,
  album,
  year,
  added,
  recent,
  plays,
  duration,
  trackCount,
  albumCount,
  favorited,
  followed,
  lastEpisode,

  /// Downloaded episodes not heard yet (podcasts).
  toListen,

  /// The date an episode came out.
  published;

  /// Direction a criterion starts with in the Library: latest and most first.
  bool get ascendingByDefault => switch (this) {
    added || recent || plays || favorited || followed || lastEpisode || toListen || published => false,
    _ => true,
  };

  /// Track lists (and an open playlist) also start year and duration from the top.
  bool get ascendingForTracks => ascendingByDefault && this != year && this != duration;
}

/// A criterion with its direction, saved as «criterion:asc|desc».
class SortSpec {
  const SortSpec(this.key, this.ascending);

  /// [key] in the direction a track list starts with.
  SortSpec.tracks(SortKey key) : this(key, key.ascendingForTracks);

  static const personal = SortSpec(SortKey.personal, true);
  static const title = SortSpec(SortKey.title, true);
  static const artist = SortSpec(SortKey.artist, true);
  static const album = SortSpec(SortKey.album, true);
  static const year = SortSpec(SortKey.year, false);
  static const added = SortSpec(SortKey.added, false);
  static const duration = SortSpec(SortKey.duration, false);

  final SortKey key;
  final bool ascending;

  /// Null on an unknown criterion. `alpha` is the old saved name of `title`.
  static SortSpec? parse(String? raw) {
    final parts = raw?.split(':') ?? const <String>[];
    if (parts.isEmpty) return null;
    final name = parts[0] == 'alpha' ? SortKey.title.name : parts[0];
    final key = SortKey.values.where((k) => k.name == name).firstOrNull;
    if (key == null) return null;
    return SortSpec(key, parts.length < 2 || parts[1] != 'desc');
  }

  String encode() => '${key.name}:${ascending ? 'asc' : 'desc'}';

  @override
  bool operator ==(Object other) => other is SortSpec && other.key == key && other.ascending == ascending;

  @override
  int get hashCode => Object.hash(key, ascending);

  @override
  String toString() => encode();
}

const _trackKeys = [
  SortKey.personal,
  SortKey.title,
  SortKey.artist,
  SortKey.album,
  SortKey.year,
  SortKey.added,
  SortKey.recent,
  SortKey.plays,
  SortKey.duration,
];

/// The screens that remember an order, with their criteria in the sheet's
/// order (the table of phase 261). `genre` is one choice for every genre page.
/// An open playlist offers the criteria of [tracks].
enum ListScreen {
  playlists([SortKey.title, SortKey.added, SortKey.recent, SortKey.plays, SortKey.duration, SortKey.trackCount]),
  albums([
    SortKey.title,
    SortKey.artist,
    SortKey.year,
    SortKey.added,
    SortKey.recent,
    SortKey.plays,
    SortKey.duration,
    SortKey.trackCount,
  ]),
  artists([
    SortKey.title,
    SortKey.added,
    SortKey.recent,
    SortKey.plays,
    SortKey.duration,
    SortKey.albumCount,
    SortKey.trackCount,
  ]),
  tracks(_trackKeys),
  downloaded(_trackKeys),
  genre(_trackKeys),
  /// «Tutti i brani» of one artist: one choice for every artist.
  artistTracks([SortKey.plays, SortKey.title, SortKey.album, SortKey.added]),
  favorites([..._trackKeys, SortKey.favorited]),
  followed([SortKey.title, SortKey.followed]),
  genres([SortKey.title, SortKey.trackCount]),
  podcasts([SortKey.title, SortKey.lastEpisode, SortKey.toListen]),
  /// «Episodi che mi piacciono»; `album` is the podcast there.
  likedEpisodes([SortKey.favorited, SortKey.title, SortKey.album, SortKey.published, SortKey.duration]),
  radios([SortKey.personal, SortKey.title, SortKey.added]);

  const ListScreen(this.keys);

  final List<SortKey> keys;
}
