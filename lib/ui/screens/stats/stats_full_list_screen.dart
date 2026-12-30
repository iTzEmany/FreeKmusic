import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/stats_queries.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/artist_photo_providers.dart';
import '../../../providers/history_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/ranking/ranking_row.dart';
import 'stats_actions.dart';

/// «Mostra tutti»: the whole ranking (ten rows) of one period.
class StatsFullListScreen extends ConsumerWidget {
  const StatsFullListScreen({super.key, required this.kind, required this.period});

  final RankKind kind;
  final ({bool year, int y, int m}) period;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final stats = ref.watch(periodStatsProvider(period));
    final visit = ref.watch(artistPhotoVisitProvider);
    return Scaffold(
      appBar: CcAppBar(
        contentWidth: PageFrame.maxWidth,
        title: switch (kind) {
          RankKind.artists => l.statsTopArtists,
          RankKind.tracks => l.statsTopTracks,
          RankKind.albums => l.statsTopAlbums,
        },
      ),
      body: PageFrame(
        child: AsyncBody<PeriodStats>(
          value: stats,
          onRetry: () => ref.invalidate(periodStatsProvider),
          data: (s) {
            final items = switch (kind) {
              RankKind.artists => s.topArtists,
              RankKind.tracks => s.topTracks,
              RankKind.albums => s.topAlbums,
            };
            if (kind == RankKind.artists) {
              requestPhotos(visit, items);
            }
            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: CcDims.margin).withDock(context),
              children: [
                for (var i = 0; i < items.length; i++)
                  RankingRow(
                    rank: i + 1,
                    item: items[i],
                    isArtist: kind == RankKind.artists,
                    max: items.first.plays,
                    onTap: rankTap(context, ref, kind, items, i),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
