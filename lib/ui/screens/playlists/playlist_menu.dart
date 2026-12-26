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
import '../../widgets/cc_sheet.dart';
import '../../../providers/smart_playlist_providers.dart' show sessionSeed;
import 'playlist_dialogs.dart' show deletePlaylistWithUndo, renamePlaylistDialog;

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
  tracks: () => ref.read(playlistOpsProvider).smartTracks(p, randomSeed: sessionSeed),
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
