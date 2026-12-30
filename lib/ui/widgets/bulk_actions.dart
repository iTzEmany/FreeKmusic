import 'track_kind.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_log.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart' show kEpisodeKind, kMusicKind, kStreamKind, TrackQueueId;
import '../../l10n/l10n_ext.dart';
import '../../providers/jam_providers.dart';
import '../../providers/player_providers.dart';
import '../../providers/playlist_ops.dart';
import '../../providers/track_ops.dart';
import '../../core/share/share_fragment.dart' show SharedKind;
import '../screens/cleanup/move_to_album_dialog.dart';
import '../screens/playlists/playlist_dialogs.dart';
import 'bulk_trim_dialog.dart';
import 'confirm.dart';
import 'delete_tracks.dart';
import 'genre_edit_sheet.dart';
import 'share_collection.dart';
import '../screens/playlists/playlist_picker.dart';
import 'keep_offline_action.dart';
import 'track_actions.dart';
import 'track_actions/traits_sheet.dart';
import 'show_msg.dart';
import 'action_catalog.dart';

/// Where a selection lives: decides which actions make sense.
class BulkContext {
  const BulkContext({this.playlistId});

  /// Inside a playlist: «Rimuovi dalla playlist» is offered.
  final int? playlistId;
}

/// The actions for many tracks at once, in the same model as the single-track
/// menu. [tracks] must be in the order of the picks (not of the list); [done]
/// leaves the selection after an action that went through.
///
/// Only «Elimina dal dispositivo» touches a file (after a confirmation);
/// «remove» otherwise means rows of the library or of a playlist.
List<TrackActionGroup> bulkActions(
  BuildContext outer,
  WidgetRef ref,
  List<Track> picked,
  BulkContext ctx, {
  required VoidCallback done,
}) {
  // Streamed entries are not library rows: the library actions skip them. Shadow rows (kind 2)
  // of a playlist can still be played, queued and taken out of the playlist.
  final playable = [
    for (final t in picked)
      if (!t.queueId.isOnline) t,
  ];
  final tracks = [
    for (final t in picked)
      if (t.trackKind != TrackKind.online) t,
  ];
  if (playable.isEmpty) return const [];
  final l = outer.l10n;
  final ctrl = ref.read(playerControllerProvider);
  final n = playable.length;

  void snack(String text) => showMsg(outer, text);

  // Favourites, playlist, share and queue take streamed rows too (D-782); the rest only `tracks`.
  final allFavorite = playable.every((t) => t.isFavorite);
  final allExcluded = tracks.isNotEmpty && tracks.every((t) => t.excludeFromStats);
  final allMissing = tracks.isNotEmpty && tracks.every((t) => t.missing);

  Future<void> favorites() async {
    final r = await ref.read(trackOpsProvider).toggleFavorites(playable);
    if (!outer.mounted) return;
    showUndoSnack(
      outer,
      r.added ? l.favoritesAdded(r.count) : l.favoritesRemoved(r.count),
      r.undo,
    );
    done();
  }

  Future<void> addToPlaylist() async {
    // Nothing streamed: the sheet of today, untouched.
    if (tracks.length == playable.length) {
      if (await showAddToPlaylistSheet(outer, ref, tracks)) done();
      return;
    }
    final chosen = await pickPlaylist(outer, ref);
    if (chosen.isEmpty) return;
    try {
      final added = await ref.read(trackOpsProvider).addToPlaylists(
        [for (final p in chosen) p.id],
        [for (final t in playable) t.id],
      );
      if (!outer.mounted) return;
      snack(
        chosen.length == 1
            ? addedToPlaylistText(l, total: n, added: added.first, name: chosen.first.name)
            : l.addedToNPlaylists(chosen.length),
      );
    } on Object catch (e, st) {
      AppLog.w('bulk add streamed rows to playlist failed', e, st);
      if (outer.mounted) snack(l.playlistAddFailed);
      return;
    }
    done();
  }

  Future<void> removeFromPlaylist(int playlistId) async {
    final ok = await showConfirm(
      outer,
      title: l.removeManyFromPlaylistTitle(n),
      body: l.removeManyFromPlaylistBody,
      confirmLabel: l.removeFromList,
    );
    if (!ok) return;
    final undo = await ref.read(playlistOpsProvider).removeTracks(playlistId, [for (final t in playable) t.id]);
    if (!outer.mounted) return;
    showUndoSnack(outer, l.removedManyFromPlaylist(n), undo);
    done();
  }

  Future<void> removeFromLibrary() async {
    final ok = await showConfirm(
      outer,
      title: l.removeManyFromLibraryTitle(tracks.length),
      body: l.removeManyFromLibraryBody,
      confirmLabel: l.removeFromList,
      destructive: true,
    );
    if (!ok) return;
    final removed = await ref.read(trackOpsProvider).deleteMissing(
      [for (final t in tracks) t.id],
    );
    snack(l.removedManyFromLibrary(removed));
    done();
  }

  final music = [
    for (final t in tracks)
      if (t.kind == kMusicKind) t,
  ];

  Future<void> trimMany() async {
    final r = await showBulkTrimDialog(outer);
    if (r == null || !outer.mounted) return;
    final res = await ref.read(trackOpsProvider).trimMany([for (final t in tracks) t.id], r.start * 1000, r.end * 1000);
    if (!outer.mounted) return;
    snack(l.bulkTrimResult(res.trimmed, res.skipped));
    done();
  }

  Future<void> clearTrim() async {
    await ref.read(trackOpsProvider).clearTrim([for (final t in tracks) t.id]);
    if (!outer.mounted) return;
    snack(l.bulkTrimCleared);
    done();
  }

  final savedStreams = [
    for (final t in playable)
      if (t.kind == kStreamKind && t.saved) t,
  ];

  // Library songs and saved streamed ones, never episodes (R-435).
  final correctable = [
    for (final t in playable)
      if (t.kind == kMusicKind || (t.kind == kStreamKind && t.saved)) t,
  ];

  Future<void> removeSavedStreams() async {
    final n = await ref.read(trackOpsProvider).removeSavedStreams(savedStreams);
    if (outer.mounted) snack(l.removedManyFromLibrary(n));
    done();
  }

  Future<void> download() async {
    await keepOfflineFlow(outer, ref, savedStreams);
    done();
  }

  Future<void> deleteFromDevice() async {
    if (await confirmAndDeleteTracks(outer, ref, music)) done();
  }

  return [
    TrackActionGroup(l.groupQueue, [
      TrackAction(Icons.play_arrow_rounded, l.play, () async {
        await ctrl.playFromList(playable, 0);
        done();
      }),
      TrackAction(CatalogAction.queue.icon, CatalogAction.queue.label(l), () async {
        var added = 0, full = false;
        for (final t in playable) {
          final r = await ctrl.addToQueue(t.id);
          added += r?.added ?? 1;
          if (r != null && r.full) {
            full = true;
            break;
          }
        }
        if (outer.mounted) showQueued(outer, (added: added, full: full), wanted: n, ok: l.addedToQueueMany(n));
        done();
      }),
      if (ref.read(jamProvider).active)
        TrackAction(Icons.group_outlined, l.jamAddToJam, () async {
          final remote = ref.read(jamProvider).remote;
          final r = await ref.read(jamProvider.notifier).addTracks(playable);
          if (outer.mounted) {
            if (remote && r.added == 0 && !r.full && ref.read(jamProvider.notifier).lastNotFound > 0) {
              showMsg(outer, l.jamNotFoundOnline);
            } else {
              showQueued(outer, r, wanted: n, ok: l.jamAdded(r.added));
            }
          }
          done();
        }),
    ]),
    TrackActionGroup(l.groupCollection, [
      TrackAction(
        allFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        allFavorite ? l.bulkRemoveFromFavorites : l.bulkAddToFavorites,
        favorites,
      ),
      TrackAction(CatalogAction.playlist.icon, CatalogAction.playlist.label(l), addToPlaylist),
      if (correctable.isNotEmpty)
        TrackAction(Icons.speed_rounded, l.traitsEditTitle, () async {
          if (await showTraitsSheet(outer, correctable)) done();
        }),
      if (tracks.isNotEmpty)
        TrackAction(
          Icons.visibility_off_outlined,
          allExcluded ? l.includeInStats : l.excludeFromStats,
          () async {
            final r = await ref.read(trackOpsProvider).setExcludeFromStats([for (final t in tracks) t.id], !allExcluded);
            if (!outer.mounted) return;
            showUndoSnack(outer, allExcluded ? l.statsIncludedDone(r.count) : l.statsExcludedDone(r.count), r.undo);
            done();
          },
        ),
      // New for streamed rows only: a local-only selection keeps its menu (R100, D-782).
      if (playable.length != tracks.length) TrackAction(
        CatalogAction.share.icon,
        CatalogAction.share.label(l),
        () async {
          await shareTracks(outer, ref, SharedKind.playlist, l.selectedCount(n), playable);
          done();
        },
      ),
      if (tracks.isNotEmpty) ...[
      if (tracks.any((t) => t.kind != kEpisodeKind))
        TrackAction(Icons.sell_outlined, l.fieldGenre, () async {
          if (await showGenreSheet(outer, [for (final t in tracks) if (t.kind != kEpisodeKind) t])) done();
        }),
      TrackAction(Icons.album_outlined, l.moveToAlbum, () async {
        if (await showMoveToAlbumDialog(outer, ref, tracks)) done();
      }),
      if (music.isNotEmpty) TrackAction(Icons.content_cut_rounded, l.bulkTrimEntry, trimMany),
      if (tracks.any((t) => t.trimStartMs != null || t.trimEndMs != null))
        TrackAction(Icons.content_cut_rounded, l.bulkTrimClear, clearTrim),
      ],
      if (ctx.playlistId != null)
        TrackAction(
          Icons.playlist_remove_rounded,
          l.removeFromPlaylistAction,
          () => removeFromPlaylist(ctx.playlistId!),
        ),
    ]),
    if (allMissing || music.isNotEmpty || savedStreams.isNotEmpty)
      TrackActionGroup(l.groupOther, [
        if (savedStreams.isNotEmpty) ...[
          TrackAction(CatalogAction.download.icon, l.ytDownload, download),
          TrackAction(Icons.delete_outline_rounded, l.removeFromLibrary, removeSavedStreams),
        ],
        // Only for tracks whose file is gone: the library row has nothing left
        // to point to. Music that still exists is never removable from here.
        if (allMissing)
          TrackAction(
            Icons.delete_outline_rounded,
            l.removeFromLibrary,
            removeFromLibrary,
          ),
        if (music.isNotEmpty)
          TrackAction(
            Icons.delete_forever_rounded,
            l.deleteFromDevice,
            deleteFromDevice,
            destructive: true,
          ),
      ]),
  ];
}
