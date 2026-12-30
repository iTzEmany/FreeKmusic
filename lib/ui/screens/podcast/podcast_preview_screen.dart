import 'package:material_ui/material_ui.dart';
import '../../widgets/collection_header.dart' show FavoriteButton;
import '../../widgets/page_frame.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/app_log.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/podcast_discover_providers.dart';
import '../../../providers/podcast_ops.dart';
import '../../../data/repositories/podcast_repository.dart' show EpisodeRow;
import '../../../providers/podcast_providers.dart';
import '../../../core/podcast/podcast_models.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/error_state.dart';
import '../../../core/text/format_utils.dart';
import '../../widgets/net_thumbnail.dart';
import '../../widgets/show_msg.dart';
import '../../widgets/skeleton.dart';
import 'podcast_texts.dart';
import '../../../providers/favorite_collections_providers.dart';

/// What to do with the downloads of a show the user stops following (D-470).
enum _KeepDownloads { keep, delete }

/// Stops following the podcast: episodes and bookmarks stay; with downloads it asks
/// whether to keep or delete them (D-470), without downloads it does not ask.
Future<void> unfollowPodcast(
  BuildContext context,
  WidgetRef ref,
  int podcastId,
) async {
  final l = context.l10n;
  final ops = ref.read(podcastOpsProvider);
  var keep = _KeepDownloads.keep;
  final downloaded = await ops.downloadedCount(podcastId);
  if (downloaded > 0) {
    if (!context.mounted) return;
    final choice = await showDialog<_KeepDownloads>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l10n.podcastUnfollowTitle),
        content: Text(ctx.l10n.podcastUnfollowBody(downloaded)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, _KeepDownloads.delete),
            child: Text(ctx.l10n.podcastDeleteDownloads),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, _KeepDownloads.keep),
            child: Text(ctx.l10n.podcastKeepDownloads),
          ),
        ],
      ),
    );
    if (choice == null) return;
    keep = choice;
  }
  await ops.setFollowed(podcastId, false);
  if (keep == _KeepDownloads.delete) await ops.deleteDownloads(podcastId);
  if (context.mounted) showMsg(context, l.podcastUnfollowedMsg);
}

/// A show that is not followed (D-431): its feed is read in memory, episodes play in
/// streaming (nothing is downloaded here), and «Segui» / «Segui già» is the only write
/// until the first play, which saves the show as not followed so the bookmark works.
class PodcastPreviewScreen extends ConsumerStatefulWidget {
  const PodcastPreviewScreen({super.key, required this.listing});

  final PodcastListing listing;

  @override
  ConsumerState<PodcastPreviewScreen> createState() => _PodcastPreviewScreenState();
}

class _PodcastPreviewScreenState extends ConsumerState<PodcastPreviewScreen> {
  /// A second tap on the heart while the first one saves does nothing.
  bool _favoriting = false;

  PodcastListing get listing => widget.listing;

  PodcastPreviewKey get _key => (
    feedUrl: listing.feedUrl,
    appleId: listing.appleId,
    ytmId: listing.ytmId,
  );

  Future<void> _toggleFollow(
    PodcastPreview data,
    int? followedId,
  ) async {
    final l = context.l10n;
    final ops = ref.read(podcastOpsProvider);
    if (followedId == null) {
      await ops.save(data, followed: true);
      if (mounted) showMsg(context, l.podcastFollowedMsg);
      return;
    }
    await unfollowPodcast(context, ref, followedId);
  }

  /// The heart is a fact of its own: a show not saved yet is saved without following it, so the Library has it.
  /// Everything is read up front: «Annulla» calls it again when the page may be gone.
  Future<bool> Function() _favoriteToggle(PodcastPreview data) {
    final container = ProviderScope.containerOf(context);
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    return () async {
      if (_favoriting) return false;
      _favoriting = true;
      final ops = container.read(podcastOpsProvider), toggle = container.read(toggleFavoriteCollectionProvider);
      try {
        if (await container.read(savedPodcastProvider(data.feedUrl).future) == null) await ops.save(data, followed: false);
        await toggle(favoritePodcastKind, data.feedUrl);
        return true;
      } on Object catch (e, st) {
        AppLog.w('podcast preview: heart failed', e, st);
        if (messenger.mounted) showMsgOn(messenger, l.loadFailed);
        return false;
      } finally {
        _favoriting = false;
      }
    };
  }

  Future<void> _play(
    PodcastPreview data,
    PodcastEpisodeInfo e,
  ) async {
    final ok = await ref.read(podcastOpsProvider).playEpisode(data, e.guid);
    if (!ok && mounted) {
      showMsg(context, context.l10n.podcastStreamUnavailable);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final preview = ref.watch(podcastPreviewProvider(_key));
    final podcasts = ref.watch(podcastsProvider).value ?? const [];
    final followedId = PodcastSubscriptions(podcasts).idOf(listing);
    return Scaffold(
      // On failure the show's name stays in the bar (the user knows what they opened).
      appBar: CcAppBar(
        contentWidth: PageFrame.maxWidth,
        title: preview.hasError ? listing.title : l.podcastsTitle,
      ),
      body: PageFrame(child: preview.when(
        loading: () => const Skeleton.bigRow(rows: 5),
        error: (e, _) {
          AppLog.w('podcast preview failed', e);
          final kind = e is PodcastException
              ? e.kind
              : PodcastErrorKind.network;
          return ErrorState(
            message: podcastErrorText(l, kind),
            onRetry: () => ref.invalidate(podcastPreviewProvider(_key)),
          );
        },
        data: (data) {
          final eps = data.feed.episodes;
          // A show saved before (followed or played from here): where each episode was left.
          final saved = ref.watch(savedPodcastProvider(data.feedUrl)).value;
          final saves = saved == null
              ? const <EpisodeRow>[]
              : ref.watch(podcastEpisodesProvider(saved.id)).value ?? const [];
          final byGuid = {for (final r in saves) r.episode.guid: r};
          return ListView.builder(
            padding: EdgeInsets.zero.withDock(context),
            itemCount: eps.length + 1,
            itemBuilder: (_, i) => i == 0
                ? _Header(
                    data: data,
                    following: followedId != null,
                    onToggle: () =>
                        _toggleFollow(data, followedId),
                    favorite: ref.watch(isFavoriteCollectionProvider((kind: favoritePodcastKind, key: data.feedUrl))).value ?? false,
                    onFavorite: _favoriteToggle(data),
                  )
                : _EpisodeTile(
                    episode: eps[i - 1],
                    saved: byGuid[eps[i - 1].guid],
                    onPlay: () => _play(data, eps[i - 1]),
                  ),
          );
        },
      )),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.data,
    required this.following,
    required this.onToggle,
    required this.favorite,
    required this.onFavorite,
  });

  final PodcastPreview data;
  final bool following, favorite;
  final VoidCallback onToggle;
  final Future<bool> Function() onFavorite;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final feed = data.feed;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CcDims.margin,
        CcDims.gap8,
        CcDims.margin,
        CcDims.gap8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  NetThumbnail(
                    url: feed.imageUrl,
                    width: 112,
                    height: 112,
                    icon: Icons.podcasts_rounded,
                    radius: CcDims.rGrid,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: FavoriteButton(
                      key: const ValueKey('podcast-favorite'),
                      badge: true,
                      favorite: favorite,
                      onFavorite: onFavorite,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: CcDims.gap16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(feed.title, style: theme.titleLarge),
                    if (feed.author != null)
                      Text(
                        feed.author!,
                        style: theme.bodySmall?.copyWith(color: cc.textMuted),
                      ),
                    const SizedBox(height: CcDims.gap8),
                    Wrap(
                      spacing: CcDims.gap8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Semantics(
                          button: true,
                          label: following
                              ? l.podcastUnfollowLabel(feed.title)
                              : l.podcastFollowLabel(feed.title),
                          excludeSemantics: true,
                          onTap: onToggle,
                          child: following
                              ? OutlinedButton.icon(
                                  key: const ValueKey('follow'),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 48),
                                  ),
                                  onPressed: onToggle,
                                  icon: const Icon(Icons.check_rounded),
                                  label: Text(l.podcastFollowing),
                                )
                              : FilledButton.icon(
                                  key: const ValueKey('follow'),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 48),
                                  ),
                                  onPressed: onToggle,
                                  icon: const Icon(Icons.add_rounded),
                                  label: Text(l.podcastFollow),
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (feed.description != null && feed.description!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: CcDims.gap8),
              child: Text(
                feed.description!,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: theme.bodyMedium?.copyWith(color: cc.textMuted),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: CcDims.gap8),
            child: Text(
              following ? l.podcastPreviewFollowed : l.podcastPreviewNote,
              style: theme.bodySmall?.copyWith(color: cc.textMuted),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: CcDims.gap16),
            child: Text(
              l.podcastEpisodesCount(feed.episodes.length),
              style: theme.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _EpisodeTile extends StatelessWidget {
  const _EpisodeTile({required this.episode, required this.onPlay, this.saved});

  final PodcastEpisodeInfo episode;

  /// The saved copy of the episode, with its bookmark and heard mark.
  final EpisodeRow? saved;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();
    final date = episode.publishedAt == null
        ? null
        : DateFormat.yMMMd(locale).format(episode.publishedAt!);
    final resume = saved?.track?.resumePositionMs;
    final state = saved == null
        ? null
        : saved!.episode.played
        ? l.podcastStateHeard
        : resume != null
        ? l.resumeFrom(formatDuration(resume))
        : null;
    final meta = [
      ?date,
      if (episode.duration != null)
        formatDuration(episode.duration!.inMilliseconds),
      ?state,
    ].join(', ');
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.only(left: CcDims.margin, right: CcDims.gap4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    episode.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.bodyLarge,
                  ),
                  if (meta.isNotEmpty)
                    Text(
                      meta,
                      maxLines: 1,
                      style: theme.bodySmall?.copyWith(color: cc.textMuted),
                    ),
                ],
              ),
            ),
            IconButton(
              key: ValueKey('play-${episode.guid}'),
              tooltip: l.podcastPlayStream(episode.title),
              icon: const Icon(Icons.play_circle_rounded),
              onPressed: onPlay,
            ),
          ],
        ),
      ),
    );
  }
}
