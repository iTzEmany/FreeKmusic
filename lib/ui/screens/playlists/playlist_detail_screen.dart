import 'package:codecore/data/repositories/track_trim.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../core/text_utils.dart';
import '../../../data/db/app_database.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/database_providers.dart';
import '../../../providers/favorite_collections_providers.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../providers/list_shuffle_providers.dart' show PlaylistShuffleKey;
import '../../../providers/playlist_delete_providers.dart';
import '../../../providers/playlist_ops.dart';
import '../../../providers/selection_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../core/share/share_fragment.dart' show SharedKind;
import '../../shell/shell_nav.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/bulk_actions.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/collection_header.dart';
import '../../widgets/confirm.dart';
import '../../widgets/cover_picker_sheet.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/playlist_cover.dart';
import '../../widgets/selection_bar.dart';
import '../../widgets/share_collection.dart';
import '../../widgets/sort_sheet.dart';
import '../../widgets/track_actions.dart';
import '../../widgets/track_row_selection.dart';
import '../../widgets/track_table.dart';
import '../devices/devices_sheet.dart';
import '../import/import_banner.dart';
import '../library/album_detail_screen.dart' show collectionMeta;
import 'add_tracks_screen.dart';
import 'export_dialog.dart';
import 'playlist_dialogs.dart' show deletePlaylistWithUndo, leaveDeletedPlaylist, renamePlaylistDialog;
import 'playlist_detail/playlist_search_header.dart';
import 'playlist_order.dart';
import '../../widgets/action_catalog.dart';

class PlaylistDetailScreen extends ConsumerStatefulWidget {
  const PlaylistDetailScreen({super.key, required this.playlist});

  final Playlist playlist;

  @override
  ConsumerState<PlaylistDetailScreen> createState() =>
      _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends ConsumerState<PlaylistDetailScreen> {
  late String _name = widget.playlist.name;
  bool _editing = false;
  final _search = TextEditingController();
  String _query = '';
  // The sorted list is kept while its inputs are the same, so the search
  // cache (per list instance) survives the keystrokes.
  List<Track> _sorted = const [];
  List<Track>? _from;
  String? _sortRaw;

  Future<void> _onQuery(String v) async {
    // A big list gets its search texts made off the UI thread, like the Library.
    if (v.isNotEmpty && _sorted.length > 2000) {
      try {
        await primeHaystacks(_sorted, trackSearchFields);
      } on Object catch (e, st) {
        AppLog.w('search prime failed', e, st);
      }
      // The field may have changed while the isolate worked.
      if (!mounted || _search.text.trim() != v.trim()) return;
    }
    setState(() {
      _query = v;
      if (v.isNotEmpty) _editing = false; // «Fine modifica» hides while searching
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _onAction(
    _PlaylistAction v,
    int id,
    String key,
    List<Track> tracks,
  ) async {
    final ops = ref.read(playlistOpsProvider);
    switch (v) {
      case _PlaylistAction.sort:
        _pickSort(id);
      case _PlaylistAction.edit:
        // Reordering and picking do not mix.
        ref.read(selectionProvider(key).notifier).clear();
        setState(() => _editing = !_editing);
      case _PlaylistAction.add:
        ShellNav.open<void>(context, AddTracksScreen(playlistId: id));
      case _PlaylistAction.cover:
        await showCoverPicker(
          context,
          save: (ops, bytes, mime) => ops.setPlaylistCover(id, bytes, mime),
          libraryKeys: {for (final t in tracks) ?t.coverKey}.toList(),
        );
      case _PlaylistAction.clearCover:
        await ops.setCover(id, null);
        ref.invalidate(playlistsProvider);
      case _PlaylistAction.sendToDevice:
        DevicesSheet.show(context, trackIds: [for (final t in tracks) t.id], playlistName: _name);
      case _PlaylistAction.export:
        await exportPlaylistFlow(
          context,
          ref,
          playlist: widget.playlist,
          name: _name,
          tracks: tracks,
        );
      case _PlaylistAction.rename:
        final n = await renamePlaylistDialog(context, _name, (n) => ops.rename(id, n));
        if (n != null && mounted) setState(() => _name = n);
      case _PlaylistAction.delete:
        // The page leaves by itself when the playlist becomes pending (see build).
        deletePlaylistWithUndo(context, ref, PlaylistRef(PlaylistKind.normal, id));
    }
  }

  void _saveOrder(int id, PlaylistSort sort, bool ascending) {
    // Reordering only exists in the personal order.
    if (sort != PlaylistSort.personal) _editing = false;
    ref.read(settingsProvider.notifier).update((s) {
      final m = {...s.playlistSorts};
      final key = PlaylistRef(PlaylistKind.normal, id).settingsKey;
      if (sort == PlaylistSort.personal) {
        m.remove(key);
      } else {
        m[key] = PlaylistOrder(sort, ascending).encode();
      }
      return s.copyWith(playlistSorts: m);
    });
  }

  void _pickSort(int id) {
    final l = context.l10n;
    final cur = PlaylistOrder.parse(
      ref.read(settingsProvider).playlistSorts[PlaylistRef(PlaylistKind.normal, id).settingsKey],
    );
    String name(PlaylistSort s) => switch (s) {
      PlaylistSort.personal => l.sortPersonal,
      PlaylistSort.title => l.sortTitle,
      PlaylistSort.artist => l.sortArtist,
      PlaylistSort.album => l.sortAlbum,
      PlaylistSort.year => l.sortYear,
      PlaylistSort.added => l.sortAddedRecently,
      PlaylistSort.recent => l.sortRecent,
      PlaylistSort.plays => l.sortMostPlayed,
      PlaylistSort.duration => l.sortDuration,
    };
    showSortSheet<PlaylistSort>(
      context: context,
      choices: [
        for (final o in PlaylistSort.values)
          SortChoice(
            o,
            name(o),
            hasDirection: o != PlaylistSort.personal,
            ascendingByDefault: o.ascendingByDefault,
          ),
      ],
      selected: cur.sort,
      ascending: cur.ascending,
      onChanged: (v, asc) => _saveOrder(id, v, asc),
    );
  }

  List<List<CcAction<_PlaylistAction>>> _menuGroups(bool hasCustomCover, bool personal, List<Track> tracks) {
    final l = context.l10n;
    return [
      [
        CcAction(
          icon: Icons.sort_rounded,
          label: l.sortBy,
          value: _PlaylistAction.sort,
        ),
        if (personal)
          CcAction(
            icon: Icons.swap_vert_rounded,
            label: _editing ? l.finishEditing : l.editOrder,
            value: _PlaylistAction.edit,
          ),
        CcAction(
          icon: Icons.playlist_add_rounded,
          label: l.addSongs,
          value: _PlaylistAction.add,
        ),
        CcAction(
          icon: Icons.image_outlined,
          label: l.playlistChangeCover,
          value: _PlaylistAction.cover,
        ),
        if (hasCustomCover)
          CcAction(
            icon: Icons.hide_image_outlined,
            label: l.playlistRemoveCover,
            value: _PlaylistAction.clearCover,
          ),
        if (tracks.isNotEmpty)
          CcAction(icon: Icons.devices_rounded, label: l.sendToDeviceMenu, value: _PlaylistAction.sendToDevice),
        CcAction(
          icon: CatalogAction.export.icon,
          label: CatalogAction.export.label(l),
          value: _PlaylistAction.export,
        ),
        CcAction(
          icon: Icons.edit_outlined,
          label: l.rename,
          value: _PlaylistAction.rename,
        ),
      ],
      [
        CcAction(
          icon: Icons.delete_outline_rounded,
          label: l.delete,
          value: _PlaylistAction.delete,
          destructive: true,
        ),
      ],
    ];
  }

  /// The sliver under the search field: empty states, reorder rows or the table.
  Widget _list({
    required List<Track> tracks,
    required List<Track> shown,
    required PlaylistOrder order,
    required RowSelection selection,
    required bool searching,
  }) {
    final l = context.l10n;
    final id = widget.playlist.id;
    final ops = ref.read(playlistOpsProvider);
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final personal = order.sort == PlaylistSort.personal;
    final ctrl = ref.read(playerControllerProvider);
    final playCtx = PlayContext(PlayContextKind.playlist, _name, widget.playlist.uuid);
    final shuffleKey = PlaylistShuffleKey(id);
    // Rows of a search keep the place they have in the whole list.
    int whole(Track t) => tracks.indexWhere((x) => x.id == t.id);

    Future<void> remove(Track t, int i) async {
      final undo = await ops.removeTrack(
        id,
        t.id,
        index: i,
        length: tracks.length,
      );
      if (!mounted) return;
      showUndoSnack(context, l.removedFromPlaylist, undo);
    }

    final Widget list;
    if (tracks.isEmpty) {
      list = SliverToBoxAdapter(
        child: EmptyState(
          icon: CatalogAction.playlist.icon,
          message: l.noTracksInPlaylist,
          actionLabel: l.addSongs,
          onAction: () =>
              ShellNav.open<void>(context, AddTracksScreen(playlistId: id)),
        ),
      );
    } else if (shown.isEmpty) {
      list = SliverToBoxAdapter(
        child: EmptyState(icon: Icons.search_off_rounded, message: l.noResults),
      );
    } else if (_editing && personal && !searching) {
      list = SliverReorderableList(
        proxyDecorator: (child, _, anim) => ccDragProxy(context, child, anim),
        itemCount: tracks.length,
        onReorderItem: (from, to) => ops.reorder(id, from, to),
        itemBuilder: (_, i) {
          final t = tracks[i];
          return _EditRow(
            key: ValueKey('pl-edit-${t.id}'),
            track: t,
            index: i,
            onRemove: () => remove(t, i),
          );
        },
      );
    } else {
      final listSort = switch (order.sort) {
        PlaylistSort.title => TableColumn.title,
        PlaylistSort.artist => TableColumn.artist,
        PlaylistSort.album => TableColumn.album,
        PlaylistSort.duration => TableColumn.duration,
        _ => null,
      };
      final current = listSort == null
          ? null
          : TableSort(listSort, ascending: order.ascending);
      list = TrackTable(
        tracks: shown,
        compact: compact,
        selection: selection,
        sort: current,
        onSort: (c) {
          final next = current?.clicked(c) ?? TableSort(c);
          final sort = switch (c) {
            TableColumn.title => PlaylistSort.title,
            TableColumn.artist => PlaylistSort.artist,
            TableColumn.album => PlaylistSort.album,
            TableColumn.duration => PlaylistSort.duration,
            TableColumn.number => PlaylistSort.personal,
          };
          // Another column starts as its criterion does (duration: longest first), the same one flips.
          _saveOrder(id, sort, c == current?.column ? next.ascending : sort.ascendingByDefault);
        },
        lead: (t) => TrackAction(
          Icons.playlist_remove_rounded,
          l.removeFromPlaylistAction,
          () => remove(t, whole(t)),
        ),
        // The queue is the whole playlist in the order shown, not just a search.
        onPlay: (t, _) => ctrl.playFromList(tracks, whole(t), context: playCtx, listKey: shuffleKey),
      );
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final id = widget.playlist.id;
    ref.listen(pendingPlaylistDeletesProvider, (_, now) {
      if (now.contains(PlaylistRef(PlaylistKind.normal, id))) leaveDeletedPlaylist(context);
    });
    final stored =
        ref.watch(playlistTracksProvider(id)).value ?? const <Track>[];
    final sortRaw = ref.watch(
      settingsProvider.select((s) => s.playlistSorts),
    )[PlaylistRef(PlaylistKind.normal, id).settingsKey];
    final order = PlaylistOrder.parse(sortRaw);
    final personal = order.sort == PlaylistSort.personal;
    if (!identical(stored, _from) || sortRaw != _sortRaw) {
      _from = stored;
      _sortRaw = sortRaw;
      _sorted = order.apply(stored);
    }
    final tracks = _sorted;
    final searching = _query.isNotEmpty;
    final shown = filterByText(
      tracks,
      _query,
      trackSearchFields,
    );
    final summary = ref
        .watch(playlistsProvider)
        .value
        ?.where((p) => p.playlist.id == id)
        .firstOrNull;
    final custom = summary?.playlist.coverKey;
    final fav = widget.playlist.uuid != null &&
        (ref.watch(isFavoriteCollectionProvider((kind: favoritePlaylistKind, key: widget.playlist.uuid!))).value ?? false);
    final ctrl = ref.read(playerControllerProvider);
    final playCtx = PlayContext(PlayContextKind.playlist, _name, widget.playlist.uuid);
    // One key for the pill, Play and a row tap: they must be the same list (D-534).
    final shuffleKey = PlaylistShuffleKey(id);
    // The mosaic follows the personal order, never the view order (D-424).
    final coverKeys = playlistCoverKeys(custom, stored.map((t) => t.coverKey));
    final durationMs = tracks.fold<int>(0, (a, t) => a + playedDurationMs(t));
    final key = SelectionKey.playlistOf(id);
    final selection = RowSelection(
      listKey: key,
      visibleIds: [for (final t in shown) t.id],
    );

    final list = _list(
      tracks: tracks,
      shown: shown,
      order: order,
      selection: selection,
      searching: searching,
    );

    return SelectionScope(
      listKey: key,
      visibleIds: selection.visibleIds,
      child: CollectionScaffold(
        selectionBar: SelectionBarSlot(
          listKey: key,
          tracks: shown, // «select all» takes what the search shows
          bulk: BulkContext(playlistId: id),
        ),
        title: l.playlistLabel(_name),
        name: l.playlistLabel(_name),
        coverKey: coverKeys.firstOrNull,
        cover: (s) =>
            PlaylistCover(size: s, coverKeys: coverKeys, radius: CcDims.rGrid),
        meta: collectionMeta(l, tracks: tracks.length, durationMs: durationMs),
        onPlay: tracks.isEmpty
            ? null
            : () => ctrl.playAll(
                tracks,
                context: playCtx,
                listKey: shuffleKey,
              ),
        downloadTracks: tracks, offlineMark: PlaylistRef(PlaylistKind.normal, widget.playlist.id).offlineMark(widget.playlist.uuid),
        onShare: tracks.isEmpty
            ? null
            : (r) => shareTracks(context, ref, SharedKind.playlist, _name, tracks, origin: r),
        favorite: fav,
        onFavorite: widget.playlist.uuid == null
            ? null
            : () async {
                await ref.read(toggleFavoriteCollectionProvider)(favoritePlaylistKind, widget.playlist.uuid!);
                return true;
              },
        scrollerCount: tracks.length,
        shuffleIds: tracks.isEmpty ? null : [for (final t in tracks) t.id],
        shuffleKey: shuffleKey,
        menu: IconButton(
          tooltip: l.moreActions,
          icon: Icon(CatalogAction.more.icon),
          onPressed: () async {
            final v = await showCcActionSheet<_PlaylistAction>(
              context: context,
              groups: _menuGroups(custom != null, personal && !searching, tracks),
            );
            if (v != null) _onAction(v, id, key, tracks);
          },
        ),
        slivers: [
          SliverToBoxAdapter(child: ImportBanner(playlistId: id)),
          if (widget.playlist.uuid != null &&
              widget.playlist.uuid == ref.watch(settingsStoreProvider).readShazamPlaylistUuid())
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, CcDims.gap8),
                child: Text(l.shazamNote,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.cc.textMuted)),
              ),
            ),
          if (tracks.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  CcDims.margin,
                  CcDims.gap4,
                  CcDims.margin,
                  CcDims.gap8,
                ),
                child: PlaylistSearchHeader(
                  controller: _search,
                  onQuery: _onQuery,
                  resultsCount: searching ? shown.length : null,
                ),
              ),
            ),
          list,
        ],
      ),
    );
  }
}

enum _PlaylistAction { sort, edit, add, cover, clearCover, sendToDevice, export, rename, delete }

class _EditRow extends StatelessWidget {
  const _EditRow({
    super.key,
    required this.track,
    required this.index,
    required this.onRemove,
  });

  final Track track;
  final int index;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Material(
      color: Colors.transparent,
      child: SizedBox(
        height: 64,
        child: Row(
          children: [
            ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: CcDims.margin),
                child: Icon(Icons.drag_handle_rounded),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  Text(
                    track.artist ?? l.unknownArtist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: l.removeFromPlaylistAction,
              icon: const Icon(Icons.close_rounded),
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}
