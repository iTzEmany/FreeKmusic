import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/fire_and_log.dart';
import '../../../core/genres/genre_pick.dart' show mergedGenre;
import '../../../data/repositories/track_kinds.dart' show kStreamKind;
import '../../../l10n/genre_names.dart';
import '../../../providers/genre_list_providers.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/play_buttons.dart';
import '../../widgets/shuffle_button.dart';
import 'genre_manage.dart';
import 'genre_styles.dart';
import '../../../data/db/app_database.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/selection_providers.dart';
import '../../../providers/shuffle_plus_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../core/constants.dart';
import '../../../data/sort_spec.dart';
import '../../../providers/list_shuffle_providers.dart' show GenreShuffleKey, ShuffleMode, listShuffleProvider;
import '../../../providers/list_sort_providers.dart';
import '../../../core/online/yt_types.dart';
import '../../../services/shuffle_plus/genre_mix.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/section_header.dart';
import '../../widgets/sort_bar.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/track_actions.dart' show showOnlineActions;
import '../../../providers/library_mark_providers.dart';
import '../online/online_song_row.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/selection_bar.dart';
import '../../widgets/track_row.dart';
import '../../widgets/track_row_selection.dart';
import '../../widgets/cc_app_bar.dart';

String mixOffText(AppLocalizations l, GenreMixOff off) => switch (off) {
  GenreMixOff.jam => l.genreMixOffJam,
  GenreMixOff.metered => l.genreMixOffMetered,
  GenreMixOff.offline => l.genreMixOffOffline,
  GenreMixOff.noTool => l.genreMixOffNoTool,
  GenreMixOff.rateLimited => l.genreMixOffRateLimited,
};

/// What a mixed list shows without the placeholders, and where each row stands in it.
({List<MixItem> items, List<int> itemAt}) mixItemsOf(List<MixRow<Track>> rows) {
  final items = <MixItem>[];
  final itemAt = <int>[];
  for (final r in rows) {
    itemAt.add(items.length);
    if (r.track != null || r.suggestion != null) {
      items.add((track: r.track, online: r.suggestion?.result, seedTitle: r.suggestion?.seedTitle));
    }
  }
  return (items: items, itemAt: itemAt);
}

/// The stop text (when the mix is off) and the rows of a mixed list: library rows from
/// [trackRow] (given the row's index), suggested songs, and one placeholder node (D-356).
List<Widget> mixSlivers(
  BuildContext context, {
  required List<MixRow<Track>> rows,
  required GenreMixState mix,
  required bool compact,
  required Widget Function(Track t, int rowIndex) trackRow,
}) {
  final l = context.l10n;
  final extent = trackRowExtentOf(context, compact);
  final onlineExtent = onlineRowExtentOf(context);
  final firstSkeleton = rows.indexWhere((r) => r.track == null && r.suggestion == null);
  return [
    if (mix.off != null) _mixNote(context, mixOffText(l, mix.off!)),
    SliverVariedExtentList.builder(
      itemCount: rows.length,
      itemExtentBuilder: (i, _) => rows[i].track == null ? onlineExtent : extent,
      itemBuilder: (_, i) {
        final t = rows[i].track;
        if (t != null) return trackRow(t, i);
        final r = rows[i].suggestion;
        if (r != null) return MixSuggestedRow(result: r.result);
        // One semantic node for all the placeholder rows.
        final skeleton = Skeleton.list(
          rows: 1,
          rowHeight: onlineExtent,
          label: l.shufflePlusChoosing(mix.incoming),
        );
        return i == firstSkeleton ? skeleton : ExcludeSemantics(child: skeleton);
      },
    ),
  ];
}

/// A short line in the place of the suggestions.
Widget _mixNote(BuildContext context, String text) => SliverToBoxAdapter(
  child: Padding(
    padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap8),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.cc.textMuted)),
  ),
);

/// The songs of one big genre (null: without genre) with its styles that filter them; searched and sorted, the
/// online suggestions only with Casuale+ on, under them (D-1130).
class GenreScreen extends ConsumerStatefulWidget {
  const GenreScreen({super.key, required this.genre, this.style, this.embedded = false});

  /// Ids of `genre_table.dart`.
  final String? genre, style;

  /// Beside the list on a wide window: no back arrow.
  final bool embedded;

  @override
  ConsumerState<GenreScreen> createState() => _GenreScreenState();
}

class _GenreScreenState extends ConsumerState<GenreScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();

  /// The styles block has scrolled away: its closed row then stays under the title.
  final _past = ValueNotifier(false);
  late String? _style = widget.style;
  String _text = '';
  bool _searching = false, _allStyles = false;
  // A new order or filter is a new read: keep the list until it arrives.
  AsyncValue<List<Track>>? _prev, _prevFound;

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    _past.dispose();
    super.dispose();
  }

  /// No list to show: loading, failed or no track.
  Widget _noList(String title, AsyncValue<List<Track>> value, GenreFilter filter) {
    final l = context.l10n;
    return Scaffold(
      appBar: CcAppBar(title: title, implyLeading: !widget.embedded),
      body: PageFrame.list(
        child: AsyncBody(
          value: value,
          onRetry: () => ref.invalidate(genreTracksProvider(filter)),
          isEmpty: (t) => t.isEmpty,
          empty: EmptyState(
            icon: Icons.music_note_rounded,
            message: l.genreEmpty,
            actionLabel: widget.embedded ? null : l.back,
            onAction: widget.embedded ? null : () => Navigator.of(context).maybePop(),
          ),
          data: (_) => const SizedBox.shrink(),
        ),
      ),
    );
  }

  /// Zero-sized: says whether the scroll has gone past this point.
  Widget _mark() => SliverLayoutBuilder(
    builder: (_, c) {
      final past = c.scrollOffset > 0;
      if (past != _past.value) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _past.value = past;
        });
      }
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    },
  );

  /// The closed styles row, under the title once the block has scrolled away.
  Widget _pinned(VoidCallback onTap, Widget Function(bool, VoidCallback) styles, {required bool hidden}) =>
      ValueListenableBuilder(
        valueListenable: _past,
        builder: (context, past, _) => !past || hidden
            ? const SizedBox.shrink()
            : ColoredBox(
                key: const ValueKey('genre-styles-pinned'),
                color: Theme.of(context).scaffoldBackgroundColor,
                child: styles(false, onTap),
              ),
      );

  PreferredSizeWidget _bar(String title, String? genre, String? style, List<Track> streams) {
    final l = context.l10n;
    return CcAppBar(
      title: title,
      implyLeading: !widget.embedded,
      actions: [
        IconButton(
          key: const ValueKey('genre-search'),
          tooltip: l.navSearch,
          icon: Icon(_searching ? Icons.search_off_rounded : Icons.search_rounded),
          onPressed: () => _searching ? _closeSearch() : setState(() => _searching = true),
        ),
        if (genre != null || streams.isNotEmpty)
          IconButton(
            key: const ValueKey('genre-more'),
            tooltip: CatalogAction.more.label(l),
            icon: Icon(CatalogAction.more.icon),
            onPressed: () => showGenreMenu(context, ref, genre: genre, style: style, download: streams),
          ),
      ],
    );
  }

  /// The online suggestions under the saved songs, or why there are none.
  List<Widget> _suggested(List<MixRow<Track>> suggestions, GenreMixState mix, bool compact, bool nothingFound) {
    final l = context.l10n;
    return [
      if (nothingFound) _mixNote(context, l.genreMixNone),
      if (suggestions.isNotEmpty || mix.off != null) ...[
        if (suggestions.isNotEmpty)
          SliverToBoxAdapter(
            child: SectionHeader(l.genreSuggestedTitle, count: mix.suggested.isEmpty ? null : '${mix.suggested.length}'),
          ),
        ...mixSlivers(
          context,
          rows: suggestions,
          mix: mix,
          compact: compact,
          trackRow: (_, _) => const SizedBox.shrink(), // no library row here
        ),
      ],
    ];
  }

  void _toggle() {
    final open = !ref.read(genreStylesOpenProvider);
    fireAndLog(ref.read(genreStylesOpenProvider.notifier).set(open), 'genre styles open');
  }

  void _closeSearch() {
    _search.clear();
    setState(() {
      _text = '';
      _searching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final rules = ref.watch(genreRulesProvider).value ?? const <String, GenreRule>{};
    final list = ref.watch(genreListProvider).value;
    // A genre or style merged while the page is open: the page follows it, and comes back with the undo.
    final shownAs = mergedGenre(widget.genre, _style, {for (final r in rules.values) r.id: ?r.mergedInto});
    final genre = shownAs?.genre;
    String name(String id) => id == kRestStyle ? l.genreStyleRest : genreLabelOf(l, id, rules[id]?.name);
    final title = genre == null ? l.genreNone : name(genre);
    final found = list?.where((g) => g.id == genre).firstOrNull;
    final rows = found == null || genre == null
        ? const <StyleRow>[]
        : [for (final r in genreStyleRows(found, chosen: shownAs?.style)) (id: r.id, name: name(r.id), count: r.count)];
    final style = list == null || rows.any((r) => r.id == shownAs?.style) ? shownAs?.style : null;
    final filter = (genre: genre, style: style);
    final value = keepWhileLoading(ref.watch(genreTracksProvider(filter)), _prev);
    _prev = value.hasError ? null : value;
    final tracks = value.value;
    if (tracks == null || (tracks.isEmpty && style == null)) return _noList(title, value, filter);
    final shuffleIds = [for (final t in tracks) t.id];
    final shuffleKey = GenreShuffleKey(genre ?? '');
    // Off (or the build without YouTube): the mix is never read, so nothing is asked to the network.
    final plus = kEnableYoutube && ref.watch(listShuffleProvider(shuffleKey)) == ShuffleMode.plus;
    final answer = plus ? ref.watch(genreMixProvider(filter)).value : null;
    final mix = answer ?? GenreMixState.none;
    // Ended with nothing and no reason to tell: said, the page had promised suggestions.
    final nothingFound = answer != null && answer.off == null && answer.incoming == 0 && answer.suggested.isEmpty;
    final searching = _text.isNotEmpty;
    final matched = searching
        ? keepWhileLoading(ref.watch(genreSearchProvider((filter: filter, text: _text))), _prevFound)
        : null;
    _prevFound = matched;
    final shown = matched?.value ?? tracks;
    final arrived = <MixRow<Track>>[
      for (final s in mix.suggested) (track: null, suggestion: s),
      for (var i = 0; i < mix.incoming; i++) (track: null, suggestion: null),
    ];
    // Hidden while searching, but still part of what Play queues.
    final suggestions = searching ? const <MixRow<Track>>[] : arrived;
    List<MixItem> itemsOf(List<Track> songs, List<MixRow<Track>> more) =>
        mixItemsOf([for (final t in songs) (track: t, suggestion: null), ...more]).items;
    final ctrl = ref.read(playerControllerProvider);
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final ctx = PlayContext(PlayContextKind.playlist, title);
    final key = SelectionKey.genreOf(genre ?? '');
    final selection = RowSelection(listKey: key, visibleIds: [for (final t in shown) t.id]);
    final rowItems = itemsOf(shown, suggestions);
    final open = ref.watch(genreStylesOpenProvider);
    final total = list?.fold<int>(0, (sum, g) => sum + g.count) ?? 0;
    final count = found?.count ?? tracks.length;
    final streams = tracks.where((t) => t.kind == kStreamKind).toList();
    Widget styles(bool open, VoidCallback onToggle) => GenreStylesCard(
      open: open,
      rows: rows,
      chosen: style,
      total: count,
      showAll: _allStyles,
      onToggle: onToggle,
      onShowAll: () => setState(() => _allStyles = true),
      onChoose: (id) => setState(() => _style = id),
    );
    return SelectionScope(
      listKey: key,
      visibleIds: selection.visibleIds,
      child: Scaffold(
        appBar: SelectableAppBar(
          listKey: key,
          tracks: shown,
          normal: _bar(title, genre, style, streams),
        ),
        body: PageFrame.list(
          child: Stack(
            children: [
              CustomScrollView(
                controller: _scroll,
                slivers: [
                  SliverToBoxAdapter(
                    child: _Head(
                      meta: genre == null
                          ? '${l.tracksCount(count)}. ${l.genreNoneHelp}'
                          : total == 0
                          ? l.tracksCount(count)
                          : l.genreShareOfLibrary(l.tracksCount(count), (count * 100 / total).round().clamp(1, 100)),
                      // The filtered list, plus the suggested songs that have arrived: the search only narrows the rows.
                      onPlay: () => ctrl.playMixed(itemsOf(tracks, arrived), context: ctx, listKey: shuffleKey),
                      shuffle: ShufflePill(ids: shuffleIds, listKey: shuffleKey),
                    ),
                  ),
                  // Keyed and always three: a sliver that comes and goes would remount the rows below.
                  rows.isNotEmpty && !open ? _mark() : const SliverToBoxAdapter(child: SizedBox.shrink()),
                  SliverToBoxAdapter(child: rows.isEmpty ? const SizedBox.shrink() : styles(open, _toggle)),
                  rows.isNotEmpty && open ? _mark() : const SliverToBoxAdapter(child: SizedBox.shrink()),
                  if (_searching)
                    PageSearchSliver(
                      child: PageSearchBar(controller: _search, name: title, onQuery: (v) => setState(() => _text = v)),
                    )
                  else
                    const SliverToBoxAdapter(child: SizedBox.shrink()),
                  SliverToBoxAdapter(
                    child: SortBar(
                      countLabel: l.tracksCount(shown.length),
                      screen: ListScreen.genre,
                      sort: ref.watch(listSortProvider(ListScreen.genre)),
                      onChanged: ref.read(listSortProvider(ListScreen.genre).notifier).set,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: plus && !searching && mix.off == null && !nothingFound ? const _MixOnNotice() : const SizedBox.shrink(),
                  ),
                  if (searching && shown.isEmpty)
                    SliverToBoxAdapter(
                      child: NoResultsState(
                        query: _text,
                        onClear: () {
                          _search.clear();
                          setState(() => _text = '');
                        },
                      ),
                    ),
                  SliverFixedExtentList.builder(
                    itemCount: shown.length,
                    itemExtent: trackRowExtentOf(context, compact),
                    itemBuilder: (_, i) => LiveTrackRow(
                      track: shown[i],
                      compact: compact,
                      selection: selection,
                      onTap: () => ctrl.playMixed(rowItems, index: i, context: ctx, listKey: shuffleKey),
                    ),
                  ),
                  if (!searching) ..._suggested(suggestions, mix, compact, nothingFound),
                  SliverToBoxAdapter(child: SizedBox(height: CcDims.gap24 + context.dockInset)),
                ],
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _pinned(hidden: _searching || rows.isEmpty || (open && style == null), () {
                  // The block opens where it lives: at the top.
                  if (!open) _toggle();
                  _scroll.jumpTo(0);
                }, styles),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How many songs and their share, then «Riproduci» and «Casuale».
class _Head extends StatelessWidget {
  const _Head({required this.meta, required this.onPlay, required this.shuffle});

  final String meta;
  final VoidCallback onPlay;
  final Widget shuffle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(meta, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.cc.textMuted)),
        const SizedBox(height: CcDims.gap8),
        Wrap(
          spacing: CcDims.gap8,
          runSpacing: CcDims.gap8,
          children: [PlayPill(onPressed: onPlay), shuffle],
        ),
      ],
    ),
  );
}

/// Says why other songs follow the saved ones.
class _MixOnNotice extends StatelessWidget {
  const _MixOnNotice();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, CcDims.gap8),
      child: Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: Icon(Icons.shuffle_rounded, color: context.cc.textMuted),
          title: Text(l.genreMixOnTitle, style: text.titleSmall),
          subtitle: Text(l.genreMixOnHelp, style: text.bodySmall),
        ),
      ),
    );
  }
}

/// A suggested online song: «Suggerito» with the online icon; a tap streams it.
class MixSuggestedRow extends ConsumerWidget {
  const MixSuggestedRow({super.key, required this.result});

  final YtResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    return OnlineSongRow(
      result: result,
      mark: MarkSubject.online(result),
      tagLine: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.public_rounded, size: 14, color: cc.accentSoft),
          const SizedBox(width: CcDims.gap4),
          Flexible(
            child: Text(
              l.genreMixTag,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: cc.accentSoft),
            ),
          ),
        ],
      ),
      onTap: () => tapOnline(context, ref, result),
      onQueue: () => queueOnline(context, ref, result),
      onMore: () => showOnlineActions(context, ref, result),
    );
  }
}
