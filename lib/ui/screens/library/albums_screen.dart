import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/library_entries.dart';
import '../../../data/settings/list_sorts.dart';
import '../../../data/sort_spec.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/list_sort_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/page_frame.dart';
import 'album_detail_screen.dart';
import 'artist_screen.dart';
import 'library_grid.dart';
import 'library_list.dart';
import 'library_toolbar.dart';

// shortcut: a thin screen on the old list and grid; task 263.4 replaces it with the common list screen
// (search field, filters, empty state).
class AlbumsScreen extends StatelessWidget {
  const AlbumsScreen({super.key});

  @override
  Widget build(BuildContext context) => const LibraryKindScreen(LibraryKind.album);
}

/// The albums or the artists, as a list or a grid.
class LibraryKindScreen extends ConsumerWidget {
  const LibraryKindScreen(this.kind, {super.key});

  final LibraryKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final (savedGrid, density) = ref.watch(
      settingsProvider.select((s) => (s.libraryGrid, s.libraryDensity)),
    );
    final grid = savedGrid ?? MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    final screen = libraryScreenOf(kind);
    final sort = ref.watch(listSortProvider(screen));
    void settings({bool? grid, int? density}) => ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(libraryGrid: grid, libraryDensity: density));
    void open(LibraryEntry e) => ShellNav.open<void>(context, switch (e) {
      AlbumEntry(:final album) => AlbumDetailScreen(album: album),
      ArtistEntry(:final artist) => ArtistDetailScreen(artist: artist),
      _ => throw StateError('not an album nor an artist'),
    });
    return Scaffold(
      appBar: CcAppBar(title: kind == LibraryKind.album ? l.albums : l.artists),
      body: PageFrame(
        child: AsyncBody(
          value: ref.watch(libraryEntriesProvider((kind, sort.key, sort.ascending))),
          onRetry: () => ref.invalidate(kind == LibraryKind.album ? filteredAlbumsProvider : filteredArtistsProvider),
          data: (entries) {
            final header = LibraryToolbar(
              countLabel: kind == LibraryKind.album
                  ? l.albumsCount(entries.length)
                  : l.artistsCount(entries.length),
              kind: kind,
              sort: sort,
              grid: grid,
              density: density,
              onDensity: (d) => settings(density: d),
              onSort: ref.read(listSortProvider(screen).notifier).set,
              onToggleGrid: () => settings(grid: !grid),
            );
            return grid
                ? LibraryGrid(header: header, topInset: 0, entries: entries, onOpen: open, onMenu: (_, _) {}, density: density)
                : LibraryList(
                    header: header,
                    topInset: 0,
                    entries: entries,
                    onOpen: open,
                    onMenu: (_, _) {},
                    showLetters: sort.key == SortKey.title,
                  );
          },
        ),
      ),
    );
  }
}
