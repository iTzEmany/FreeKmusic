import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../core/text_utils.dart';
import '../../../data/repositories/library_entries.dart';
import '../../../data/repositories/track_kinds.dart' show LibraryFilter;
import '../../../data/sort_spec.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/folder_actions.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/list_sort_providers.dart';
import '../../../providers/playlist_delete_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/smart_playlist_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/create_flows.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/library_filter_bar.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/sort_bar.dart';
import '../playlists/playlist_detail_screen.dart';
import '../playlists/playlist_menu.dart';
import '../smart/smart_playlist_editor.dart';
import '../smart/smart_playlist_screen.dart';
import 'album_detail_screen.dart';
import 'artist_screen.dart';
import 'library_grid.dart';
import 'library_list.dart';

Iterable<String?> _searchFields(LibraryEntry e) => [e.title, if (e is AlbumEntry) e.artist];

/// The one screen of Playlist, Album and Artisti: title, search field, filters, count with «Ordina
/// per», then the list or the grid.
class LibraryListScreen extends ConsumerStatefulWidget {
  const LibraryListScreen({super.key, required this.screen, this.actions, this.filters, this.where});

  /// [ListScreen.playlists], [ListScreen.albums] or [ListScreen.artists].
  final ListScreen screen;
  final List<Widget>? actions;

  /// The playlists' own chips and their test; Album and Artisti have the storage filter.
  final Widget? filters;
  final bool Function(LibraryEntry)? where;

  @override
  ConsumerState<LibraryListScreen> createState() => _LibraryListScreenState();
}

class _LibraryListScreenState extends ConsumerState<LibraryListScreen> {
  final _search = TextEditingController();
  String _text = '';

  ListScreen get _screen => widget.screen;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _onQuery(String v) async {
    final sort = ref.read(listSortProvider(_screen));
    final all = ref.read(libraryEntriesProvider((_screen, sort.key, sort.ascending, true))).value;
    // Thousands of albums get their search texts made off the UI thread, as the track lists do.
    if (v.isNotEmpty && widget.where == null && all != null && all.length > 2000) {
      try {
        await primeHaystacks(all, _searchFields);
      } on Object catch (e, st) {
        AppLog.w('search prime failed', e, st);
      }
      // The field may have changed while the isolate worked.
      if (!mounted || _search.text.trim() != v.trim()) return;
    }
    setState(() => _text = v);
  }

  String _title() {
    final l = context.l10n;
    return switch (_screen) {
      ListScreen.albums => l.albums,
      ListScreen.artists => l.artists,
      _ => l.navPlaylists,
    };
  }

  String _count(List<LibraryEntry> entries) {
    final l = context.l10n;
    return switch (_screen) {
      ListScreen.albums => l.albumsCount(entries.length),
      // The unknown artist is listed but not counted, as on the Library button.
      ListScreen.artists => l.artistsCount(entries.where((e) => e.id.isNotEmpty).length),
      _ => l.playlistsCount(entries.length),
    };
  }

  void _retry() {
    switch (_screen) {
      case ListScreen.albums:
        ref.invalidate(filteredAlbumsProvider);
      case ListScreen.artists:
        ref.invalidate(filteredArtistsProvider);
      default:
        ref.invalidate(playlistsProvider);
        ref.invalidate(smartPlaylistsProvider);
    }
  }

  void _open(LibraryEntry e) => ShellNav.open<void>(context, switch (e) {
    SmartEntry(:final smart) => SmartPlaylistScreen(id: smart.id),
    PlaylistEntry(:final playlist) => PlaylistDetailScreen(playlist: playlist.playlist),
    AlbumEntry(:final album) => AlbumDetailScreen(album: album),
    ArtistEntry(:final artist) => ArtistDetailScreen(artist: artist),
  });

  /// Playlists only: long press and ⋮ on a phone, right click on desktop (R-307).
  void _menu(LibraryEntry e, Offset at) {
    switch (e) {
      case SmartEntry(:final smart):
        showSmartPlaylistMenu(context, ref, smart, at);
      case PlaylistEntry(:final playlist):
        showPlaylistMenu(context, ref, playlist.playlist, at);
      case AlbumEntry() || ArtistEntry():
        return;
    }
  }

  Widget _empty() {
    final l = context.l10n;
    if (_screen == ListScreen.playlists) {
      return EmptyState(
        icon: Icons.queue_music_rounded,
        message: l.noPlaylists,
        actionLabel: l.libraryCreatePlaylist,
        onAction: () => createPlaylistFlow(
          context,
          ref,
          onSmart: () => ShellNav.open<bool>(context, const SmartPlaylistEditor()),
        ),
      );
    }
    return EmptyState(
      icon: _screen == ListScreen.albums ? Icons.album_rounded : Icons.person_rounded,
      message: _screen == ListScreen.albums ? l.libraryNoAlbums : l.libraryNoArtists,
      actionLabel: l.addFolder,
      onAction: () => addFolderAndScan(ref),
    );
  }

  /// List/grid and, on a wide grid, its density: per device.
  List<Widget> _viewSwitches(bool grid, int density) {
    final l = context.l10n;
    void save({bool? grid, int? density}) => ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(libraryGrid: grid, libraryDensity: density));
    return [
      if (grid && MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint)
        Padding(
          // Clear of «Ordina per».
          padding: const EdgeInsetsDirectional.only(start: CcDims.gap8),
          child: SegmentedButton<int>(
            key: const ValueKey('library-density'),
            showSelectedIcon: false,
            segments: [
              for (final (i, t, name) in [
                (0, 'S', l.densitySmall),
                (1, 'M', l.densityMedium),
                (2, 'L', l.densityLarge),
              ])
                ButtonSegment(
                  value: i,
                  label: Semantics(label: name, excludeSemantics: true, child: Text(t)),
                  tooltip: l.viewDensity,
                ),
            ],
            selected: {density},
            onSelectionChanged: (v) => save(density: v.first),
          ),
        ),
      IconButton(
        tooltip: grid ? l.viewAsList : l.viewAsGrid,
        icon: Icon(grid ? Icons.view_list_rounded : Icons.grid_view_rounded),
        onPressed: () => save(grid: !grid),
      ),
    ];
  }

  Widget _content(List<LibraryEntry> all, SortSpec sort, bool narrowed) {
    if (all.isEmpty && !narrowed) return _empty();
    final (savedGrid, density) = ref.watch(settingsProvider.select((s) => (s.libraryGrid, s.libraryDensity)));
    final grid = savedGrid ?? MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    final entries = filterByText(
      widget.where == null ? all : all.where(widget.where!).toList(),
      _text,
      _searchFields,
    );
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_screen != ListScreen.playlists) LibraryFilterBar(screen: _screen),
        ?widget.filters,
        SortBar(
          countLabel: _count(entries),
          screen: _screen,
          sort: sort,
          onChanged: ref.read(listSortProvider(_screen).notifier).set,
          trailing: _viewSwitches(grid, density),
        ),
        if (entries.isEmpty) EmptyState(icon: Icons.search_off_rounded, message: context.l10n.noResults),
      ],
    );
    final alphabetical = sort.key == SortKey.title;
    return grid
        ? LibraryGrid(
            header: header,
            topInset: 0,
            entries: entries,
            onOpen: _open,
            onMenu: _menu,
            density: density,
            alphabetical: alphabetical,
          )
        : LibraryList(
            header: header,
            topInset: 0,
            entries: entries,
            onOpen: _open,
            onMenu: _menu,
            showLetters: alphabetical,
          );
  }

  @override
  Widget build(BuildContext context) {
    final sort = ref.watch(listSortProvider(_screen));
    final narrowed = _screen != ListScreen.playlists && ref.watch(libraryFilterProvider(_screen)) != LibraryFilter.all;
    return Scaffold(
      appBar: CcAppBar(contentWidth: CcDims.listWidth, title: _title(), actions: widget.actions),
      body: PageFrame.list(
        child: Column(
          children: [
            PageSearchBar(controller: _search, name: _title(), onQuery: _onQuery),
            Expanded(
              child: AsyncBody(
                value: ref.watch(libraryEntriesProvider((_screen, sort.key, sort.ascending, true))),
                onRetry: _retry,
                data: (all) => _content(all, sort, narrowed),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
