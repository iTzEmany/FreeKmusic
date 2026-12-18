import 'package:codecore/data/repositories/track_trim.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/selection_providers.dart';
import '../../../providers/shuffle_plus_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../providers/list_shuffle_providers.dart' show listKeyOf;
import '../../../providers/library_add_providers.dart';
import '../../../providers/track_state_providers.dart';
import '../../../providers/youtube_providers.dart';
import '../../../core/online/yt_types.dart';
import '../../../services/shuffle_plus/genre_mix.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/track_actions.dart' show downloadOnline, showOnlineActions;
import '../online/online_song_row.dart';
import '../../widgets/collection_header.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/selection_bar.dart';
import '../../widgets/track_row.dart';
import '../../widgets/track_row_selection.dart';
import '../library/album_detail_screen.dart' show collectionMeta;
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
    if (mix.off != null)
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap8),
          child: Text(
            mixOffText(l, mix.off!),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.cc.textMuted),
          ),
        ),
      ),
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

/// Tracks of one genre, with an online suggestion every second one (D-356).
class GenreScreen extends ConsumerWidget {
  const GenreScreen({super.key, required this.genre});

  final String genre;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final tracks =
        ref.watch(genreTracksProvider(genre)).value ?? const <Track>[];
    final mix = ref.watch(genreMixProvider(genre)).value ?? GenreMixState.none;
    final rows = interleave(tracks, mix);
    final (:items, :itemAt) = mixItemsOf(rows);
    final ctrl = ref.read(playerControllerProvider);
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final ctx = PlayContext(PlayContextKind.playlist, genre);
    final key = SelectionKey.genreOf(genre);
    final shuffleIds = [for (final i in items) ?i.track?.id];
    final shuffleKey = listKeyOf(shuffleIds);
    final selection = RowSelection(
      listKey: key,
      visibleIds: [for (final t in tracks) t.id],
    );
    if (tracks.isEmpty) {
      return Scaffold(
        appBar: CcAppBar(title: genre),
        body: EmptyState(icon: Icons.music_note_rounded, message: l.noResults),
      );
    }
    return SelectionScope(
      listKey: key,
      visibleIds: selection.visibleIds,
      child: CollectionScaffold(
        selectionBar: SelectionBarSlot(listKey: key, tracks: tracks),
        title: genre,
        name: genre,
        meta: collectionMeta(
          l,
          tracks: tracks.length,
          durationMs: tracks.fold<int>(0, (sum, t) => sum + playedDurationMs(t)),
        ),
        downloadTracks: tracks,
        // The list as shown: the suggested songs that have arrived, in place.
        onPlay: () => ctrl.playMixed(items, context: ctx, listKey: shuffleKey),
        // The ids of the list ▶ plays: the songs shown (a suggested one has no id yet).
        shuffleIds: shuffleIds,
        shuffleKey: shuffleKey,
        // Suggested songs in the list: Shuffle+ would go off anyway (R-18).
        shufflePlus: !items.any((i) => i.online != null),
        slivers: [
          ...mixSlivers(
            context,
            rows: rows,
            mix: mix,
            compact: compact,
            trackRow: (t, i) => LiveTrackRow(
              track: t,
              compact: compact,
              selection: selection,
              onTap: () => ctrl.playMixed(
                items,
                index: itemAt[i],
                context: ctx,
                listKey: shuffleKey,
              ),
            ),
          ),
        ],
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
    final inLibrary = ref.watch(trackStateProvider(result.indexKey)) != TrackState.online;
    final item = ref.watch(
      downloadsProvider.select(
        (d) => d.where((x) => x.result.id == result.id).lastOrNull,
      ),
    );
    return OnlineSongRow(
      result: result,
      inLibrary: inLibrary,
      item: item,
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
      onDownload: () => downloadOnline(context, inLibrary: false, start: () => ref.read(libraryAdderProvider).add(result)),
    );
  }
}
