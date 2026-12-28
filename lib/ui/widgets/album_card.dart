import 'package:material_ui/material_ui.dart';
import '../theme/tokens.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/library_queries.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/library_providers.dart';
import '../../providers/preview_providers.dart';
import '../../providers/player_providers.dart';
import '../../core/platform.dart' show isDesktop;
import '../../data/db/app_database.dart' show Track;
import '../screens/playlists/playlist_dialogs.dart' show showAddToPlaylistSheet;
import 'action_catalog.dart';
import 'context_menu.dart';
import 'show_msg.dart';
import 'cover_image.dart';
import 'focus_ring_button.dart';
import 'motion.dart';

/// Hold a cover: 20 s of the album's first track.
Future<void> _previewAlbum(WidgetRef ref, String albumKey) async {
  final tracks = await ref.read(albumTracksOnceProvider)(albumKey);
  if (tracks.isNotEmpty) {
    await ref.read(previewProvider.notifier).start(tracks.first);
  }
}

/// «Aggiungi alla coda» for several songs (as the ⋮ of an album page does).
Future<void> queueTracks(BuildContext context, WidgetRef ref, List<Track> tracks) async {
  final ctrl = ref.read(playerControllerProvider);
  var added = 0, full = false;
  for (final t in tracks) {
    final r = await ctrl.addToQueue(t.id);
    added += r?.added ?? 1;
    if (r != null && r.full) {
      full = true;
      break;
    }
  }
  if (context.mounted) showQueued(context, (added: added, full: full), wanted: tracks.length);
}

/// Right click on an album (desktop): queue and playlist, as in the ⋮ of its page.
void showAlbumMenu(BuildContext context, WidgetRef ref, AlbumSummary album, Offset at) {
  if (!isDesktop) return;
  final l = context.l10n;
  Future<List<Track>> tracks() => ref.read(albumTracksOnceProvider)(album.albumKey);
  showContextMenu(context, at, [
    [
      MenuAction(CatalogAction.queue.icon, l.addToQueue, () async {
        final list = await tracks();
        if (context.mounted) await queueTracks(context, ref, list);
      }),
      MenuAction(CatalogAction.playlist.icon, l.addToPlaylist, () async {
        final list = await tracks();
        if (context.mounted) await showAddToPlaylistSheet(context, ref, list);
      }),
    ],
  ]);
}

/// The shape of every record in a grid, local and online: square cover, title and a line under it.
class CoverCard extends StatelessWidget {
  const CoverCard({super.key, required this.cover, required this.title, required this.subtitle, required this.onTap, this.onSecondaryTapDown});

  /// Builds the cover at the given size.
  final Widget Function(double size) cover;
  final String title, subtitle;
  final VoidCallback onTap;
  final GestureTapDownCallback? onSecondaryTapDown;

  @override
  Widget build(BuildContext context) => PressScale(
    child: FocusRing(
      radius: BorderRadius.circular(CcDims.rGrid),
      child: InkWell(
        onTap: onTap,
        onSecondaryTapDown: onSecondaryTapDown,
        borderRadius: BorderRadius.circular(CcDims.rGrid),
        child: Padding(
          padding: const EdgeInsets.all(CcDims.gap6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: LayoutBuilder(builder: (context, c) => cover(c.biggest.shortestSide))),
              const SizedBox(height: CcDims.gap6),
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    ),
  );
}

class AlbumCard extends ConsumerWidget {
  const AlbumCard({super.key, required this.album, required this.onTap, this.subtitle});

  final AlbumSummary album;
  final VoidCallback onTap;

  /// In place of the artist (on the artist's own page).
  final String? subtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void preview() => _previewAlbum(ref, album.albumKey);
    return CoverCard(
      title: album.title ?? context.l10n.unknownAlbum,
      subtitle: subtitle ?? (album.variousArtists ? context.l10n.variousArtists : (album.artist ?? context.l10n.unknownArtist)),
      onTap: onTap,
      onSecondaryTapDown: (d) => showAlbumMenu(context, ref, album, d.globalPosition),
      cover: (size) => Semantics(
        customSemanticsActions: {CustomSemanticsAction(label: context.l10n.previewTrack): preview},
        child: GestureDetector(
          // Hold the cover: 20 s of the album's first track.
          onLongPressStart: (_) => preview(),
          onLongPressEnd: (_) => ref.read(previewProvider.notifier).stop(),
          onLongPressCancel: ref.read(previewProvider.notifier).stop,
          child: CoverImage(coverKey: album.coverKey, size: size, radius: 8),
        ),
      ),
    );
  }
}
