import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/podcast_ops.dart';
import '../../../providers/visible_episodes_provider.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/segmented_blocks.dart';

/// The auto-delete choice of one podcast.
class AutoDelete extends ConsumerWidget {
  const AutoDelete({super.key, required this.podcast});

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
          const SizedBox(height: CcDims.gap8),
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
class EpisodeFinder extends StatelessWidget {
  const EpisodeFinder({
    super.key,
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

