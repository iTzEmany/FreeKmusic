import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../data/repositories/library_queries.dart';
import '../../../data/repositories/track_trim.dart';
import '../../../data/sort_spec.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/list_sort_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../providers/selection_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/selection_bar.dart';
import '../../widgets/sort_bar.dart';
import '../../widgets/track_row.dart';
import '../../widgets/track_row_selection.dart';
import '../../widgets/track_table.dart';
import '../playlists/playlist_order.dart';
import 'album_detail_screen.dart' show collectionMeta;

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
        appBar: SelectableAppBar(listKey: key, tracks: shown, normal: CcAppBar(title: l.allTracks)),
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
