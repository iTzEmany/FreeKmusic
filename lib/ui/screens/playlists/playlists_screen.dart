import 'package:material_ui/material_ui.dart';

import '../../../core/platform.dart' show isDesktop;
import '../../../data/db/app_database.dart' show Playlist, SmartPlaylist, Track;
import '../../../core/share/share_fragment.dart' show SharedKind;
import '../../widgets/action_catalog.dart';
import '../../widgets/album_card.dart' show queueTracks;
import '../../widgets/context_menu.dart';
import '../../widgets/share_collection.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/playlist_delete_providers.dart';
import '../../../providers/playlist_ops.dart';
import '../../../providers/database_providers.dart' show smartPlaylistRepositoryProvider;
import '../../../providers/smart_playlist_providers.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/smart_cover.dart';
import '../smart/smart_playlist_screen.dart';
import 'playlist_dialogs.dart' show deletePlaylistWithUndo, renamePlaylistDialog;
import '../../widgets/alpha_scroller.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/cover_image.dart';
import 'playlist_detail_screen.dart';
import '../../widgets/async_body.dart';
import '../../theme/tokens.dart';

/// Menu of a playlist row: right click on desktop (pointer menu), long press and ⋮ on a phone (sheet).
/// Queue, share, rename and a red delete that waits 10 s for «Annulla» (D-783, D-784).
void showPlaylistMenu(BuildContext context, WidgetRef ref, Playlist playlist, Offset at) => _openMenu(
  context,
  ref,
  at,
  name: playlist.name,
  tracks: () => ref.read(playlistOpsProvider).tracksOf(playlist.id),
  rename: (n) => ref.read(playlistOpsProvider).rename(playlist.id, n),
  target: PlaylistRef(PlaylistKind.normal, playlist.id),
);

/// Same menu for a smart playlist.
void showSmartPlaylistMenu(BuildContext context, WidgetRef ref, SmartPlaylist p, Offset at) => _openMenu(
  context,
  ref,
  at,
  name: p.name,
  // Not smartTracksProvider: with its page closed nobody listens, and its future never completes.
  tracks: () => ref.read(smartPlaylistRepositoryProvider).watchTracks(p, randomSeed: sessionSeed).first,
  rename: (n) => ref.read(playlistOpsProvider).renameSmart(p.id, n),
  target: PlaylistRef(PlaylistKind.smart, p.id),
);

void _openMenu(
  BuildContext context,
  WidgetRef ref,
  Offset at, {
  required String name,
  required Future<List<Track>> Function() tracks,
  required Future<void> Function(String) rename,
  required PlaylistRef target,
}) {
  final l = context.l10n;
  Future<void> queue() async {
    final list = await tracks();
    if (context.mounted) await queueTracks(context, ref, list);
  }

  Future<void> share() async {
    final list = await tracks();
    if (!context.mounted) return;
    await shareTracks(context, ref, SharedKind.playlist, name, list);
  }

  Future<void> doRename() => renamePlaylistDialog(context, name, rename);
  void delete() => deletePlaylistWithUndo(context, ref, target);
  if (isDesktop) {
    showContextMenu(context, at, [
      [
        MenuAction(CatalogAction.queue.icon, CatalogAction.queue.label(l), queue),
        MenuAction(CatalogAction.share.icon, CatalogAction.share.label(l), share),
      ],
      [MenuAction(Icons.edit_outlined, l.rename, doRename)],
      [MenuAction(Icons.delete_outline_rounded, l.delete, delete, destructive: true)],
    ]);
    return;
  }
  showCcActionSheet<void>(
    context: context,
    title: l.playlistLabel(name),
    groups: [
      [
        CcAction(icon: CatalogAction.queue.icon, label: CatalogAction.queue.label(l), onTap: queue),
        CcAction(icon: CatalogAction.share.icon, label: CatalogAction.share.label(l), onTap: share),
        CcAction(icon: Icons.edit_outlined, label: l.rename, onTap: doRename),
        CcAction(icon: Icons.delete_outline_rounded, label: l.delete, onTap: delete, destructive: true),
      ],
    ],
  );
}

class PlaylistsScreen extends ConsumerWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lists = ref.watch(playlistsProvider);
    final smart = ref.watch(smartPlaylistsProvider).value ?? const <SmartPlaylist>[];
    Widget row(
      Widget cover,
      String title,
      String subtitle,
      Widget page,
      void Function(Offset) menu,
    ) => GestureDetector(
      onSecondaryTapDown: (d) => menu(d.globalPosition),
      onLongPressStart: (d) => menu(d.globalPosition),
      child: ListTile(
        leading: cover,
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(subtitle),
        trailing: isDesktop
            ? null
            : IconButton(
                tooltip: l.moreActions,
                icon: Icon(CatalogAction.more.icon),
                onPressed: () => menu(Offset.zero),
              ),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)),
      ),
    );
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AsyncBody(
        value: lists,
        onRetry: () => ref.invalidate(playlistsProvider),
        data: (items) {
          final count = items.length + smart.length;
          return count == 0
              ? EmptyState(icon: Icons.queue_music, message: l.noPlaylists)
              : PositionScroller(
                  itemCount: count,
                  builder: (controller) => ListView.builder(
                    controller: controller,
                    padding: EdgeInsets.zero.withDock(context),
                    itemExtent: 64,
                    itemCount: count,
                    itemBuilder: (_, i) {
                      if (i >= items.length) {
                        final p = smart[i - items.length];
                        return row(
                          const SmartCover(size: 48),
                          l.playlistLabel(p.name),
                          l.smartPlaylistLabel,
                          SmartPlaylistScreen(id: p.id),
                          (at) => showSmartPlaylistMenu(context, ref, p, at),
                        );
                      }
                      final p = items[i];
                      return row(
                        CoverImage(coverKey: p.coverKey, size: 48),
                        l.playlistLabel(p.playlist.name),
                        l.playlistCountLabel(p.trackCount),
                        PlaylistDetailScreen(playlist: p.playlist),
                        (at) => showPlaylistMenu(context, ref, p.playlist, at),
                      );
                    },
                  ),
                );
        },
      ),
    );
  }
}
