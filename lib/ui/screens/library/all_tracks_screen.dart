import 'package:codecore/data/repositories/track_trim.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sort_spec.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/folder_actions.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/selection_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../providers/list_shuffle_providers.dart' show listKeyOf;
import '../../../providers/settings_providers.dart';
import '../../../providers/list_sort_providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../../data/db/app_database.dart';
import '../../widgets/alpha_scroller.dart';
import '../../widgets/empty_state.dart';
import '../../../data/repositories/track_kinds.dart' show LibraryFilter;
import '../../widgets/library_filter_bar.dart';
import '../../widgets/play_buttons.dart';
import '../../widgets/sort_bar.dart';
import '../../widgets/shuffle_button.dart';
import '../../widgets/selection_bar.dart';
import '../../widgets/track_row.dart' show trackRowWide;
import '../../widgets/track_table.dart';
import '../../widgets/track_row_selection.dart';
import '../../widgets/collection_meta.dart';
import 'scan_status.dart';
import '../../widgets/shrinking_header.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/page_frame.dart';

class _AllTracksHeader extends StatelessWidget {
  const _AllTracksHeader({
    required this.loaded,
    required this.shown,
    required this.shuffleKey,
    required this.wide,
    required this.onPlay,
    required this.title,
  });

  final String title;
  final bool loaded;
  final List<Track> shown;
  final Object shuffleKey;
  final bool wide;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final cc = context.cc;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CcDims.margin,
        CcDims.gap8,
        CcDims.margin,
        CcDims.gap12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: wide ? theme.displaySmall : theme.headlineSmall,
                ),
                // The count is in the «Ordina per» row; no «0 minuti» while loading or on error.
                if (loaded && shown.isNotEmpty) ...[
                  const SizedBox(height: CcDims.gap4),
                  Text(
                    durationWords(l, shown.fold<int>(0, (sum, t) => sum + playedDurationMs(t))),
                    style: theme.bodyMedium?.copyWith(color: cc.textMuted),
                  ),
                ],
              ],
            ),
          ),
          if (shown.isNotEmpty) ...[
            PlayCircleButton(size: 48, onPressed: onPlay),
            ShuffleModeButton(
              size: 24,
              dot: false,
              listIds: () async => [for (final t in shown) t.id],
              listKey: shuffleKey,
            ),
          ],
        ],
      ),
    );
  }
}

/// Every track as a collection: title, Play, Shuffle and search stay; the filter
/// and «Ordina per» follow the scroll (gone going down, back going up).
class AllTracksScreen extends ConsumerStatefulWidget {
  const AllTracksScreen({super.key, this.initialSort, this.downloadedNoPlaylist = false});

  /// Only the downloaded tracks that are in no playlist (D-485).
  final bool downloadedNoPlaylist;

  /// Order of this opening only (null: the saved one); never written.
  final SortSpec? initialSort;

  @override
  ConsumerState<AllTracksScreen> createState() => _AllTracksScreenState();
}

class _AllTracksScreenState extends ConsumerState<AllTracksScreen> {
  static final _selectionKey = SelectionKey.all.key;
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  // Local: another AllTracksScreen open at the same time keeps its own text.
  String _text = '';
  late SortSpec? _opening = widget.initialSort;
  // A new query is a new provider: keep the old list on screen until it loads.
  AsyncValue<List<Track>>? _prev;
  final _header = ShrinkingHeaderController();
  // Title and field move into the scroll view on a short screen without losing focus.
  final _top = GlobalKey();

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  ListScreen get _screen => widget.downloadedNoPlaylist ? ListScreen.downloaded : ListScreen.tracks;

  void _choose(SortSpec spec) {
    if (_opening != null) setState(() => _opening = null);
    ref.read(listSortProvider(_screen).notifier).set(spec);
  }

  Widget _list(
    List<Track> list,
    TrackQuery query,
    bool compact,
    PlayerController ctrl,
    PlayContext ctx,
  ) {
    final current = tableSortOf(query.sort);
    return TrackTable(
      tracks: list,
      compact: compact,
      selection: RowSelection(
        listKey: _selectionKey,
        visibleIds: [for (final t in list) t.id],
      ),
      sort: current,
      onSort: (c) {
        final next = current?.clicked(c) ?? TableSort(c);
        _choose(next.ascending ? c.sortSpec : SortSpec(c.sortSpec.key, !c.sortSpec.ascending));
      },
      // The queue is the list as shown, in the order of the sorted column.
      onPlay: (_, i) => ctrl.playFromList(list, i, context: ctx),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(listSortProvider(_screen));
    final query = TrackQuery(
      text: _text,
      sort: _opening ?? saved,
      filter: widget.downloadedNoPlaylist ? LibraryFilter.all : ref.watch(libraryFilterProvider(ListScreen.tracks)),
    );
    final fresh = widget.downloadedNoPlaylist
        ? ref.watch(downloadedNoPlaylistProvider(query))
        : ref.watch(tracksProvider(query));
    final tracks = keepWhileLoading(fresh, _prev);
    _prev = tracks.hasError ? null : tracks;
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final ctrl = ref.read(playerControllerProvider);
    final ctx = PlayContext(
      query.text.trim().isEmpty
          ? PlayContextKind.library
          : PlayContextKind.search,
    );
    final shown = tracks.value ?? const <Track>[];
    // One key for the pill and Play: they must be the same list (D-534).
    final shuffleKey = listKeyOf([for (final t in shown) t.id]);
    final wide = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    return SelectionScope(
      listKey: _selectionKey,
      visibleIds: [for (final t in shown) t.id],
      child: Scaffold(
        appBar: SelectableAppBar(
          listKey: _selectionKey,
          tracks: shown,
          normal: const CcAppBar(contentWidth: PageFrame.maxWidth),
        ),
        body: PageFrame(child: LayoutBuilder(builder: (context, box) {
          final short = shortViewport(context, box.maxHeight);
          final name = widget.downloadedNoPlaylist ? context.l10n.downloadedNoPlaylist : context.l10n.allTracks;
          final top = Column(
            key: _top,
            mainAxisSize: MainAxisSize.min,
            children: [
              const ScanStatus(),
              _AllTracksHeader(
                title: name,
                loaded: tracks.hasValue,
                shown: shown,
                shuffleKey: shuffleKey,
                wide: wide,
                onPlay: () => ctrl.playAll(
                  shown,
                  context: ctx,
                  listKey: shuffleKey,
                ),
              ),
              PageSearchBar(controller: _controller, name: name, onQuery: (v) => setState(() => _text = v)),
            ],
          );
          return Column(
            children: [
              if (!short) top,
              Expanded(child: _scrollView(query, tracks, shown, compact, ctrl, ctx, short ? top : null)),
            ],
          );
        })),
      ),
    );
  }

  Widget _empty(TrackQuery query) {
    final l = context.l10n;
    if (query.text.isNotEmpty) {
      return NoResultsState(
        query: query.text,
        onClear: () {
          _controller.clear();
          setState(() => _text = '');
        },
      );
    }
    if (widget.downloadedNoPlaylist) {
      return EmptyState(icon: Icons.music_off, message: l.downloadedNoPlaylistEmpty);
    }
    final streamed = query.filter == LibraryFilter.stream;
    final all = query.filter == LibraryFilter.all;
    return EmptyState(
      icon: Icons.music_off,
      message: streamed ? l.noStreamedTracks : l.noTracks,
      actionLabel: all ? l.addFolder : null,
      onAction: all ? () => addFolderAndScan(ref) : null,
    );
  }

  Widget _scrollView(
    TrackQuery query,
    AsyncValue<List<Track>> tracks,
    List<Track> shown,
    bool compact,
    PlayerController ctrl,
    PlayContext ctx,
    Widget? top, // the fixed part, when it has to scroll
  ) {
    final l = context.l10n;
    final rowHeight = trackRowExtentOf(context, compact);
    // The A–Z strip only makes sense when the order is alphabetical; otherwise by position.
    final byTitle = query.sort.key == SortKey.title;
    final byArtist = query.sort.key == SortKey.artist;
    // Nothing saved at all: only the empty state, no filter and no «Ordina per».
    final bare = tracks.hasValue && shown.isEmpty && query.text.isEmpty && query.filter == LibraryFilter.all;
    return LayoutBuilder(builder: (context, box) {
    final wide = trackRowWide(context, box.maxWidth);
    return AlphaScroller(
      controller: _scroll,
      itemExtent: rowHeight,
      itemCount: shown.length,
      topInset: () => _header.visible,
      start: () => _header.extent + (wide ? kTableHeaderHeight : 0),
      letters: [
        // No A–Z strip on a short screen: its offsets assume the list starts the view.
        if (top == null && (byTitle || byArtist))
          for (final t in shown) leadingLetter(byTitle ? t.title : t.artist),
      ],
      child: CustomScrollView(
        controller: _scroll,
        slivers: [
          if (top != null) SliverToBoxAdapter(child: top),
          if (!bare) ShrinkingHeader(
            controller: _header,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!widget.downloadedNoPlaylist) const LibraryFilterBar(screen: ListScreen.tracks),
                SortBar(
                  countLabel: tracks.hasValue ? l.tracksCount(shown.length) : '',
                  screen: _screen,
                  sort: query.sort,
                  onChanged: _choose,
                ),
              ],
            ),
          ),
          SliverAsyncBody(
            value: tracks,
            loading: SliverToBoxAdapter(child: RowsLoading(rowHeight: rowHeight)),
            onRetry: () => ref.invalidate(
              widget.downloadedNoPlaylist
                  ? downloadedNoPlaylistProvider(query)
                  : tracksProvider(query),
            ),
            data: (list) => list.isEmpty
                ? SliverFillRemaining(
                    hasScrollBody: false,
                    child: _empty(query),
                  )
                : _list(list, query, compact, ctrl, ctx),
          ),
          SliverToBoxAdapter(child: SizedBox(height: context.dockInset)),
        ],
      ),
    );
    });
  }
}
