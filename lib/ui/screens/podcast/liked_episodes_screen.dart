import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/text/format_utils.dart';
import '../../../core/text_utils.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/podcast_repository.dart';
import '../../../data/sort_spec.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/list_sort_providers.dart';
import '../../../providers/nav_providers.dart' show SearchSection;
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../providers/podcast_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/clip_under_pinned.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/favorite_actions.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/sort_bar.dart';
import '../../widgets/track_actions.dart';

/// The menu of an episode still known (`showEpisodeActions`, passed in: its file opens this page).
typedef EpisodeMenu =
    Future<void> Function(BuildContext context, WidgetRef ref, EpisodeRow row, Podcast podcast, {Offset? at});

/// The name of the page's route: «Apri» does not stack a second one.
const kLikedEpisodesRoute = 'liked-episodes';

List<LikedEpisode> sortLiked(List<LikedEpisode> rows, SortSpec sort) {
  Comparable<dynamic> value(LikedEpisode e) => switch (sort.key) {
    SortKey.title => searchFold(e.title),
    SortKey.album => searchFold(e.podcastTitle),
    SortKey.published => e.episode?.publishedAt ?? 0,
    SortKey.duration => e.episode?.durationMs ?? e.track.durationMs,
    _ => e.track.favoritedAt ?? 0,
  } as Comparable<dynamic>;
  // One key per row, not per comparison: folding titles is slow with thousands of hearts.
  final keys = {for (final e in rows) e: value(e)};
  return [...rows]..sort((a, b) {
    final c = keys[a]!.compareTo(keys[b]);
    return c == 0 ? b.track.id.compareTo(a.track.id) : (sort.ascending ? c : -c);
  });
}

/// «Episodi che mi piacciono»: of followed, unfollowed and removed podcasts alike.
class LikedEpisodesScreen extends ConsumerStatefulWidget {
  const LikedEpisodesScreen({super.key, required this.onMenu});

  final EpisodeMenu onMenu;

  @override
  ConsumerState<LikedEpisodesScreen> createState() => _LikedEpisodesScreenState();
}

class _LikedEpisodesScreenState extends ConsumerState<LikedEpisodesScreen> {
  final _search = TextEditingController();
  String _text = '';
  ({List<LikedEpisode> rows, SortSpec sort, List<LikedEpisode> sorted})? _memo;

  List<LikedEpisode> _sorted(List<LikedEpisode> rows, SortSpec sort) {
    final m = _memo;
    if (m != null && identical(m.rows, rows) && m.sort == sort) return m.sorted;
    final sorted = sortLiked(rows, sort);
    _memo = (rows: rows, sort: sort, sorted: sorted);
    return sorted;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _play(List<LikedEpisode> shown, LikedEpisode tapped) async {
    final playable = [for (final e in shown) if (!e.missing) e.track];
    await ref
        .read(playerControllerProvider)
        .playFromList(
          playable,
          playable.indexWhere((t) => t.id == tapped.track.id),
          context: PlayContext(PlayContextKind.podcast, tapped.podcastTitle),
        );
  }

  void _menu(LikedEpisode e, Offset? at) {
    final episode = e.episode, podcast = e.podcast;
    if (episode != null && podcast != null) {
      widget.onMenu(context, ref, EpisodeRow(episode, e.track), podcast, at: at);
    } else {
      // The podcast was removed: only the track is left.
      showTrackActions(context, e.track, at: at);
    }
  }

  List<Widget> _list(List<LikedEpisode> rows) {
    final l = context.l10n;
    final sort = ref.watch(listSortProvider(ListScreen.likedEpisodes));
    final shown = filterByText(_sorted(rows, sort), _text, (LikedEpisode e) => [e.title, e.podcastTitle]);
    return [
      SliverToBoxAdapter(
        child: SortBar(
          countLabel: l.podcastEpisodesCount(shown.length),
          screen: ListScreen.likedEpisodes,
          sort: sort,
          onChanged: ref.read(listSortProvider(ListScreen.likedEpisodes).notifier).set,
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
        itemBuilder: (_, i) => _LikedRow(
          episode: shown[i],
          onPlay: () => _play(shown, shown[i]),
          onMenu: (at) => _menu(shown[i], at),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final liked = ref.watch(likedEpisodesProvider);
    return Scaffold(
      appBar: CcAppBar(contentWidth: CcDims.listWidth, title: l.podcastLikedTitle),
      body: PageFrame.list(
        child: CustomScrollView(
          slivers: [
            if (liked.value?.isNotEmpty ?? false)
              PageSearchSliver(
                child: PageSearchBar(
                  controller: _search,
                  hint: l.podcastEpisodeSearchHint,
                  onQuery: (v) => setState(() => _text = v),
                ),
              ),
            ...clipUnderPinned([
              ...sliverStates(
                value: liked,
                onRetry: () => ref.invalidate(likedEpisodesProvider),
                isEmpty: (rows) => rows.isEmpty,
                empty: () => EmptyState(
                  icon: Icons.favorite_border_rounded,
                  message: l.podcastLikedEmpty,
                  help: l.podcastLikedEmptyHelp,
                  actionLabel: l.podcastSearchLens,
                  onAction: () => ShellNav.showSearch(context, ref, section: SearchSection.podcast),
                ),
                data: _list,
              ),
              SliverToBoxAdapter(child: SizedBox(height: context.dockInset)),
            ]),
          ],
        ),
      ),
    );
  }
}

class _LikedRow extends ConsumerWidget {
  const _LikedRow({required this.episode, required this.onPlay, required this.onMenu});

  final LikedEpisode episode;
  final VoidCallback onPlay;
  final void Function(Offset? at) onMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final e = episode.episode, podcast = episode.podcast;
    final duration = e?.durationMs ?? episode.track.durationMs;
    final facts = [
      podcast == null || !podcast.followed ? l.podcastNotFollowed : podcast.title,
      if (e?.publishedAt != null)
        DateFormat.MMMd(Localizations.localeOf(context).toString())
            .format(DateTime.fromMillisecondsSinceEpoch(e!.publishedAt!)),
      if (duration > 0) formatDuration(duration),
      if (episode.missing) l.memoryUnavailable,
    ].join(', ');
    return GestureDetector(
      onSecondaryTapDown: (d) => onMenu(d.globalPosition),
      child: ListTile(
        key: ValueKey('liked-${episode.track.id}'),
        leading: CoverImage(
          coverKey: podcast?.coverKey ?? episode.track.coverKey,
          size: CcDims.rowCover,
          radius: CcDims.rowCoverRadius,
        ),
        title: Text(
          episode.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: episode.missing ? TextStyle(color: cc.textMuted) : null,
        ),
        subtitle: Text(facts, style: TextStyle(color: cc.textMuted)),
        trailing: IconButton(
          tooltip: l.bulkRemoveFromFavorites,
          icon: Icon(Icons.favorite_rounded, color: cc.accentText),
          onPressed: () => toggleFavorite(context, ref, episode.track),
        ),
        onTap: episode.missing ? null : onPlay,
        onLongPress: () => onMenu(null),
      ),
    );
  }
}
