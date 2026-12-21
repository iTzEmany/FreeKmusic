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
import '../../../providers/ui_providers.dart';
import '../../shell/shell_nav.dart';
import '../../../core/theme/palette.dart' show chartGenreColors;
import '../../theme/tokens.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/activity_button.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/genre_grid.dart';
import '../../widgets/motion.dart' show RiseIn;
import '../../widgets/section_header.dart';
import '../../theme/app_theme.dart' show trackRowExtentOf;
import '../../widgets/track_row.dart';
import '../youtube/online_results.dart';
import '../online/online_playlist_screen.dart';
import 'chart_genre_labels.dart';

/// Search is online only (D-355): the library is searched from Library. Under
/// the always-visible bar: recent searches and the Top 20 genre grid.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  // Shared with the shell, which clears it when Search is left.
  late final _controller = ref.read(searchControllerProvider);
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
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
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
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: PageFrame(child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              CcDims.margin,
              CcDims.gap12,
              CcDims.margin,
              CcDims.gap8,
            ),
            child: Row(
              children: [
                Flexible(child: Text(l.navSearch, style: theme.headlineSmall)),
                IconButton(
                  tooltip: l.ytInfoTooltip,
                  icon: const Icon(Icons.info_outline_rounded),
                  onPressed: () => showLegalInfo(context),
                ),
                const Spacer(),
                const ActivityButton(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
            child: CcSearchField(
              controller: _controller,
              focusNode: ref.watch(searchFocusProvider),
              hint: l.ytHint,
              onSubmitted: _submit,
              onClear: () {
                _controller.clear();
                setState(() => _text = '');
              },
            ),
          ),
          Expanded(
            child: _text.isEmpty
                ? _EmptyQuery(onRecent: _useRecent)
                : _submitted > 0 && _text == _searched
                ? OnlineResults(query: _text, submitted: _submitted)
                : _TypingResults(text: _text, onOnline: () => _submit(_text)),
          ),
        ],
      )),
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

/// Recent searches, then the 12 macro-genres that open a Top 20 (D-591).
class _EmptyQuery extends ConsumerWidget {
  const _EmptyQuery({required this.onRecent});

  final void Function(String) onRecent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final recents = ref.watch(settingsProvider.select((s) => s.recentSearches));
    return CustomScrollView(
      slivers: [
        if (recents.isNotEmpty)
          SliverToBoxAdapter(
            child: RiseIn(
              child: Column(
                children: [
                  SectionHeader(l.recentSearches),
                  // Five rows, dense: the genre grid stays near the top (F-733).
                  for (final q in recents.take(5))
                    ListTile(
                      dense: true,
                      leading: Icon(Icons.search_rounded, color: cc.textMuted),
                      title: Text(
                        q,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        tooltip: l.removeRecentSearch(q),
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => ref
                            .read(settingsProvider.notifier)
                            .update(
                              (s) => s.copyWith(
                                recentSearches: [...s.recentSearches]
                                  ..remove(q),
                              ),
                            ),
                      ),
                      onTap: () => onRecent(q),
                    ),
                ],
              ),
            ),
          ),
        SliverToBoxAdapter(child: SectionHeader(l.chartGridTitle)),
        GenreGrid(
          columns: 3,
          wideColumns: 6,
          items: [
            for (final g in chartGenres)
              GenreItem(g.id, chartGenreLabel(l, g.id), color: chartGenreColors[g.id]),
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
