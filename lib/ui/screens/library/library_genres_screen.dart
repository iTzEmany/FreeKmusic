import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/genres/genre_table.dart' show styleName;
import '../../../core/text_utils.dart';
import '../../../data/db/app_database.dart' show GenreRule;
import '../../../data/repositories/genre_pick_repository.dart' show GenreCount;
import '../../../data/sort_spec.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/genre_names.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/folder_actions.dart';
import '../../../providers/genre_list_providers.dart';
import '../../../providers/genre_search_progress.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/list_sort_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/clip_under_pinned.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/genre_sign.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/sort_bar.dart';
import '../search/genre_screen.dart';
import 'genre_tiles.dart';

/// The genre tiles that match [text] (a genre name, or a style, which then opens chosen), sorted.
List<GenreTileData> genreTiles(
  AppLocalizations l,
  List<GenreCount> genres,
  Map<String, GenreRule> rules,
  SortSpec sort,
  String text,
) {
  final needle = searchFold(text);
  String name(String id) => genreLabelOf(l, id, rules[id]?.name);
  final out = <GenreTileData>[];
  for (final g in genres) {
    final id = g.id;
    if (id == null) continue;
    final label = name(id);
    String? found;
    if (needle.isNotEmpty && !searchFold(label).contains(needle)) {
      found = g.styles
          .where((s) => searchFold(rules[s.id]?.name ?? styleName(s.id)).contains(needle) || searchFold(name(s.id)).contains(needle))
          .firstOrNull
          ?.id;
      if (found == null) continue;
    }
    final main = [for (final s in g.styles) if (s.count >= kMinStyleSongs) s]..sort((a, b) => b.count - a.count);
    out.add((genre: g, name: label, styles: [for (final s in main.take(3)) name(s.id)], openStyle: found));
  }
  int byName(GenreTileData a, GenreTileData b) => searchFold(a.name).compareTo(searchFold(b.name));
  return out..sort((a, b) {
    final c = sort.key == SortKey.trackCount ? a.genre.count.compareTo(b.genre.count) : byName(a, b);
    return c == 0 ? byName(a, b) : (sort.ascending ? c : -c);
  });
}

/// Library → «Generi»: the big genres as tiles (phase 273). On a wide window the chosen genre sits beside them.
class LibraryGenresScreen extends ConsumerStatefulWidget {
  const LibraryGenresScreen({super.key});

  @override
  ConsumerState<LibraryGenresScreen> createState() => _LibraryGenresScreenState();
}

class _LibraryGenresScreenState extends ConsumerState<LibraryGenresScreen> {
  static const _listPane = 360.0, _detailPane = 400.0;

  final _search = TextEditingController();
  String _text = '';
  ({String? genre, String? style})? _chosen;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// «Aggiungi cartella» only when there is no music at all.
  Widget _empty() {
    final l = context.l10n;
    final noMusic = ref.watch(trackCountProvider).value == 0;
    return EmptyState(
      icon: Icons.music_note_rounded,
      message: l.genresEmpty,
      actionLabel: noMusic ? l.addFolder : null,
      onAction: noMusic ? () => addFolderAndScan(ref) : null,
    );
  }

  List<Widget> _list(List<GenreCount> genres, ({String? genre, String? style})? selected) {
    final l = context.l10n;
    final sort = ref.watch(listSortProvider(ListScreen.genres));
    final rules = ref.watch(genreRulesProvider).value ?? const <String, GenreRule>{};
    final shown = genreTiles(l, genres, rules, sort, _text);
    final none = genres.where((g) => g.id == null).firstOrNull;
    final showNone = none != null && searchFold(l.genreNone).contains(searchFold(_text));
    final progress = ref.watch(genreSearchProgressProvider);
    void open(String? genre, String? style) => selected == null
        ? ShellNav.open<void>(context, GenreScreen(genre: genre, style: style))
        : setState(() => _chosen = (genre: genre, style: style));
    return [
      if (progress != null) SliverToBoxAdapter(child: GenreProgressCard(done: progress.done, total: progress.total)),
      SliverToBoxAdapter(
        child: SortBar(
          countLabel: [
            l.genresCount(genres.where((g) => g.id != null).length),
            l.tracksCount(genres.fold(0, (sum, g) => sum + g.count)),
          ].join(', '),
          screen: ListScreen.genres,
          sort: sort,
          onChanged: ref.read(listSortProvider(ListScreen.genres).notifier).set,
        ),
      ),
      if (shown.isEmpty && !showNone)
        SliverToBoxAdapter(
          child: NoResultsState(
            query: _text,
            onClear: () {
              _search.clear();
              setState(() => _text = '');
            },
          ),
        ),
      GenreTileGrid(
        tiles: shown,
        // One column at very large text: two would break every word.
        columns: MediaQuery.textScalerOf(context).scale(1) >= 1.8 ? 1 : 2,
        tileOf: (t) => GenreTile(
          t,
          selected: selected == null ? null : selected.genre == t.genre.id,
          onTap: () => open(t.genre.id, t.openStyle),
        ),
      ),
      if (showNone)
        SliverToBoxAdapter(
          child: ListTile(
            key: const ValueKey('genre-none'),
            selected: selected != null && selected.genre == null,
            leading: GenreSignView(bigGenreSign(null), size: CcDims.gap32, color: context.cc.textMuted),
            title: Text(l.genreNone),
            subtitle: Text(l.tracksCount(none.count)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => open(null, null),
          ),
        ),
    ];
  }

  Widget _scroll(AsyncValue<List<GenreCount>> genres, ({String? genre, String? style})? selected) => CustomScrollView(
    slivers: [
      PageSearchSliver(
        child: PageSearchBar(
          controller: _search,
          hint: context.l10n.genresSearchHint,
          onQuery: (v) => setState(() => _text = v),
        ),
      ),
      ...clipUnderPinned([
        ...sliverStates(
          value: genres,
          onRetry: () => ref.invalidate(genreListProvider),
          isEmpty: (g) => g.isEmpty,
          empty: _empty,
          data: (g) => _list(g, selected),
        ),
        SliverToBoxAdapter(child: SizedBox(height: context.dockInset)),
      ]),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final genres = ref.watch(genreListProvider);
    final wide = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    return Scaffold(
      appBar: CcAppBar(contentWidth: PageFrame.maxWidth, title: context.l10n.genresTitle),
      body: LayoutBuilder(
        builder: (context, box) {
          final list = genres.value ?? const <GenreCount>[];
          if (!wide || box.maxWidth < _listPane + _detailPane || list.isEmpty) {
            // The bar is in the grid column: so are loading, empty and error, or the header would jump.
            return list.isEmpty ? PageFrame(child: _scroll(genres, null)) : PageFrame.list(child: _scroll(genres, null));
          }
          final kept = _chosen != null && list.any((g) => g.id == _chosen!.genre);
          final selected = kept ? _chosen! : (genre: list.first.id, style: null);
          return PageFrame(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: _listPane, child: _scroll(genres, selected)),
                Expanded(
                  child: GenreScreen(key: ValueKey(selected), genre: selected.genre, style: selected.style, embedded: true),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
