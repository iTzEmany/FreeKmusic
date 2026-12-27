import '../../widgets/cc_sheet.dart';
import '../../../providers/podcast_ops.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../data/db/app_database.dart';
import '../../../data/repositories/podcast_repository.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/episode_selection_providers.dart';
import '../../../providers/favorite_collections_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../providers/podcast_providers.dart';
import '../../../providers/visible_episodes_provider.dart';
import '../../../core/podcast/podcast_models.dart';
import '../../theme/tokens.dart';
import '../../widgets/collection_header.dart';
import '../../widgets/confirm.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/speed_button.dart';
import 'podcast_preview_screen.dart' show unfollowPodcast;
import 'podcast_texts.dart';
import '../../widgets/show_msg.dart';
import '../../../core/app_log.dart';
import '../../widgets/action_catalog.dart';
import 'episode_selection_bar.dart';
import 'podcast_episode_finder.dart';
import 'podcast_episode_tile.dart';
import '../../theme/app_theme.dart' show rowExtentOf;

/// The most episodes a tap queues (the tapped one and the next ones shown): a long feed would else make a
/// streaming row for each of its episodes on every tap.
const kPodcastQueueMax = 200;

/// One podcast: its header, and its episodes (newest first) with what each one
/// is doing. Opening it refreshes the feed only if it is older than 6 hours.
class PodcastDetailScreen extends ConsumerStatefulWidget {
  const PodcastDetailScreen({super.key, required this.podcastId});

  final int podcastId;

  @override
  ConsumerState<PodcastDetailScreen> createState() =>
      _PodcastDetailScreenState();
}

class _PodcastDetailScreenState extends ConsumerState<PodcastDetailScreen> {
  bool _refreshing = false;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _refresh(onlyIfStale: true));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh({bool onlyIfStale = false}) async {
    if (_refreshing) return;
    final ops = ref.read(podcastOpsProvider);
    setState(() => _refreshing = true);
    try {
      final added = await ops.refresh(
        widget.podcastId,
        onlyIfStale: onlyIfStale,
      );
      if (added != null && mounted && !onlyIfStale) {
        showMsg(context, context.l10n.podcastRefreshed(added));
      }
    } on PodcastException catch (e) {
      AppLog.w('podcast refresh failed', e);
      if (mounted) {
        showMsg(
          context,
          podcastFailureText(context, context.l10n, e.kind, e.yt),
        );
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _follow(int podcastId) async {
    final l = context.l10n;
    try {
      await ref.read(podcastOpsProvider).setFollowed(podcastId, true);
      if (mounted) showMsg(context, l.podcastFollowedMsg);
    } on Object catch (e, st) {
      AppLog.w('podcast follow failed', e, st);
      if (mounted) showMsg(context, l.loadFailed);
    }
  }

  /// The episodes as shown (search, filters, order), from the tapped one on (D-788). Not downloaded ones stream,
  /// and the place is kept like for a file.
  Future<void> _play(
    List<EpisodeRow> visible,
    EpisodeRow tapped,
    String podcastTitle,
  ) async {
    final from = visible.indexWhere((r) => r.episode.id == tapped.episode.id);
    if (from < 0) return;
    final playable = ref.read(playableEpisodesProvider);
    final first = (await playable([tapped.episode.id])).firstOrNull;
    if (first == null) {
      if (mounted) showMsg(context, context.l10n.podcastStreamUnavailable);
      return;
    }
    final rest = await playable([
      for (final r in visible.skip(from + 1).take(kPodcastQueueMax - 1))
        r.episode.id,
    ]);
    if (!mounted) return;
    await ref
        .read(playerControllerProvider)
        .playFromList(
          [first, ...rest],
          0,
          context: PlayContext(PlayContextKind.podcast, podcastTitle),
        );
  }

  Future<void> _unsubscribe(Podcast p, int downloadedCount) async {
    final l = context.l10n;
    final ok = await showConfirm(
      context,
      title: l.podcastUnsubscribeTitle,
      body: l.podcastUnsubscribeBody(downloadedCount),
      confirmLabel: l.podcastUnsubscribe,
      destructive: true,
    );
    if (!ok) return;
    await ref.read(podcastOpsProvider).unsubscribe(p.id);
    if (mounted) Navigator.of(context).maybePop();
  }

  Future<void> _openMenu(Podcast podcast, int downloadedCount) async {
    final l = context.l10n;
    final v = await showCcActionSheet<_PodcastAction>(
      context: context,
      title: podcast.title,
      groups: [
        [
          if (podcast.followed) CcAction(
            icon: Icons.bookmark_remove_outlined,
            label: l.podcastUnfollowLabel(podcast.title),
            value: _PodcastAction.unfollow,
          ),
          CcAction(
            icon: Icons.delete_outline_rounded,
            label: l.podcastUnsubscribe,
            value: _PodcastAction.unsubscribe,
            destructive: true,
          ),
        ],
      ],
    );
    if (v == _PodcastAction.unfollow && mounted) {
      await unfollowPodcast(context, ref, podcast.id);
    }
    if (v == _PodcastAction.unsubscribe) {
      _unsubscribe(podcast, downloadedCount);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final podcast = ref.watch(podcastProvider(widget.podcastId)).value;
    final rows =
        ref.watch(podcastEpisodesProvider(widget.podcastId)).value ??
        const <EpisodeRow>[];
    final running = {
      for (final d in ref.watch(podcastDownloadsProvider)) d.episodeId: d,
    };
    if (podcast == null) return const Scaffold();
    final visible =
        ref.watch(visibleEpisodesProvider(widget.podcastId)).value ?? rows;
    final view = ref.watch(episodeViewProvider(widget.podcastId));
    final newestFirst = ref.watch(newestFirstProvider(podcast.feedUrl));
    final selection = ref.watch(episodeSelectionProvider(widget.podcastId));
    final selector = ref.read(
      episodeSelectionProvider(widget.podcastId).notifier,
    );
    // A search or filter that hides a picked episode drops it from the selection.
    ref.listen(visibleEpisodesProvider(widget.podcastId), (_, next) {
      final v = next.value;
      if (v != null) {
        selector.retainWhere({for (final r in v) EpisodeId(r.episode.id)});
      }
    });
    final downloadedCount = rows.where((r) => r.downloaded).length;
    final checked = podcast.lastCheckedAt;
    final when = checked == null
        ? l.podcastNeverChecked
        : l.podcastLastChecked(
            DateFormat.yMMMd(Localizations.localeOf(context).toString())
                .add_Hm()
                .format(DateTime.fromMillisecondsSinceEpoch(checked)),
          );
    return PopScope(
      canPop: !selection.active,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) selector.clear();
      },
      child: CollectionScaffold(
        title: podcast.title,
        name: podcast.title,
        // The heart is the badge on the cover, like the «+» of an album.
        cover: (size) => Stack(
          children: [
            CoverImage(coverKey: podcast.coverKey, size: size, radius: CcDims.rGrid),
            Positioned(
              right: 0,
              bottom: 0,
              child: FavoriteButton(
                badge: true,
                favorite: ref.watch(isFavoriteCollectionProvider((kind: favoritePodcastKind, key: podcast.feedUrl))).value ?? false,
                onFavorite: () async {
                  await ref.read(toggleFavoriteCollectionProvider)(favoritePodcastKind, podcast.feedUrl);
                  return true;
                },
              ),
            ),
          ],
        ),
        subtitle: podcast.author == null ? null : Text(podcast.author!),
        meta: when,
        menu: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SpeedButton(minTarget: 48),
            IconButton(
              key: const ValueKey('podcast-menu'),
              tooltip: l.moreActions,
              icon: Icon(CatalogAction.more.icon),
              onPressed: () => _openMenu(podcast, downloadedCount),
            ),
          ],
        ),
        barActions: [
          if (_refreshing)
            const Padding(
              padding: EdgeInsets.all(CcDims.gap14),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              key: const ValueKey('refresh'),
              tooltip: l.podcastRefresh,
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _refresh,
            ),
        ],
        selectionBar: selection.active
            ? EpisodeSelectionBar(podcastId: widget.podcastId, rows: visible)
            : null,
        slivers: [
          // A hearted show opens from the Library without being followed (270.13).
          if (!podcast.followed)
            SliverToBoxAdapter(child: _FollowBar(title: podcast.title, onFollow: () => _follow(podcast.id))),
          SliverToBoxAdapter(child: AutoDelete(podcast: podcast)),
          if (rows.isNotEmpty)
            SliverToBoxAdapter(
              child: EpisodeFinder(
                controller: _search,
                view: view,
                newestFirst: newestFirst,
                shown: visible.length,
                onView: (f) => ref
                    .read(episodeViewProvider(widget.podcastId).notifier)
                    .set(f),
                onOrder: (n) => ref
                    .read(episodeViewProvider(widget.podcastId).notifier)
                    .setNewestFirst(n),
              ),
            ),
          if (rows.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.podcasts_rounded,
                message: l.podcastNoEpisodes,
              ),
            )
          else if (visible.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.search_off_rounded,
                message: l.noResults,
              ),
            )
          else
            SliverFixedExtentList.builder(
              itemExtent: rowExtentOf(context, 84),
              itemCount: visible.length,
              itemBuilder: (_, i) => EpisodeTile(
                row: visible[i],
                podcast: podcast,
                visibleIds: [for (final r in visible) EpisodeId(r.episode.id)],
                download: running[visible[i].episode.id],
                onPlay: () => _play(visible, visible[i], podcast.title),
              ),
            ),
        ],
      ),
    );
  }
}

class _FollowBar extends StatelessWidget {
  const _FollowBar({required this.title, required this.onFollow});

  final String title;
  final VoidCallback onFollow;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap8),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          button: true,
          label: l.podcastFollowLabel(title),
          excludeSemantics: true,
          onTap: onFollow,
          child: FilledButton.icon(
            key: const ValueKey('follow'),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: onFollow,
            icon: const Icon(Icons.add_rounded),
            label: Text(l.podcastFollow),
          ),
        ),
      ),
    );
  }
}

enum _PodcastAction { unfollow, unsubscribe }
