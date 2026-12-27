import '../../../core/text/song_key.dart';
import '../../../data/db/app_database.dart' show Track;
import '../../../data/repositories/library_queries.dart' show ArtistSummary;
import '../../../data/repositories/stream_key.dart' show keyOfStreamPath;
import '../../../core/online/yt_types.dart' show YtResult;
import '../../../core/artist_key.dart';

/// The library artist that is [name] on YouTube Music: same main artist once
/// case, accents and «feat.» are ignored («PINK FLOYD» = «Pink Floyd»). With
/// several (spelled differently in the tags) the one with most tracks.
ArtistSummary? localArtistFor(String name, List<ArtistSummary> artists) {
  final want = artistKey(name);
  if (want.isEmpty) return null;
  ArtistSummary? best;
  for (final a in artists) {
    final n = a.name;
    if (n == null || artistKey(n) != want) continue;
    if (best == null || a.trackCount > best.trackCount) best = a;
  }
  return best;
}

/// The songs of one artist's library, to tell which online songs are already
/// there even when they came from a file or from another video.
class LibraryOverlap {
  LibraryOverlap(Iterable<Track> artistTracks) {
    for (final t in artistTracks) {
      final title = songKey(t.title, edition: true);
      _titles.add(title);
      final key = keyOfStreamPath(t.path);
      key == null ? _files.add(title) : (_streams[title] ??= []).add(key);
    }
  }

  final _titles = <String>{}, _files = <String>{};
  final _streams = <String, List<String>>{};

  /// Same title (remaster, feat. and edition tags ignored): the artist is
  /// already the same, so the length does not matter (D-389).
  bool owns(YtResult r) => _titles.contains(songKey(r.title, edition: true));

  /// The streams saved for [r] when the song is only saved for streaming: empty with a file of it, or without it.
  List<String> streamKeysOf(YtResult r) {
    final title = songKey(r.title, edition: true);
    return _files.contains(title) ? const [] : _streams[title] ?? const [];
  }
}

/// Whether [r] is one of [artistTracks] (see [LibraryOverlap.owns]).
bool ownedIn(List<Track> artistTracks, YtResult r) =>
    LibraryOverlap(artistTracks).owns(r);
