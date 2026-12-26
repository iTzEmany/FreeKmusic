import '../../../providers/player_streams.dart' show currentTrackProvider;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/repositories/library_entries.dart';
import '../../../l10n/l10n_ext.dart';
import '../../theme/tokens.dart';
import '../../widgets/artist_avatar.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/playlist_cover.dart';
import '../../widgets/progress_frame.dart';
import '../../widgets/smart_cover.dart';

String libraryEntrySubtitle(BuildContext context, LibraryEntry e) {
  final l = context.l10n;
  return switch (e) {
    SmartEntry() => l.smartPlaylistLabel,
    PlaylistEntry() => l.playlistCountLabel(e.count),
    // Only the Albums page shows these: the type would be noise there.
    AlbumEntry(:final variousArtists, :final artist, :final year) => [
      variousArtists ? l.variousArtists : (artist ?? l.unknownArtist),
      if (year != null && year > 0) '$year',
    ].join(', '),
    ArtistEntry(:final artist) => '${l.tracksCount(e.count)}, ${l.albumsCount(artist.albumCount)}',
  };
}

String libraryEntryTitle(BuildContext context, LibraryEntry e) => switch (e) {
  PlaylistEntry() || SmartEntry() => context.l10n.playlistLabel(e.title ?? ''),
  ArtistEntry() => e.title ?? context.l10n.unknownArtist,
  AlbumEntry() => e.title ?? context.l10n.unknownAlbum,
};

Widget libraryEntryCover(LibraryEntry e, double size) => switch (e) {
  SmartEntry() => SmartCover(size: size),
  ArtistEntry() => ArtistAvatar(
    name: e.title,
    size: size,
    coverKey: e.coverKey,
    artistKey: e.id,
  ),
  PlaylistEntry() => PlaylistCover(
    size: size,
    coverKeys: playlistCoverKeys(null, [e.coverKey]),
  ),
  AlbumEntry() => CoverImage(
    coverKey: e.coverKey,
    size: size,
    radius: CcDims.rList,
  ),
};

/// Row cover; the playing album gets the progress frame (playlists have no
/// cheap «is playing» signal, so they don't).
class LibraryEntryCover extends ConsumerWidget {
  const LibraryEntryCover(this.e, {super.key});

  final LibraryEntry e;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current =
        e is AlbumEntry &&
        ref.watch(
          currentTrackProvider.select((t) => t.value?.albumKey == e.id),
        );
    if (!current) return libraryEntryCover(e, 48);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        libraryEntryCover(e, 48),
        const Positioned(
          left: -4,
          top: -4,
          right: -4,
          bottom: -4,
          child: LiveProgressFrame(),
        ),
      ],
    );
  }
}
