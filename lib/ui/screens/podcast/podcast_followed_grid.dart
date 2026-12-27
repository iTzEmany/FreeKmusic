import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/text_utils.dart';
import '../../../data/repositories/podcast_repository.dart';
import '../../../data/sort_spec.dart';
import '../../../l10n/l10n_ext.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/focus_ring_button.dart';
import 'podcast_detail_screen.dart';

/// The followed shows in the chosen order; ties by name.
List<PodcastSummary> sortPodcasts(List<PodcastSummary> rows, SortSpec sort) {
  int name(PodcastSummary a, PodcastSummary b) =>
      searchFold(a.podcast.title).compareTo(searchFold(b.podcast.title));
  int chosen(PodcastSummary a, PodcastSummary b) => switch (sort.key) {
    SortKey.lastEpisode => (a.lastEpisodeAt ?? 0).compareTo(b.lastEpisodeAt ?? 0),
    SortKey.toListen => a.toListen.compareTo(b.toListen),
    _ => name(a, b),
  };
  return [...rows]..sort((a, b) {
    final c = chosen(a, b);
    return c == 0 ? name(a, b) : (sort.ascending ? c : -c);
  });
}

const _cellWidth = 200.0;

/// Covers with the episodes waiting on a badge; two columns on a phone.
class PodcastFollowedGrid extends StatelessWidget {
  const PodcastFollowedGrid({super.key, required this.podcasts, this.failed = const {}, this.keyPrefix = ''});

  /// Tells the covers of two grids of the same page apart.
  final String keyPrefix;

  final List<PodcastSummary> podcasts;

  /// Shows the last refresh could not read.
  final Set<int> failed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    double line(TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: ' ', style: DefaultTextStyle.of(context).style.merge(style)),
        textDirection: Directionality.of(context),
        textScaler: scaler,
      )..layout();
      final height = painter.height;
      painter.dispose();
      return height;
    }

    // Two lines of title, two of subtitle (the error wraps at large text).
    final text = (2 * line(theme.labelLarge) + 2 * line(theme.bodySmall)).ceilToDouble();
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin - CcDims.gap6),
      sliver: SliverLayoutBuilder(
        builder: (context, box) {
          final columns = math.max(2, box.crossAxisExtent ~/ _cellWidth);
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisExtent: box.crossAxisExtent / columns + CcDims.gap6 + text,
            ),
            itemCount: podcasts.length,
            itemBuilder: (_, i) => _Show(
              keyPrefix: keyPrefix,
              summary: podcasts[i],
              failed: failed.contains(podcasts[i].podcast.id),
            ),
          );
        },
      ),
    );
  }
}

class _Show extends StatelessWidget {
  const _Show({required this.keyPrefix, required this.summary, required this.failed});

  final String keyPrefix;

  final PodcastSummary summary;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final p = summary.podcast;
    final muted = theme.bodySmall?.copyWith(color: failed ? cc.error : cc.textMuted);
    final subtitle = failed ? l.podcastFeedUnreachable : p.author;
    return FocusRing(
      radius: BorderRadius.circular(CcDims.rGrid),
      child: InkWell(
        key: ValueKey('${keyPrefix}podcast-${p.id}'),
        borderRadius: BorderRadius.circular(CcDims.rGrid),
        onTap: () => ShellNav.open<void>(context, PodcastDetailScreen(podcastId: p.id)),
        child: Padding(
          padding: const EdgeInsets.all(CcDims.gap6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: LayoutBuilder(
                  builder: (_, c) => Stack(
                    children: [
                      CoverImage(coverKey: p.coverKey, size: c.biggest.shortestSide, radius: CcDims.rGrid),
                      if (summary.toListen > 0 && !failed)
                        Positioned(
                          top: CcDims.gap6,
                          right: CcDims.gap6,
                          child: Semantics(
                            label: l.podcastToListen(summary.toListen),
                            excludeSemantics: true,
                            child: Container(
                              constraints: const BoxConstraints(minWidth: CcDims.gap24),
                              padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8, vertical: CcDims.gap2),
                              decoration: BoxDecoration(color: cc.accent, borderRadius: BorderRadius.circular(CcDims.gap24)),
                              child: Text(
                                '${summary.toListen}',
                                textAlign: TextAlign.center,
                                style: theme.labelLarge?.copyWith(color: cc.onAccent),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: CcDims.gap6),
              Text(p.title, style: theme.labelLarge, maxLines: 2, overflow: TextOverflow.ellipsis),
              if (subtitle != null) Text(subtitle, style: muted, maxLines: failed ? 2 : 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}
