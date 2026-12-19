import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/db/app_database.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../theme/tokens.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/section_header.dart';
import 'home_row.dart';

/// «I più ascoltati»: the top three tracks with their position and listens.
class HighlightsTop extends ConsumerWidget {
  const HighlightsTop({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top = ref.watch(topTracksProvider).value ?? const <Track>[];
    if (top.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final cc = context.cc;
    final ctrl = ref.read(playerControllerProvider);
    return HomeBlock(
      header: SectionHeader(l.homeTopTracks),
      children: [
        for (var i = 0; i < math.min(3, top.length); i++)
          Semantics(
            button: true,
            excludeSemantics: true,
            label: l.highlightsTopSemantics(
              i + 1,
              top[i].title,
              top[i].artist ?? l.unknownArtist,
              l.statsPlays(top[i].playCount),
            ),
            child: InkWell(
              onTap: () => ctrl.playFromList(
                top,
                i,
                context: const PlayContext(PlayContextKind.library),
              ),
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
                              top[i].title,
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
                            '${top[i].playCount}',
                            style: theme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            // «14 ascolti» without the number, in every language.
                            l.statsPlays(top[i].playCount).replaceFirst('${top[i].playCount}', '').trim(),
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
