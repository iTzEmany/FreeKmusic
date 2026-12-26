import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/library_entries.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';

enum FakeKind { playlist, album, artist }

/// A Library entry of [kind] with just the fields the Home tests read.
LibraryEntry fakeEntry(
  FakeKind kind,
  String id,
  String? title, {
  int count = 1,
  int? played,
}) => switch (kind) {
  FakeKind.album => AlbumEntry(
    AlbumSummary(
      albumKey: id,
      title: title,
      artist: null,
      variousArtists: false,
      trackCount: count,
      durationMs: 0,
      year: null,
      coverKey: null,
      lastPlayedAt: played,
    ),
  ),
  FakeKind.artist => ArtistEntry(
    ArtistSummary(
      key: id,
      name: title,
      trackCount: count,
      albumCount: 1,
      lastPlayedAt: played,
    ),
  ),
  FakeKind.playlist => PlaylistEntry(
    PlaylistSummary(
      Playlist(
        id: id.hashCode & 0xffff,
        name: title ?? '',
        createdAt: 1,
        updatedAt: 1,
        uuid: id,
      ),
      count,
      null,
      played,
    ),
  ),
};
