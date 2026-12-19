import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_log.dart';
import '../../../data/repositories/stats_queries.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/track_ops.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../theme/tokens.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/section_header.dart';
import 'highlights_month.dart';
import 'home_row.dart';

/// «I più ascoltati»: the top three tracks with their position and listens.
class HighlightsTop extends ConsumerWidget {
  const HighlightsTop({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = monthStats(ref);
    if (month == null || month.topTracks.isEmpty) return const SizedBox.shrink();
    final top = month.topTracks.take(10).toList();
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final cc = context.cc;
    return HomeBlock(
      header: SectionHeader(l.homeTopTracks, subtitle: monthTitle(l.localeName)),
      children: [
        for (var i = 0; i < (top.length < 3 ? top.length : 3); i++)
          Semantics(
            button: true,
            excludeSemantics: true,
            label: l.highlightsTopSemantics(
              i + 1,
              top[i].name ?? '',
              top[i].artist ?? l.unknownArtist,
              l.statsPlays(top[i].plays),
            ),
            child: InkWell(
              onTap: () => _play(ref, top, i),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: CcDims.gap12,
                    vertical: CcDims.gap8,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 28,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${i + 1}',
                            style: theme.headlineSmall?.copyWith(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              height: 1,
                              color: i == 0 ? cc.accentSoft : cc.textFaint,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: CcDims.gap8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(CcDims.rList),
                        child: CoverImage(
                          coverKey: top[i].coverKey,
                          size: kHomeCover,
                        ),
                      ),
                      const SizedBox(width: CcDims.gap12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              top[i].name ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.bodyLarge,
                            ),
                            Text(
                              top[i].artist ?? l.unknownArtist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: CcDims.gap8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${top[i].plays}',
                            style: theme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            // «14 ascolti» without the number, in every language.
                            l.statsPlays(top[i].plays).replaceFirst('${top[i].plays}', '').trim(),
                            style: theme.bodyMedium?.copyWith(color: cc.textMuted, fontSize: 14),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: CcDims.gap8),
      ],
    );
  }
}

/// Plays the month's ranking from row [i]; a track that no longer loads (or can
/// not be played) is skipped, and if the tapped one is gone nothing starts.
Future<void> _play(WidgetRef ref, List<RankedItem> top, int i) async {
  try {
    final id = int.tryParse(top[i].key);
    final ctrl = ref.read(playerControllerProvider);
    final loaded = await ref.read(trackOpsProvider).byIds([
      for (final r in top)
        if (int.tryParse(r.key) != null) int.parse(r.key),
    ]);
    // byIds keeps the order asked for and drops the ids that are gone.
    final tracks = [
      for (final t in loaded)
        if (!t.missing && !t.ignored) t,
    ];
    final at = tracks.indexWhere((t) => t.id == id);
    if (at < 0) return;
    await ctrl.playFromList(
      tracks,
      at,
      context: const PlayContext(PlayContextKind.library),
    );
  } on Object catch (e, st) {
    AppLog.e('play the month ranking failed', e, st);
  }
}
