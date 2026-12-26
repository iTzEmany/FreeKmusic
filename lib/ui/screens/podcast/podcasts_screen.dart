import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/podcast_repository.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/podcast_discover_providers.dart';
import '../../../providers/podcast_ops.dart';
import '../../../providers/podcast_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/card_shelf.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/show_msg.dart';
import 'podcast_detail_screen.dart';
import 'podcast_discover_widgets.dart';
import 'podcast_subscribe_sheet.dart';
import 'podcast_texts.dart';

export 'podcast_discover_widgets.dart' show PodcastListingRow;

/// Library → Podcast: «I tuoi podcast» on top, «Scopri» (genres and the Italian
/// chart) below, and one search from the lens that merges Apple and YouTube
/// Music. Opening it tidies up (interrupted downloads, heard episodes past
/// their limit) but only the user's taps go to the network.
class PodcastsScreen extends ConsumerStatefulWidget {
  const PodcastsScreen({super.key});

  @override
  ConsumerState<PodcastsScreen> createState() => _PodcastsScreenState();
}

class _PodcastsScreenState extends ConsumerState<PodcastsScreen> {
  final _term = TextEditingController();
  bool _refreshing = false;
  bool _searching = false;
  String _query = '';
  String? _genreId;

  @override
  void dispose() {
    _term.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    final l = context.l10n;
    setState(() => _refreshing = true);
    final report = await ref.read(podcastOpsProvider).refreshAll();
    if (!mounted) return;
    setState(() => _refreshing = false);
    final text = report.failed.isEmpty
        ? l.podcastRefreshed(report.totalAdded)
        : '${l.podcastRefreshed(report.totalAdded)}, '
              '${l.podcastRefreshFailed(report.failed.length)}: '
              '${podcastFailureText(context, l, report.failed.values.first.kind, report.failed.values.first.yt)}';
    showMsg(context, text);
  }

  void _closeSearch() {
    _term.clear();
    setState(() {
      _searching = false;
      _query = '';
    });
  }

  /// A followed show in the top row.
  ShelfCard _yourPodcast(BuildContext context, PodcastSummary summary) {
    final p = summary.podcast;
    return ShelfCard(
      key: ValueKey('podcast-${p.id}'),
      cover: CoverImage(coverKey: p.coverKey, size: CcDims.shelfCard, radius: CcDims.rGrid),
      title: p.title,
      subtitle: summary.toListen > 0 ? context.l10n.podcastToListen(summary.toListen) : null,
      onTap: () => ShellNav.open<void>(context, PodcastDetailScreen(podcastId: p.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    // Watching keeps the maintenance alive while the page is open.
    ref.watch(podcastMaintenanceProvider);
    final podcasts =
        ref.watch(podcastsProvider).value ?? const <PodcastSummary>[];
    final subs = PodcastSubscriptions(podcasts);
    final searchingNow = _searching && _query.isNotEmpty;
    return Scaffold(
      appBar: CcAppBar(
        title: _searching ? null : l.podcastsTitle,
        titleWidget: _searching
            ? CcSearchField(
                key: const ValueKey('podcast-lens-field'),
                controller: _term,
                hint: l.podcastSearchHint,
                onQuery: (q) => setState(() => _query = q),
                onCloseEmpty: _closeSearch,
              )
            : null,
        actions: [
          if (!_searching) ...[
            IconButton(
              key: const ValueKey('podcast-lens'),
              tooltip: l.podcastSearchLens,
              icon: const Icon(Icons.search_rounded),
              onPressed: () => setState(() => _searching = true),
            ),
            if (podcasts.isNotEmpty)
              _refreshing
                  ? const Padding(
                      padding: EdgeInsets.all(CcDims.gap14),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      key: const ValueKey('refresh-all'),
                      tooltip: l.podcastRefreshAll,
                      icon: const Icon(Icons.refresh_rounded),
                      onPressed: _refreshAll,
                    ),
            IconButton(
              key: const ValueKey('add-podcast'),
              tooltip: l.podcastAdd,
              icon: const Icon(Icons.add_rounded),
              onPressed: () => PodcastSubscribeSheet.show(context),
            ),
          ] else
            IconButton(
              key: const ValueKey('podcast-lens-close'),
              tooltip: l.close,
              icon: const Icon(Icons.close_rounded),
              onPressed: _closeSearch,
            ),
        ],
      ),
      body: PageFrame(
        child: ListView(
          padding: EdgeInsets.zero.withDock(context),
          children: [
            if (!searchingNow && podcasts.isNotEmpty) ...[
              CardShelf(
                title: l.podcastYours,
                itemCount: podcasts.length,
                itemBuilder: (context, i) => _yourPodcast(context, podcasts[i]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  CcDims.margin,
                  CcDims.gap8,
                  CcDims.margin,
                  0,
                ),
                child: Text(
                  l.podcastsNotice,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: cc.textMuted),
                ),
              ),
            ],
            if (!searchingNow && podcasts.isEmpty)
              EmptyState(
                icon: Icons.podcasts_rounded,
                message: l.podcastsEmpty,
                actionLabel: l.podcastAdd,
                onAction: () => PodcastSubscribeSheet.show(context),
              ),
            ...searchingNow
                ? podcastSearchList(context, ref, _query, subs)
                : podcastDiscoverList(
                    context,
                    ref,
                    subs,
                    genreId: _genreId,
                    onGenre: (id) => setState(() => _genreId = id),
                  ),
            const SizedBox(height: CcDims.gap24),
          ],
        ),
      ),
    );
  }
}
