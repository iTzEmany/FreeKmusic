import 'package:codecore/data/repositories/track_trim.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
import '../../widgets/async_body.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/section_header.dart';
import '../../widgets/sort_bar.dart';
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

/// The saved tracks of one genre, searched and sorted; the online suggestions
/// only with Casuale+ on, under them (D-1130).
class GenreScreen extends ConsumerStatefulWidget {
  const GenreScreen({super.key, required this.genre});

  final String genre;

  @override
  ConsumerState<GenreScreen> createState() => _GenreScreenState();
}

class _GenreScreenState extends ConsumerState<GenreScreen> {
  final _search = TextEditingController();
  String _text = '';
  // A new order is a new read: keep the list until it arrives.
  AsyncValue<List<Track>>? _prev, _prevFound;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// No list to show: loading, failed or no track.
  Widget _noList(AsyncValue<List<Track>> value) {
    final l = context.l10n;
    return Scaffold(
      appBar: CcAppBar(title: widget.genre),
      body: PageFrame.list(
        child: AsyncBody(
          value: value,
          onRetry: () => ref.invalidate(genreTracksProvider(widget.genre)),
          isEmpty: (t) => t.isEmpty,
          empty: EmptyState(
            icon: Icons.music_note_rounded,
            message: l.genreEmpty,
            actionLabel: l.back,
            onAction: () => Navigator.of(context).maybePop(),
          ),
          data: (_) => const SizedBox.shrink(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final genre = widget.genre;
    final value = keepWhileLoading(ref.watch(genreTracksProvider(genre)), _prev);
    _prev = value.hasError ? null : value;
    final tracks = value.value;
    if (tracks == null || tracks.isEmpty) return _noList(value);
    final shuffleIds = [for (final t in tracks) t.id];
    final shuffleKey = GenreShuffleKey(genre);
    // Off (or the build without YouTube): the mix is never read, so nothing is asked to the network.
    final plus = kEnableYoutube && ref.watch(listShuffleProvider(shuffleKey)) == ShuffleMode.plus;
    final answer = plus ? ref.watch(genreMixProvider(genre)).value : null;
    final mix = answer ?? GenreMixState.none;
    // Ended with nothing and no reason to tell: said, the page had promised suggestions.
    final nothingFound = answer != null && answer.off == null && answer.incoming == 0 && answer.suggested.isEmpty;
    final searching = _text.isNotEmpty;
    final found = searching
        ? keepWhileLoading(ref.watch(genreSearchProvider((genre: genre, text: _text))), _prevFound)
        : null;
    _prevFound = found;
    final shown = found?.value ?? tracks;
    final arrived = <MixRow<Track>>[
      for (final s in mix.suggested) (track: null, suggestion: s),
      for (var i = 0; i < mix.incoming; i++) (track: null, suggestion: null),
    ];
    // Hidden while searching, but still part of what Play queues.
    final suggestions = searching ? const <MixRow<Track>>[] : arrived;
    List<MixItem> itemsOf(List<Track> list, List<MixRow<Track>> more) =>
        mixItemsOf([for (final t in list) (track: t, suggestion: null), ...more]).items;
    final ctrl = ref.read(playerControllerProvider);
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final ctx = PlayContext(PlayContextKind.playlist, genre);
    final key = SelectionKey.genreOf(genre);
    final selection = RowSelection(
      listKey: key,
      visibleIds: [for (final t in shown) t.id],
    );
    final rowItems = itemsOf(shown, suggestions);
    return SelectionScope(
      listKey: key,
      visibleIds: selection.visibleIds,
      child: CollectionScaffold(
        selectionBar: SelectionBarSlot(listKey: key, tracks: shown),
        title: genre,
        name: genre,
        meta: collectionMeta(
          l,
          tracks: tracks.length,
          durationMs: tracks.fold<int>(0, (sum, t) => sum + playedDurationMs(t)),
        ),
        downloadTracks: tracks,
        // The whole genre, plus the suggested songs that have arrived: the search only narrows the rows.
        onPlay: () => ctrl.playMixed(itemsOf(tracks, arrived), context: ctx, listKey: shuffleKey),
        shuffleIds: shuffleIds,
        shuffleKey: shuffleKey,
        slivers: [
          PageSearchSliver(
            child: PageSearchBar(controller: _search, name: genre, onQuery: (v) => setState(() => _text = v)),
          ),
          SliverToBoxAdapter(
            child: SortBar(
              countLabel: l.tracksCount(shown.length),
              screen: ListScreen.genre,
              sort: ref.watch(listSortProvider(ListScreen.genre)),
              onChanged: ref.read(listSortProvider(ListScreen.genre).notifier).set,
            ),
          ),
          // Always there: a sliver that comes and goes would remount the rows below.
          SliverToBoxAdapter(child: plus && !searching && mix.off == null && !nothingFound ? const _MixOnNotice() : const SizedBox.shrink()),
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
          if (!searching && nothingFound) _mixNote(context, l.genreMixNone),
          if (!searching && (suggestions.isNotEmpty || mix.off != null)) ...[
            if (suggestions.isNotEmpty)
              SliverToBoxAdapter(
                child: SectionHeader(
                  l.genreSuggestedTitle,
                  count: mix.suggested.isEmpty ? null : '${mix.suggested.length}',
                ),
              ),
            ...mixSlivers(
              context,
              rows: suggestions,
              mix: mix,
              compact: compact,
              trackRow: (_, _) => const SizedBox.shrink(), // no library row here
            ),
          ],
        ],
      ),
    );
  }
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
