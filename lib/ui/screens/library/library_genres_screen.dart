import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text_utils.dart';
import '../../../data/repositories/library_queries.dart' show GenreSummary;
import '../../../data/sort_spec.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/folder_actions.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/list_sort_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/sort_bar.dart';
import '../search/genre_screen.dart';

/// The genres by name or number of tracks; ties by name.
List<GenreSummary> sortGenres(List<GenreSummary> genres, SortSpec sort) {
  int name(GenreSummary a, GenreSummary b) => searchFold(a.name).compareTo(searchFold(b.name));
  return [...genres]..sort((a, b) {
    final c = sort.key == SortKey.trackCount ? a.trackCount.compareTo(b.trackCount) : name(a, b);
    return c == 0 ? name(a, b) : (sort.ascending ? c : -c);
  });
}

/// Library → «Generi»: the genres of the local library, searched and sorted (D-593).
class LibraryGenresScreen extends ConsumerStatefulWidget {
  const LibraryGenresScreen({super.key});

  @override
  ConsumerState<LibraryGenresScreen> createState() => _LibraryGenresScreenState();
}

class _LibraryGenresScreenState extends ConsumerState<LibraryGenresScreen> {
  final _search = TextEditingController();
  String _text = '';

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

  List<Widget> _list(List<GenreSummary> genres) {
    final l = context.l10n;
    final sort = ref.watch(listSortProvider(ListScreen.genres));
    final shown = sortGenres(filterByText(genres, _text, (GenreSummary g) => [g.name]), sort);
    return [
      SliverToBoxAdapter(
        child: SortBar(
          countLabel: l.genresCount(shown.length),
          screen: ListScreen.genres,
          sort: sort,
          onChanged: ref.read(listSortProvider(ListScreen.genres).notifier).set,
        ),
      ),
      if (shown.isEmpty)
        SliverToBoxAdapter(
          child: NoResultsState(
            query: _text,
            onClear: () {
              _search.clear();
              setState(() => _text = '');
            },
          ),
        ),
      SliverList.builder(
        itemCount: shown.length,
        itemBuilder: (_, i) {
          final g = shown[i];
          return ListTile(
            key: ValueKey('genre-${g.name}'),
            leading: CoverImage(coverKey: g.coverKey, size: CcDims.rowCover, radius: CcDims.rGrid),
            title: Text(g.name, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(l.tracksCount(g.trackCount)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => ShellNav.open<void>(context, GenreScreen(genre: g.name)),
          );
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final genres = ref.watch(genresProvider);
    return Scaffold(
      appBar: CcAppBar(title: l.genresTitle),
      body: PageFrame.list(
        child: CustomScrollView(
          slivers: [
            PageSearchSliver(
              child: PageSearchBar(controller: _search, name: l.genresTitle, onQuery: (v) => setState(() => _text = v)),
            ),
            ...sliverStates(
              value: genres,
              onRetry: () => ref.invalidate(genresProvider),
              isEmpty: (g) => g.isEmpty,
              empty: _empty,
              data: _list,
            ),
            SliverToBoxAdapter(child: SizedBox(height: context.dockInset)),
          ],
        ),
      ),
    );
  }
}
