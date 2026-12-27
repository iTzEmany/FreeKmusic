import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_providers.dart' show searchTracksProvider;
import '../../../providers/online_collection_providers.dart' show OnlineCollectionRef;
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../data/db/app_database.dart' show Track;
import '../../../services/online/catalog/chart_genres.dart';
import '../../../services/online/search/shared_text.dart' show InvalidShareLink, SharedCollection, routeSharedText;
import '../../../providers/settings_providers.dart';
import '../../../providers/nav_providers.dart' show SearchSection;
import '../../../providers/ui_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/genre_grid.dart';
import '../../widgets/motion.dart' show RiseIn;
import '../../widgets/section_header.dart';
import '../../theme/app_theme.dart' show trackRowExtentOf;
import '../../widgets/track_row.dart';
import '../youtube/online_results.dart';
import '../online/online_playlist_screen.dart';
import 'chart_genre_labels.dart';
import 'search_music_extras.dart';
import 'search_section_bar.dart';
import '../../widgets/shelf_scroller.dart';

/// Search › Music: online only (D-355, the library is searched from Library).
/// Under the field: recent searches, top artists, Top 100 and the Top 20 genre grid.
class SearchMusicSection extends ConsumerStatefulWidget {
  const SearchMusicSection({super.key, this.title, required this.bar, required this.oneRow});

  /// See [SearchPage] and [SearchHead].
  final Widget? title;
  final Widget? bar;
  final bool oneRow;

  @override
  ConsumerState<SearchMusicSection> createState() => _SearchMusicSectionState();
}

class _SearchMusicSectionState extends ConsumerState<SearchMusicSection> {
  // Shared with the shell, which clears it when Search is left.
  late final _controller = ref.read(searchControllerProvider(SearchSection.music));
  Timer? _debounce;
  late String _text = _controller.text.trim();
  int _submitted = 0;

  /// The text the online search ran for: while the field differs from it, the
  /// library results show instead and nothing goes to the network (D-866).
  String _searched = '';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    // A text sent here before this tab was ever opened.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _applyPrefill(ref.read(searchPrefillProvider));
    });
  }

  /// «Cerca questo brano» from the radio: runs the text.
  void _applyPrefill(String? text) {
    if (text == null || text.trim().isEmpty) return;
    ref.read(searchPrefillProvider.notifier).set(null);
    _controller.text = text;
    _controller.selection = TextSelection.collapsed(offset: text.length);
    setState(() {
      _text = _searched = text.trim();
      _submitted++;
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.removeListener(_onTextChanged);
    super.dispose();
  }

  // Also fires on cursor moves, hence the comparison.
  void _onTextChanged() {
    _debounce?.cancel();
    final v = _controller.text.trim();
    if (v == _text) return;
    _debounce = Timer(CcTiming.debounce, () {
      if (mounted) {
        setState(() {
          _text = v;
          if (v != _searched) _searched = '';
        });
      }
    });
  }

  void _remember(String q) {
    final t = q.trim();
    if (t.isEmpty) return;
    // A share link (up to 2000 characters, readable or not) opens its page: it is not a search to come back to.
    final shared = routeSharedText(t);
    if (shared is SharedCollection || shared is InvalidShareLink) return;
    ref
        .read(settingsProvider.notifier)
        .update(
          (s) => s.copyWith(
            recentSearches: [
              t,
              ...s.recentSearches.where(
                (e) => e.toLowerCase() != t.toLowerCase(),
              ),
            ].take(10).toList(),
          ),
        );
  }

  void _submit(String v) {
    _debounce?.cancel();
    _remember(v);
    setState(() {
      _text = _searched = v.trim();
      _submitted++;
    });
  }

  void _useRecent(String q) {
    _controller.text = q;
    _controller.selection = TextSelection.collapsed(offset: q.length);
    _submit(q);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(searchPrefillProvider, (_, next) => _applyPrefill(next));
    // F5: the same search again.
    listenReload(context, ref, () {
      if (_text.isNotEmpty) {
        setState(() {
          _searched = _text;
          _submitted++;
        });
      }
    });
    return SearchPage(
      title: widget.title,
      head: [
        SearchHead(
          bar: widget.bar,
          oneRow: widget.oneRow,
          closed: _text.isNotEmpty,
          field: PageSearchBar(
            controller: _controller,
            focusNode: ref.watch(searchFocusProvider(SearchSection.music)),
            hint: context.l10n.ytHint,
            onSubmitted: _submit,
            onClear: () {
              _controller.clear();
              setState(() => _text = '');
            },
          ),
        ),
      ],
      body: _text.isEmpty
          ? _EmptyQuery(onRecent: _useRecent)
          : _submitted > 0 && _text == _searched
          ? OnlineResults(query: _text, submitted: _submitted)
          : _TypingResults(text: _text, onOnline: () => _submit(_text)),
    );
  }
}

/// While typing: the library matches at each (debounced) keystroke, under the
/// row that sends the online search (D-866, D-881).
class _TypingResults extends ConsumerWidget {
  const _TypingResults({required this.text, required this.onOnline});

  final String text;
  final VoidCallback onOnline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final tracks = ref.watch(searchTracksProvider(text)).value ?? const <Track>[];
    final extent = trackRowExtentOf(context, false);
    return ListView.builder(
      padding: EdgeInsets.only(bottom: context.dockInset),
      itemCount: tracks.length + 1,
      itemBuilder: (_, i) => i == 0
          ? ListTile(
              key: const ValueKey('search-online-row'),
              leading: const Icon(Icons.travel_explore_rounded),
              title: Text(l.searchOnlineRow(text), maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: onOnline,
            )
          : SizedBox(
              key: ValueKey(tracks[i - 1].id),
              height: extent,
              child: LiveTrackRow(
                track: tracks[i - 1],
                onTap: () => ref.read(playerControllerProvider).playFromList(
                  tracks,
                  i - 1,
                  context: const PlayContext(PlayContextKind.search),
                ),
              ),
            ),
    );
  }
}

/// Recent searches, top artists, Top 100, then the 12 macro-genres that open a Top 20 (D-591).
class _EmptyQuery extends ConsumerWidget {
  const _EmptyQuery({required this.onRecent});

  final void Function(String) onRecent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final recents = ref.watch(settingsProvider.select((s) => s.recentSearches));
    return CustomScrollView(
      slivers: [
        if (recents.isNotEmpty)
          SliverToBoxAdapter(
            child: RiseIn(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(l.recentSearches),
                  // One row, so the genre grid stays near the top (F-1724).
                  ShelfScroller(
                    builder: (_, controller) => SingleChildScrollView(
                      key: const ValueKey('search-recents'),
                      controller: controller,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
                      child: Row(
                        spacing: CcDims.gap8,
                        children: [for (final q in recents) _RecentChip(q, onTap: () => onRecent(q))],
                      ),
                    ),
                  ),
                  const SizedBox(height: CcDims.gap8),
                ],
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SearchTopArtists()),
        const SliverToBoxAdapter(child: SearchTop100()),
        SliverToBoxAdapter(child: SectionHeader(l.chartGridTitle)),
        GenreGrid(
          columns: 3,
          wideColumns: 6,
          items: [
            for (final g in chartGenres)
              GenreItem(g.id, chartGenreLabel(l, g.id)),
          ],
          onSelect: (id) => ShellNav.open<void>(
            context,
            OnlinePlaylistScreen(
              OnlineCollectionRef.chart(chartGenres.firstWhere((g) => g.id == id)),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(height: 24 + context.dockInset),
        ),
      ],
    );
  }
}

/// A recent search: tap runs it, the ✕ forgets it.
class _RecentChip extends ConsumerWidget {
  const _RecentChip(this.query, {required this.onTap});

  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const radius = BorderRadius.all(Radius.circular(CcDims.rPill));
    return Material(
      color: context.cc.surface2,
      borderRadius: radius,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: CcDims.gap48, minWidth: CcDims.gap48, maxWidth: CcDims.shelfCard * 2),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: CcDims.gap16),
                child: Center(
                  widthFactor: 1,
                  child: Text(query, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelLarge),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: context.l10n.removeRecentSearch(query),
            icon: const Icon(Icons.close_rounded, size: 18),
            onPressed: () => ref
                .read(settingsProvider.notifier)
                .update((s) => s.copyWith(recentSearches: [...s.recentSearches]..remove(query))),
          ),
        ],
      ),
    );
  }
}
