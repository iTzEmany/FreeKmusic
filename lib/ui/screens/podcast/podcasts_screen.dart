import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text_utils.dart';
import '../../../core/app_log.dart';
import '../../../data/repositories/podcast_repository.dart';
import '../../../data/sort_spec.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/connectivity_providers.dart';
import '../../../providers/list_sort_providers.dart';
import '../../../providers/nav_providers.dart' show SearchSection;
import '../../../providers/podcast_ops.dart';
import '../../../providers/podcast_providers.dart';
import '../../../services/podcast/podcast_service.dart' show RefreshReport;
import '../../shell/shazam_share.dart' show openSearchWith;
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/clip_under_pinned.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/offline_row.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/section_header.dart';
import '../../widgets/show_msg.dart';
import '../../widgets/sort_bar.dart';
import 'episode_actions.dart';
import 'liked_episodes_screen.dart';
import 'podcast_followed_grid.dart';
import 'podcast_new_episodes_row.dart';
import 'podcast_refresh_banners.dart';
import 'podcast_subscribe_sheet.dart';
import 'podcast_texts.dart';
import '../settings/log_export_tile.dart' show exportDiagnostics;

/// Library → Podcast: only what is saved (discovery lives in Search). New
/// episodes, the liked ones, then the followed shows. Opening it tidies up
/// (interrupted downloads, heard episodes past their limit) but only the
/// user's taps go to the network.
class PodcastsScreen extends ConsumerStatefulWidget {
  const PodcastsScreen({super.key});

  @override
  ConsumerState<PodcastsScreen> createState() => _PodcastsScreenState();
}

class _PodcastsScreenState extends ConsumerState<PodcastsScreen> {
  final _search = TextEditingController();
  String _query = '';
  ({int done, int total, String title})? _progress;

  // shortcut: the failures of the last refresh are forgotten when the page closes.
  Set<int> _failed = const {};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    final l = context.l10n;
    setState(() => _failed = const {});
    final RefreshReport report;
    try {
      report = await ref
          .read(podcastOpsProvider)
          .refreshAll(
            onProgress: (done, total, title) {
              if (mounted) setState(() => _progress = (done: done, total: total, title: title));
            },
          );
    } on Object catch (e, st) {
      AppLog.w('podcast refresh all failed', e, st);
      return;
    } finally {
      if (mounted) setState(() => _progress = null);
    }
    if (!mounted) return;
    setState(() => _failed = report.failed.keys.toSet());
    final text = report.failed.isEmpty
        ? l.podcastRefreshed(report.totalAdded)
        : '${l.podcastRefreshed(report.totalAdded)}, '
              '${l.podcastRefreshFailed(report.failed.length)}: '
              '${podcastFailureText(context, l, report.failed.values.first.kind, report.failed.values.first.yt)}';
    showMsg(context, text);
  }

  void _clearSearch() {
    _search.clear();
    setState(() => _query = '');
  }

  /// Search › Podcast; with [text], searching it.
  void _discover([String? text]) => text == null
      ? ShellNav.showSearch(context, ref, section: SearchSection.podcast)
      : openSearchWith(context, ref, text, section: SearchSection.podcast);

  void _openLiked() => ShellNav.pushOnce(Navigator.of(context), const LikedEpisodesScreen(onMenu: showEpisodeActions), kLikedEpisodesRoute);

  Widget _fill(Widget child) => SliverFillRemaining(hasScrollBody: false, child: child);

  Widget _empty() {
    final l = context.l10n;
    return EmptyState(
      icon: Icons.mic_none_rounded,
      message: l.podcastsEmpty,
      help: l.podcastEmptyHelp,
      actionLabel: l.podcastSearchLens,
      onAction: _discover,
      secondaryLabel: l.podcastAddByAddress,
      onSecondary: () => PodcastSubscribeSheet.show(context),
    );
  }

  List<Widget> _content(List<PodcastSummary> podcasts) {
    final l = context.l10n;
    final liked = ref.watch(likedEpisodesProvider).value?.length ?? 0;
    final favorites = ref.watch(favoritePodcastsProvider).value ?? const [];
    if (podcasts.isEmpty && liked == 0 && favorites.isEmpty) return [_fill(_empty())];
    final sort = ref.watch(listSortProvider(ListScreen.podcasts));
    List<PodcastSummary> matching(Iterable<PodcastSummary> rows) =>
        filterByText([...rows], _query, (PodcastSummary s) => [s.podcast.title, s.podcast.author]);
    // With a text typed, one list: the hearted shows not followed join it.
    final searchable = [...podcasts, if (_query.isNotEmpty) ...favorites.where((s) => !s.podcast.followed)];
    final shown = sortPodcasts(matching(searchable), sort);
    return [
      // With a text typed the field stays, or it could not be cleared.
      if (podcasts.isNotEmpty || favorites.isNotEmpty || _query.isNotEmpty)
        PageSearchSliver(
          child: PageSearchBar(
            controller: _search,
            hint: l.podcastSearchLens,
            onQuery: (q) => setState(() => _query = q),
          ),
        ),
      ...clipUnderPinned([
        if (_query.isEmpty && favorites.isNotEmpty) ...[
          SliverToBoxAdapter(child: SectionHeader(l.navFavorites)),
          PodcastFollowedGrid(podcasts: favorites, failed: _failed, keyPrefix: 'favorite-'),
        ],
        if (_query.isEmpty || searchable.isEmpty) ...[
          const SliverToBoxAdapter(child: NewEpisodesRow()),
          SliverToBoxAdapter(child: LikedEpisodesEntry(count: liked, onTap: _openLiked)),
        ],
        if (searchable.isEmpty) ...[
          if (favorites.isEmpty) SliverToBoxAdapter(child: _empty()),
        ]
        else if (shown.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.search_off_rounded,
              message: l.podcastNoneMatch(_query),
              help: l.podcastNoneMatchHelp,
              actionLabel: l.podcastSearchInSearch(_query),
              onAction: () => _discover(_query),
              secondaryLabel: l.clearSearch,
              onSecondary: _clearSearch,
            ),
          )
        else ...[
          SliverToBoxAdapter(
            child: SortBar(
              countLabel: l.podcastsCount(shown.length),
              screen: ListScreen.podcasts,
              sort: sort,
              onChanged: ref.read(listSortProvider(ListScreen.podcasts).notifier).set,
            ),
          ),
          PodcastFollowedGrid(podcasts: shown, failed: _failed),
        ],
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // Watching keeps the maintenance alive while the page is open.
    ref.watch(podcastMaintenanceProvider);
    final podcasts = ref.watch(podcastsProvider);
    final rows = podcasts.value;
    final busy = ref.watch(podcastRefreshingProvider);
    final offline = ref.watch(offlineProvider).value == true;
    return Scaffold(
      appBar: CcAppBar(
        contentWidth: PageFrame.maxWidth,
        title: l.podcastsTitle,
        actions: [
          IconButton(
            key: const ValueKey('refresh-all'),
            tooltip: l.podcastRefreshAll,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: busy || offline || (rows?.isEmpty ?? true) ? null : _refreshAll,
          ),
          IconButton(
            key: const ValueKey('add-podcast'),
            tooltip: l.podcastAddByAddress,
            icon: const Icon(Icons.add_rounded),
            onPressed: () => PodcastSubscribeSheet.show(context),
          ),
        ],
      ),
      body: PageFrame(
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: OfflineRow()),
            if (_progress case final p?)
              SliverToBoxAdapter(child: RefreshProgressBanner(done: p.done, total: p.total, title: p.title))
            else if (_failed.isNotEmpty)
              SliverToBoxAdapter(child: FailedRefreshBanner(count: _failed.length, onRetry: _refreshAll)),
            if (rows != null)
              ..._content(rows)
            else if (podcasts.hasError)
              _fill(
                LoadError(
                  podcasts.error!,
                  podcasts.stackTrace!,
                  message: l.podcastLoadFailed,
                  help: l.logReadFailedHelp,
                  icon: Icons.error_outline_rounded,
                  onRetry: () => ref.invalidate(podcastsProvider),
                  secondaryLabel: kDebugMode ? null : l.exportLog,
                  onSecondary: () => exportDiagnostics(context, ref),
                ),
              )
            else
              _fill(const SizedBox(height: CcDims.shortViewport, child: RowsLoading())),
            SliverToBoxAdapter(child: SizedBox(height: context.dockInset)),
          ],
        ),
      ),
    );
  }
}
