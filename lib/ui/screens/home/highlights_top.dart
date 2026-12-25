import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../theme/tokens.dart';
import '../../widgets/ranking/ranking_row.dart';
import '../../widgets/section_header.dart';
import '../stats/stats_actions.dart';
import '../stats/stats_screen.dart';
import 'highlights_month.dart';
import 'home_row.dart';

/// «I più ascoltati»: the top three tracks with their position and listens.
class HighlightsTop extends ConsumerWidget {
  const HighlightsTop({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = monthStats(ref);
    if (month == null || month.topTracks.isEmpty) return const SizedBox.shrink();
    final top = month.topTracks;
    final l = context.l10n;
    return HomeBlock(
      header: SectionHeader(
        l.homeTopTracks,
        subtitle: monthTitle(l.localeName),
        actionLabel: l.showAll,
        onAction: () => openOnce(context, const StatsScreen()),
      ),
      children: [
        for (var i = 0; i < top.length && i < 3; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12),
            child: RankingRow(
              rank: i + 1,
              item: top[i],
              size: RankingSize.s,
              onTap: rankTap(context, ref, RankKind.tracks, top, i),
            ),
          ),
        const SizedBox(height: CcDims.gap8),
      ],
    );
  }
}
