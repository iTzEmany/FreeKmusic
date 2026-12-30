import 'package:codecore/data/repositories/track_trim.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/platform.dart' show isDesktop;
import '../../widgets/context_menu.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../data/repositories/library_queries.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/selection_providers.dart';
import '../../../services/online/enrich/credit_roles.dart';
import '../../../providers/credits_providers.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../providers/list_shuffle_providers.dart' show listKeyOf;
import '../../../providers/settings_providers.dart';
import '../../../core/constants.dart';
import '../../shell/shell_nav.dart';
import '../../theme/app_theme.dart';
import '../../../providers/cover_ops.dart';
import '../../widgets/album_grid.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/cover_picker_sheet.dart';
import '../../widgets/artist_avatar.dart';
import '../../widgets/collection_header.dart';
import '../../widgets/collection_meta.dart';
import '../../widgets/error_state.dart';
import '../../widgets/section_header.dart';
import '../../widgets/selection_bar.dart';
import '../../widgets/track_row.dart';
import '../../widgets/track_table.dart';
import '../../theme/tokens.dart';
import '../../widgets/track_row_selection.dart';
import '../online/artist_picker_sheet.dart';
import '../releases/follow_button.dart';
import '../../widgets/dislike_sheet.dart' show BlockedArtistMark, isArtistBlocked;
import '../../../data/sort_spec.dart';
import '../../../providers/list_sort_providers.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/sort_bar.dart';
import '../playlists/playlist_order.dart';
import 'album_detail_screen.dart';
import '../../widgets/action_catalog.dart';
import '../../../data/repositories/track_kinds.dart' show kStreamKind;
import '../../widgets/keep_offline_action.dart';

/// An artist: Play / Shuffle over all their tracks, the five most played (else the first five) and
/// a grid of their albums.
class ArtistDetailScreen extends ConsumerWidget {
  const ArtistDetailScreen({super.key, required this.artist});

  final ArtistSummary artist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final albums = ref.watch(artistAlbumsProvider(artist.key));
    final tracks = ref.watch(artistTracksProvider(artist.key));
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final ctrl = ref.read(playerControllerProvider);
    final name = artist.name ?? l.unknownArtist;
    final playCtx = PlayContext(PlayContextKind.artist, name);
    final list = tracks.value ?? const <Track>[];
    final albumList = albums.value ?? const <AlbumSummary>[];
    // Most present cover among the albums, for the avatar and the backdrop.
    final picked = ref.watch(artistImagesProvider.select((m) => m.value?[artist.key]));
    final coverKey =
        picked ??
        artist.coverKey ??
        albumList.map((a) => a.coverKey).whereType<String>().firstOrNull;
    final played = [...list.where((t) => t.playCount > 0)]..sort((a, b) => b.playCount.compareTo(a.playCount));
    // Nothing played yet: the first songs, so «Tutti i brani» stays reachable (F-1900).
    final top = (played.isEmpty ? list : played).take(5).toList();
    final extent = trackRowExtentOf(context, compact);
    // «Tutti i brani» shows five but plays them all ([top] is its start).
    final queue = played.isEmpty ? list : top;
    final meta = collectionMeta(
      l,
      albums: albumList.length,
      tracks: list.length,
      durationMs: list.fold<int>(0, (sum, t) => sum + playedDurationMs(t)),
    );
    // The rows shown here are the ones in [top].
    final key = SelectionKey.artistOf(artist.key);
    final selection = RowSelection(
      listKey: key,
      visibleIds: [for (final t in top) t.id],
    );
    // One key for the pill and Play: they must be the same list (D-534).
    final shuffleKey = listKeyOf([for (final t in list) t.id]);
    return SelectionScope(
      listKey: key,
      visibleIds: selection.visibleIds,
      child: CollectionScaffold(
        selectionBar: SelectionBarSlot(listKey: key, tracks: top),
        title: name,
        name: name,
        coverKey: coverKey,
        cover: (s) => ArtistAvatar(
          name: artist.name,
          size: s,
          coverKey: coverKey,
        ),
        meta: meta,
        // One Wrap in the menu slot: «Segui» and ⋮ after Play and Shuffle.
        menu: Wrap(
          spacing: CcDims.gap4,
          // Desktop buttons are shorter than the 48 dp slot of the menu: keep them centred on Play.
          runAlignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (artist.name != null) ...[
              if (isArtistBlocked(ref, artist.name!)) BlockedArtistMark(artist.name!, label: true),
              if (kEnableYoutube) LibraryFollowButton(name: artist.name!),
            ],
            _ArtistMenu(artist: artist, picked: picked != null, tracks: list),
          ],
        ),
        downloadTracks: list,
        scrollerCount: top.length + list.length,
        onPlay: list.isEmpty
            ? null
            : () => ctrl.playAll(
                list,
                context: playCtx,
                listKey: shuffleKey,
              ),
        shuffleIds: list.isEmpty ? null : [for (final t in list) t.id],
        shuffleKey: shuffleKey,
        slivers: [
          if (tracks.hasError || albums.hasError)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 240,
                child: LoadError(
                  tracks.error ?? albums.error!,
                  tracks.stackTrace ?? albums.stackTrace ?? StackTrace.current,
                  onRetry: () {
                    ref.invalidate(artistTracksProvider(artist.key));
                    ref.invalidate(artistAlbumsProvider(artist.key));
                  },
                ),
              ),
            ),
          if (top.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: SectionHeader(
                played.isEmpty ? l.allTracks : l.mostPlayed,
                actionLabel: list.length > top.length ? l.showAll : null,
                actionSemantics: l.allTracks,
                onAction: list.length > top.length
                    ? () => ShellNav.open<void>(context, ArtistTracksScreen(artist: artist))
                    : null,
              ),
            ),
            if (MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint)
              TrackTable(
                tracks: top,
                compact: compact,
                selection: selection,
                onPlay: (_, i) => ctrl.playFromList(queue, i, context: playCtx),
              )
            else
              SliverList.builder(
                itemCount: top.length,
                itemBuilder: (_, i) => SizedBox(
                  height: extent,
                  child: LiveTrackRow(
                    track: top[i],
                    compact: compact,
                    selection: selection,
                    albumAsSubtitle: true,
                    onTap: () => ctrl.playFromList(queue, i, context: playCtx),
                  ),
                ),
              ),
          ],
          if (albumList.isNotEmpty) ...[
            SliverToBoxAdapter(child: SectionHeader(l.albumsSection)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: CcDims.margin - CcDims.gap8),
                child: AlbumGrid(
                  albums: albumList,
                  shrinkWrap: true,
                  subtitleOf: (a) => [if (a.year != null) '${a.year}', l.tracksCount(a.trackCount)].join(', '),
                  onOpen: (a) => ShellNav.open<void>(context, AlbumDetailScreen(album: a)),
                ),
              ),
            ),
          ],
          if (artist.name != null)
            _CreditedSection(
              name: artist.name!,
              own: {for (final t in list) t.id},
              playCtx: playCtx,
            ),
        ],
      ),
    );
  }
}

/// «Compare come»: tracks where the artist is only credited, by role (never
/// the ones where they are the main artist).
class _CreditedSection extends ConsumerWidget {
  const _CreditedSection({
    required this.name,
    required this.own,
    required this.playCtx,
  });

  final String name;
  final Set<int> own;
  final PlayContext playCtx;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final byRole = <String, List<Track>>{};
    for (final c in ref.watch(artistCreditedProvider(name)).value ?? const []) {
      if (!own.contains(c.track.id)) (byRole[c.role] ??= []).add(c.track);
    }
    if (byRole.isEmpty) return const SliverToBoxAdapter();
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final extent = trackRowExtentOf(context, compact);
    final ctrl = ref.read(playerControllerProvider);
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: SectionHeader(l.creditsAppearsAs)),
        for (final e in byRole.entries) ...[
          SliverToBoxAdapter(child: SectionHeader(creditRoleLabel(l, e.key))),
          SliverList.builder(
            itemCount: e.value.length,
            itemBuilder: (_, i) => SizedBox(
              height: extent,
              child: LiveTrackRow(
                track: e.value[i],
                compact: compact,
                // Wide rows have an album column: the artist stays under the title.
                albumAsSubtitle: MediaQuery.sizeOf(context).width < CcDims.wideBreakpoint,
                onTap: () => ctrl.playFromList(e.value, i, context: playCtx),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

enum _ArtistAction { cover, restoreCover, download, youtube }

/// The ⋮ of the artist: the image, picked as for albums and playlists (D-566),
/// and the page on YouTube Music.
class _ArtistMenu extends ConsumerWidget {
  const _ArtistMenu({required this.artist, required this.picked, required this.tracks});

  final ArtistSummary artist;
  final bool picked;

  /// The songs «Scarica» keeps offline.
  final List<Track> tracks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Builder(
      builder: (button) {
        void run(_ArtistAction v) {
          if (!context.mounted) return;
          switch (v) {
            case _ArtistAction.cover:
              showCoverPicker(context, save: (ops, bytes, mime) => ops.setArtistCover(artist.key, bytes, mime));
            case _ArtistAction.restoreCover:
              ref.read(coverOpsProvider).restoreArtistCover(artist.key);
            case _ArtistAction.download:
              keepOfflineFlow(context, ref, tracks);
            case _ArtistAction.youtube:
              openYtmArtist(context, ref, artist.name!, open: (page) => ShellNav.open<void>(context, page));
          }
        }

        final items = [
          if (tracks.any((t) => t.kind == kStreamKind))
            (CatalogAction.download.icon, CatalogAction.download.label(l), _ArtistAction.download),
          (Icons.image_outlined, l.coverChange, _ArtistAction.cover),
          if (picked) (Icons.restore_rounded, l.artistImageRestore, _ArtistAction.restoreCover),
          if (kEnableYoutube && artist.name != null) (Icons.smart_display_rounded, l.ytmOnYoutubeMusic, _ArtistAction.youtube),
        ];
        return IconButton(
          key: const ValueKey('artist-more'),
          tooltip: l.moreActions,
          icon: Icon(CatalogAction.more.icon),
          onPressed: () async {
            if (isDesktop) {
              final b = button.findRenderObject()! as RenderBox;
              return showContextMenu(context, b.localToGlobal(Offset(0, b.size.height)), [
                [for (final (icon, label, v) in items) MenuAction(icon, label, () => run(v))],
              ]);
            }
            final v = await showCcActionSheet<_ArtistAction>(
              context: context,
              title: artist.name ?? l.unknownArtist,
              groups: [
                [for (final (icon, label, v) in items) CcAction(icon: icon, label: label, value: v)],
              ],
            );
            if (v != null) run(v);
          },
        );
      },
    );
  }
}

/// The library songs on the online artist page: the table of the local page when wide, or the album would be
/// written twice.
class ArtistLibraryRows extends StatelessWidget {
  const ArtistLibraryRows({super.key, required this.tracks, required this.onPlay});

  final List<Track> tracks;
  final void Function(int index) onPlay;

  @override
  Widget build(BuildContext context) => MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint
      ? TrackTable(tracks: tracks, compact: false, onPlay: (_, i) => onPlay(i))
      : SliverList.builder(
          itemCount: tracks.length,
          itemBuilder: (_, i) => SizedBox(
            height: trackRowExtentOf(context, false),
            child: LiveTrackRow(track: tracks[i], albumAsSubtitle: true, onTap: () => onPlay(i)),
          ),
        );
}

/// «Tutti i brani» of an artist: every library track of theirs, most played first.
class ArtistTracksScreen extends ConsumerWidget {
  const ArtistTracksScreen({super.key, required this.artist});

  final ArtistSummary artist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final tracks = ref.watch(artistTracksProvider(artist.key));
    final sort = ref.watch(listSortProvider(ListScreen.artistTracks));
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final ctrl = ref.read(playerControllerProvider);
    final name = artist.name ?? l.unknownArtist;
    final playCtx = PlayContext(PlayContextKind.artist, name);
    // Sorted by title first: the sort is stable, so equal values keep it.
    final shown = sort.apply(SortSpec.title.apply(tracks.value ?? const <Track>[]));
    // Not the key of the artist page under this one: its selection is its own.
    final key = '${SelectionKey.artistOf(artist.key)}:all';
    final selection = RowSelection(listKey: key, visibleIds: [for (final t in shown) t.id]);
    final extent = trackRowExtentOf(context, compact);
    void play(int i) => ctrl.playFromList(shown, i, context: playCtx);
    return SelectionScope(
      listKey: key,
      visibleIds: selection.visibleIds,
      child: Scaffold(
        appBar: SelectableAppBar(listKey: key, tracks: shown, normal: CcAppBar(contentWidth: CcDims.listWidth, title: l.allTracks)),
        body: PageFrame.list(
          child: AsyncBody(
            value: tracks,
            onRetry: () => ref.invalidate(artistTracksProvider(artist.key)),
            isEmpty: (t) => t.isEmpty,
            empty: EmptyState(icon: Icons.music_note_rounded, message: l.collectionNoTracks),
            rowHeight: extent,
            data: (_) => CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: SortBar(
                    countLabel:
                        '$name, ${collectionMeta(l, tracks: shown.length, durationMs: shown.fold<int>(0, (sum, t) => sum + playedDurationMs(t)))}',
                    screen: ListScreen.artistTracks,
                    sort: sort,
                    onChanged: ref.read(listSortProvider(ListScreen.artistTracks).notifier).set,
                  ),
                ),
                if (MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint)
                  TrackTable(tracks: shown, compact: compact, selection: selection, onPlay: (_, i) => play(i))
                else
                  SliverFixedExtentList.builder(
                    itemCount: shown.length,
                    itemExtent: extent,
                    itemBuilder: (_, i) => LiveTrackRow(
                      track: shown[i],
                      compact: compact,
                      selection: selection,
                      albumAsSubtitle: true,
                      onTap: () => play(i),
                    ),
                  ),
                SliverToBoxAdapter(child: SizedBox(height: CcDims.gap24 + context.dockInset)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
