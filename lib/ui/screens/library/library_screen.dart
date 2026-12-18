import 'dart:math' as math;

import 'package:flutter/foundation.dart' show clampDouble;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/library_entries.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/playlist_delete_providers.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/permission_providers.dart';
import '../../../providers/ui_providers.dart'
    show librarySearchRequestProvider, searchPrefillProvider;
import '../../../data/repositories/smart_search.dart' show SearchIndex;
import '../../../providers/selection_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../shell/shell_nav.dart';
import '../playlists/playlists_screen.dart' show showPlaylistMenu, showSmartPlaylistMenu;
import '../../theme/tokens.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/library_filter_bar.dart';
import 'library_recent_searches.dart';
import 'library_results.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/async_body.dart' show RowsLoading;
import '../playlists/playlist_detail_screen.dart';
import 'album_detail_screen.dart';
import 'artist_screen.dart';
import '../smart/smart_playlist_screen.dart';
import '../../../providers/folder_actions.dart';
import 'library_island.dart';
import 'library_grid.dart';
import 'library_list.dart';
import 'library_shortcuts_section.dart';
import '../../widgets/page_frame.dart';

/// Playlists, albums and artists in one place, with Favourites and
/// «Tutti i brani» pinned on top.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  LibraryKind? _kind;

  /// Direction of the A–Z shown instead of a saved criterion this tab lacks;
  /// kept here so the saved criterion survives on the other tabs.
  bool? _fallbackAscending;
  bool _searching = false;
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();

  // How far the island has retracted, 1:1 with the scroll (D-407). Only the
  // island listens, so a scroll frame does not rebuild the list.
  final _shrink = ValueNotifier<double>(0);
  double _tabsHeight =
      libraryIslandTabsHeight; // tabs + scan status, reported by the island

  @override
  void dispose() {
    _shrink.dispose();
    _warm?.close();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  String _text = '';
  ProviderSubscription<AsyncValue<SearchIndex>>? _warm;

  void _setSearching(bool v) {
    _text = '';
    if (!v) _searchController.clear();
    // Index built on opening, before the first key (as Cerca does).
    _warm?.close();
    if (!v) _searchFocus.unfocus(); // the keyboard goes down at once
    _warm = v ? ref.listenManual(searchIndexProvider, (_, _) {}) : null;
    if (v) _shrink.value = 0; // the field lives in the title row
    setState(() => _searching = v);
  }

  /// Recent searches while the field is empty, the results otherwise.
  Widget _resultsPane(String text) => text.isEmpty
                          ? LibraryRecentSearches(
                              onPick: (q) {
                                _searchController.text = q;
                                _searchController.selection =
                                    TextSelection.collapsed(offset: q.length);
                                setState(() => _text = q.trim());
                                rememberLibrarySearch(ref, q);
                              },
                            )
                          : TappedResults(
                              onTapped: () => rememberLibrarySearch(ref, text),
                              child: LibraryResults(
                              text: text,
                              kind: _kind,
                              onOnline: () {
                                ref
                                    .read(searchPrefillProvider.notifier)
                                    .set(text);
                                _setSearching(false);
                                ShellNav.showSearch(context, ref);
                              },
                            ),
                            );

  /// Back and Esc first leave a selection made in the results.
  void _back() {
    if (ref.read(selectionProvider(SelectionKey.search.key)).active) {
      ref.read(selectionProvider(SelectionKey.search.key).notifier).clear();
    } else {
      _setSearching(false);
    }
  }

  void _setSettings({
    LibrarySort? sort,
    bool? ascending,
    bool? grid,
    int? density,
  }) {
    ref
        .read(settingsProvider.notifier)
        .update(
          (s) => s.copyWith(
            librarySort: sort?.name,
            librarySortAscending: ascending,
            libraryGrid: grid,
            libraryDensity: density,
          ),
        );
  }

  bool _onScroll(ScrollNotification n, double max) {
    // A fling still running must not retract the row that holds the field.
    if (_searching || n.depth != 0 || n.metrics.axis != Axis.vertical) {
      return false;
    }
    final delta = n is ScrollUpdateNotification ? n.scrollDelta ?? 0 : 0;
    // Never more than the list has scrolled: at the top the island is whole.
    _shrink.value = clampDouble(
      _shrink.value + delta,
      0,
      math.min(max, math.max(0, n.metrics.pixels)),
    );
    return false;
  }

  void _open(LibraryEntry e) {
    final Widget page = switch (e) {
      SmartEntry(:final smart) => SmartPlaylistScreen(id: smart.id),
      PlaylistEntry(:final playlist) => PlaylistDetailScreen(
        playlist: playlist.playlist,
      ),
      AlbumEntry(:final album) => AlbumDetailScreen(album: album),
      ArtistEntry(:final artist) => ArtistDetailScreen(artist: artist),
    };
    ShellNav.open<void>(context, page);
  }

  /// Playlist rows only: long press and ⋮ on a phone, right click on desktop (R-307).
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

  /// The list (or its empty, error and loading states) and the count label.
  (Widget, String) _body(
    LibrarySort sort,
    bool ascending,
    bool grid,
    int density,
    double inset,
  ) {
    final l = context.l10n;
    final playlists = ref.watch(playlistsProvider);
    final filtered = _kind == LibraryKind.album || _kind == LibraryKind.artist;
    final albums = ref.watch(
      filtered ? filteredAlbumsProvider : albumsProvider,
    );
    final artists = ref.watch(
      filtered ? filteredArtistsProvider : artistsProvider,
    );
    final built = ref.watch(libraryEntriesProvider((_kind, sort, ascending)));
    final folders = ref.watch(foldersProvider).value;
    final trackCount = ref.watch(trackCountProvider).value ?? 0;
    final denied = !ref.watch(audioPermissionProvider);

    Widget body;
    var isList = false;
    var count = l.libraryItemsCount(0);
    final error = playlists.error ?? albums.error ?? artists.error;
    if (denied) {
      body = EmptyState(
        icon: Icons.lock,
        message: l.permissionExplain,
        actionLabel: l.openSettings,
        onAction: ref.read(audioPermissionProvider.notifier).grant,
      );
    } else if (error != null) {
      body = LoadError(
        error,
        playlists.stackTrace ??
            albums.stackTrace ??
            artists.stackTrace ??
            StackTrace.current,
        onRetry: () {
          ref.invalidate(playlistsProvider);
          ref.invalidate(albumsProvider);
          ref.invalidate(artistsProvider);
          ref.invalidate(filteredAlbumsProvider);
          ref.invalidate(filteredArtistsProvider);
        },
      );
    } else if (!playlists.hasValue || !albums.hasValue || !artists.hasValue) {
      // Fixed rows may not fit a short pane: clipped instead of overflowing.
      body = const RowsLoading();
    } else if (trackCount == 0 && folders != null && folders.isEmpty) {
      body = EmptyState(
        icon: Icons.library_music,
        message: l.addMusicFolder,
        actionLabel: l.addFolder,
        onAction: () => addFolderAndScan(ref),
        secondaryLabel: l.useDefaultFolder,
        onSecondary: () => addDefaultFolderAndScan(ref),
      );
    } else {
      final entries = built.value!;
      count = switch (_kind) {
        null => l.libraryItemsCount(entries.length),
        LibraryKind.playlist => l.playlistsCount(entries.length),
        LibraryKind.album => l.albumsCount(entries.length),
        LibraryKind.artist => l.artistsCount(entries.length),
      };
      final Widget? shortcuts = _kind == null
          ? const LibraryShortcutsSection()
          : filtered
          ? const LibraryFilterBar()
          : null;
      isList = true;
      body = grid
          ? LibraryGrid(
              key: ValueKey<LibraryKind?>(_kind),
              header: shortcuts,
              topInset: inset,
              entries: entries,
              onOpen: _open,
              onMenu: _menu,
              density: density,
            )
          : LibraryList(
              key: ValueKey<LibraryKind?>(_kind),
              header: shortcuts,
              topInset: inset,
              entries: entries,
              onOpen: _open,
              onMenu: _menu,
              showLetters: sort == LibrarySort.alpha,
            );
    }

    if (!isList) {
      body = Padding(
        padding: EdgeInsets.only(top: inset),
        child: body,
      );
    }

    return (body, count);
  }

  void _setKind(LibraryKind? k) {
    ref.read(selectionProvider(SelectionKey.search.key).notifier).clear();
    setState(() {
      _kind = k;
      _shrink.value = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (savedGrid, savedSort, savedAscending, density) = ref.watch(
      settingsProvider.select(
        (s) => (s.libraryGrid, s.librarySort, s.librarySortAscending, s.libraryDensity),
      ),
    );
    // Never chosen: a grid on a wide screen, a list on the phone (F-109).
    final grid =
        savedGrid ??
        MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    var sort = LibrarySort.values.firstWhere(
      (s) => s.name == savedSort,
      orElse: () => LibrarySort.recent,
    );
    // Saved on another tab: the artists have no track count to sort by.
    final fallback = !LibrarySort.forKind(_kind).contains(sort);
    if (fallback) sort = LibrarySort.alpha;
    final ascending = fallback
        ? _fallbackAscending ?? sort.defaultAscending
        : savedAscending ?? sort.defaultAscending;

    // The list starts under the island, which floats above it.
    final rows = LibraryIslandRows.of(context);
    final inset = CcDims.gap12 + rows.fullHeight(_tabsHeight) + CcDims.gap8;
    final (body, count) = _body(sort, ascending, grid, density, inset);

    ref.listen(librarySearchRequestProvider, (_, _) {
      if (!_searching) _setSearching(true);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _searchFocus.requestFocus(),
      );
    });
    final text = _text;
    return PopScope(
      canPop: !_searching,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: CallbackShortcuts(
        bindings: {
          if (_searching)
            const SingleActivator(LogicalKeyboardKey.escape): _back,
        },
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: PageFrame(
            child: Stack(
              children: [
                // Kept mounted so the scroll position survives the search.
                Positioned.fill(
                  child: ExcludeFocus(
                    excluding: _searching,
                    child: Offstage(
                      offstage: _searching,
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (n) => _onScroll(n, rows.shrinkMax),
                        child: body,
                      ),
                    ),
                  ),
                ),
                if (_searching)
                  Positioned.fill(
                    key: const ValueKey('library-results'),
                    // Starts under the sort row and follows it as it closes.
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: ccDuration(context, CcMotion.sheet),
                      curve: CcMotion.curveIn,
                      builder: (_, t, child) => Padding(
                        padding: EdgeInsets.only(top: inset - rows.toolbar * t),
                        child: child,
                      ),
                      child: _resultsPane(text),
                    ),
                  ),
                Positioned(
                  top: CcDims.gap12,
                  left: CcDims.gap8,
                  right: CcDims.gap8,
                  child: LibraryIsland(
                    shrink: _shrink,
                    searching: _searching,
                    onSearch: () => _setSearching(true),
                    field: CcSearchField(
                      key: const ValueKey('library-search-bar'),
                      controller: _searchController,
                      focusNode: _searchFocus,
                      hint: l.librarySearchHint,
                      onQuery: (v) {
                        if (_searching) setState(() => _text = v);
                      },
                      onSubmitted: (v) => rememberLibrarySearch(ref, v),
                      onCloseEmpty: () => _setSearching(false),
                    ),
                    kind: _kind,
                    onKind: _setKind,
                    countLabel: count,
                    sort: sort,
                    ascending: ascending,
                    grid: grid,
                    density: density,
                    onDensity: (d) => _setSettings(density: d),
                    onSort: (s, asc) {
                      if (fallback && s == LibrarySort.alpha) {
                        setState(() => _fallbackAscending = asc);
                      } else {
                        _fallbackAscending = null;
                        _setSettings(sort: s, ascending: asc);
                      }
                    },
                    onToggleGrid: () {
                      // The new list starts at the top, so the island is whole.
                      _shrink.value = 0;
                      _setSettings(grid: !grid);
                    },
                    onTabsHeight: (h) {
                      if ((h - _tabsHeight).abs() > 0.5) {
                        setState(() => _tabsHeight = h);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

