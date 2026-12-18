import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/history_providers.dart';
import '../../../providers/track_ops.dart';
import '../../theme/tokens.dart';
import '../../widgets/confirm.dart';
import '../../widgets/section_header.dart';
import '../../widgets/track_art.dart';

/// «Esclusi dalle statistiche (N)» (D-1047): the tracks kept out, each with «Riammetti». Hidden when none.
class StatsExcludedSection extends ConsumerWidget {
  const StatsExcludedSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracks = ref.watch(excludedFromStatsProvider).value ?? const [];
    if (tracks.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(l.statsExcludedTitle(tracks.length)),
        for (final t in tracks)
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: [
                TrackArt(track: t, size: 40),
                const SizedBox(width: CcDims.gap12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.bodyLarge),
                      if ((t.artist ?? '').isNotEmpty)
                        Text(t.artist!, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.bodyMedium),
                    ],
                  ),
                ),
                Semantics(
                  label: l.statsReadmitLabel(t.title),
                  excludeSemantics: true,
                  button: true,
                  child: TextButton(
                    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                    onPressed: () async {
                      final undo = await ref.read(trackOpsProvider).setExcludeFromStats([t.id], false);
                      if (context.mounted) showUndoSnack(context, l.statsIncludedDone(1), undo);
                    },
                    child: Text(l.statsReadmit),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: CcDims.gap24),
      ],
    );
  }
}
