import '../../widgets/cc_sheet.dart';
import '../../../providers/podcast_ops.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../data/db/app_database.dart';
import '../../../data/repositories/podcast_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../core/platform.dart';
import '../../../providers/episode_selection_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/podcast_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/visible_episodes_provider.dart';
import '../../../services/podcast/podcast_models.dart';
import '../../theme/tokens.dart';
import '../../widgets/collection_header.dart';
import '../../widgets/confirm.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/format_utils.dart';
import '../../widgets/segmented_blocks.dart';
import '../../widgets/speed_button.dart';
import 'podcast_preview_screen.dart' show unfollowPodcast;
import 'podcast_texts.dart';
import '../../widgets/show_msg.dart';
import '../../../core/app_log.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/track_row_selection.dart';
import 'episode_actions.dart';
import 'episode_selection_bar.dart';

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
    final newestFirst =
        ref.watch(
          settingsProvider.select(
            (s) => s.podcastEpisodeOrder[podcast.feedUrl],
          ),
        ) !=
        'oldest';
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
        cover: (size) => CoverImage(
          coverKey: podcast.coverKey,
          size: size,
          radius: CcDims.rGrid,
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
              onPressed: () async {
                final v = await showCcActionSheet<_PodcastAction>(
                  context: context,
                  title: podcast.title,
                  groups: [
                    [
                      CcAction(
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
                if (v == _PodcastAction.unfollow && context.mounted) {
                  await unfollowPodcast(context, ref, podcast.id);
                }
                if (v == _PodcastAction.unsubscribe) {
                  _unsubscribe(podcast, downloadedCount);
                }
              },
            ),
          ],
        ),
        barActions: [
          if (_refreshing)
            const Padding(
              padding: EdgeInsets.all(14),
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
          SliverToBoxAdapter(child: _AutoDelete(podcast: podcast)),
          if (rows.isNotEmpty)
            SliverToBoxAdapter(
              child: _EpisodeFinder(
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
              itemExtent: 84,
              itemCount: visible.length,
              itemBuilder: (_, i) => _EpisodeTile(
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

/// The auto-delete choice of one podcast.
class _AutoDelete extends ConsumerWidget {
  const _AutoDelete({required this.podcast});

  final Podcast podcast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final days = const [1, 7, 30].contains(podcast.autoDeleteDays)
        ? podcast.autoDeleteDays
        : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CcDims.margin,
        0,
        CcDims.margin,
        CcDims.gap8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.podcastAutoDelete,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          SegmentedBlocks<int?>(
            key: const ValueKey('auto-delete'),
            selected: days,
            onChanged: (d) =>
                ref.read(podcastOpsProvider).setAutoDeleteDays(podcast.id, d),
            items: [
              BlockItem(
                value: null,
                icon: Icons.block_rounded,
                label: l.podcastAutoDeleteNever,
              ),
              for (final d in const [1, 7, 30])
                BlockItem(
                  value: d,
                  icon: Icons.auto_delete_outlined,
                  label: l.podcastAutoDeleteAfter(d),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Search, the three filters and the order of the episodes (D-788).
class _EpisodeFinder extends StatelessWidget {
  const _EpisodeFinder({
    required this.controller,
    required this.view,
    required this.newestFirst,
    required this.shown,
    required this.onView,
    required this.onOrder,
  });

  final TextEditingController controller;
  final EpisodeView view;
  final bool newestFirst;
  final int shown;
  final void Function(EpisodeView Function(EpisodeView)) onView;
  final void Function(bool newest) onOrder;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final labels = {
      EpisodeFilter.unplayed: l.podcastFilterUnplayed,
      EpisodeFilter.downloaded: l.podcastFilterDownloaded,
      EpisodeFilter.started: l.podcastFilterStarted,
    };
    // Names what the button does, not the state.
    final order = newestFirst ? l.podcastOrderOldest : l.podcastOrderNewest;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CcDims.margin,
        CcDims.gap4,
        CcDims.margin,
        CcDims.gap8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CcSearchField(
            controller: controller,
            hint: l.podcastEpisodeSearchHint,
            onQuery: (q) => onView((v) => v.copyWith(query: q)),
          ),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: CcDims.gap8,
                  children: [
                    for (final f in EpisodeFilter.values)
                      FilterChip(
                        key: ValueKey('filter-${f.name}'),
                        label: Text(labels[f]!),
                        selected: view.filters.contains(f),
                        onSelected: (on) => onView(
                          (v) => v.copyWith(
                            filters: on
                                ? {...v.filters, f}
                                : ({...v.filters}..remove(f)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                key: const ValueKey('episode-order'),
                tooltip: order,
                icon: Icon(
                  newestFirst
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                ),
                onPressed: () => onOrder(!newestFirst),
              ),
            ],
          ),
          if (view.query.isNotEmpty || view.filters.isNotEmpty)
            Semantics(
              liveRegion: true,
              child: Text(
                l.resultsCount(shown),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: context.cc.textMuted),
              ),
            ),
        ],
      ),
    );
  }
}

class _EpisodeTile extends ConsumerWidget {
  const _EpisodeTile({
    required this.row,
    required this.podcast,
    required this.visibleIds,
    required this.download,
    required this.onPlay,
  });

  final EpisodeRow row;
  final Podcast podcast;

  /// The episodes as shown: a Shift+click range follows them.
  final List<EpisodeId> visibleIds;
  final EpisodeDownload? download;
  final VoidCallback onPlay;

  String _status(BuildContext context, AppLocalizations l) {
    final d = download;
    if (d != null && d.active) {
      return l.podcastStateDownloading(((d.progress ?? 0) * 100).round());
    }
    if (d != null &&
        d.status == EpisodeDownloadStatus.failed &&
        d.error != null) {
      return podcastFailureText(context, l, d.error!, d.ytError);
    }
    if (row.episode.played) return l.podcastStateHeard;
    final t = row.track;
    final resume = t?.resumePositionMs;
    if (t != null && resume != null && t.durationMs > resume) {
      return l.podcastStateRemaining(
        etaLabel(l, Duration(milliseconds: t.durationMs - resume)),
      );
    }
    return row.downloaded ? l.podcastStateDownloaded : '';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final e = row.episode;
    final locale = Localizations.localeOf(context).toString();
    final date = e.publishedAt == null
        ? null
        : DateFormat.yMMMd(locale)
              .format(DateTime.fromMillisecondsSinceEpoch(e.publishedAt!));
    final status = _status(context, l);
    final id = EpisodeId(e.id);
    final (active, picked) = ref.watch(
      episodeSelectionProvider(podcast.id)
          .select((s) => (s.active, s.contains(id))),
    );
    final selector = ref.read(episodeSelectionProvider(podcast.id).notifier);
    final busy = download?.active ?? false;
    final failedYt =
        download?.status == EpisodeDownloadStatus.failed &&
        download?.ytError != null;
    final Widget action;
    if (busy) {
      action = IconButton(
        key: ValueKey('cancel-${e.id}'),
        tooltip: l.cancel,
        icon: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            value: download?.progress,
          ),
        ),
        onPressed: () =>
            ref.read(podcastDownloadsProvider.notifier).cancel(e.id),
      );
    } else if (row.downloaded) {
      action = IconButton(
        key: ValueKey('play-${e.id}'),
        tooltip: l.play,
        icon: const Icon(Icons.play_circle_rounded),
        onPressed: onPlay,
      );
    } else {
      action = IconButton(
        key: ValueKey('download-${e.id}'),
        tooltip: failedYt ? l.retry : l.ytDownload,
        icon: const Icon(Icons.download_rounded),
        onPressed: failedYt && !podcastCanRetry(download?.ytError)
            ? null
            : () => ref
                  .read(podcastDownloadsProvider.notifier)
                  .add(e.id, e.title),
      );
    }
    void menu([Offset? at]) =>
        showEpisodeActions(context, ref, row, podcast, at: at);
    void tap() {
      final keys = HardwareKeyboard.instance;
      if (!active &&
          !keys.isShiftPressed &&
          !keys.isControlPressed &&
          !keys.isMetaPressed) {
        if (!busy) onPlay();
        return;
      }
      keys.isShiftPressed
          ? selector.selectRange(visibleIds, id)
          : selector.toggle(id);
    }

    // A phone picks with a long press; a desktop keeps the menu there.
    final phone = switch (Theme.of(context).platform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.fuchsia => true,
      _ => false,
    };
    return Semantics(
      selected: active ? picked : null,
      child: GestureDetector(
        onSecondaryTapDown: (d) => menu(d.globalPosition),
        child: InkWell(
          onTap: tap,
          onLongPress: () {
            if (!phone) return menu();
            HapticFeedback.selectionClick();
            selector.toggle(id);
          },
          child: Padding(
            padding: const EdgeInsets.only(
              left: CcDims.margin,
              right: CcDims.gap4,
            ),
            child: Row(
              children: [
                if (active) ...[
                  SelectionBox(selected: picked, size: 40),
                  const SizedBox(width: CcDims.gap8),
                ],
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.bodyLarge?.copyWith(
                          color: e.played ? cc.textMuted : null,
                        ),
                      ),
                      Text(
                        [
                          ?date,
                          if (e.durationMs != null)
                            formatDuration(e.durationMs!),
                          if (status.isNotEmpty) status,
                        ].join(', '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.bodySmall?.copyWith(color: cc.textMuted),
                      ),
                    ],
                  ),
                ),
                if (active)
                  const SizedBox(width: 48, height: 48)
                else ...[
                  action,
                  Builder(
                    builder: (btn) => IconButton(
                      key: ValueKey('menu-${e.id}'),
                      tooltip: l.moreActions,
                      icon: Icon(CatalogAction.more.icon),
                      onPressed: () {
                        final b = btn.findRenderObject()! as RenderBox;
                        menu(
                          isDesktop
                              ? b.localToGlobal(Offset(0, b.size.height))
                              : null,
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _PodcastAction { unfollow, unsubscribe }
