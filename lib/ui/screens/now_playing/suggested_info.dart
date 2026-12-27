import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/queue_id.dart';
import '../../../data/db/app_database.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/player_streams.dart' show onlineEntriesProvider;
import '../../theme/tokens.dart';
import 'now_playing_controls.dart' show npEdge;

/// «Suggerito, simile a «…»», under the title of a suggested entry. Saving is the mark next to the heart,
/// «Playlist» and «Non mi piace» are in the ⋮ (270.14).
class SuggestedInfo extends ConsumerWidget {
  const SuggestedInfo({super.key, required this.track});

  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final entry = ref.watch(onlineEntriesProvider)?[QueueId(track.id)];
    if (entry == null || !entry.suggested) return const SizedBox.shrink();
    final seed = entry.seedTitle;
    return Padding(
      padding: const EdgeInsets.fromLTRB(npEdge, 0, npEdge, CcDims.gap4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_outlined, size: 16, color: cc.accentText),
          const SizedBox(width: CcDims.gap6),
          Flexible(
            child: Text(
              seed == null ? l.suggestedBadge : l.suggestedSimilarTo(seed),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cc.accentText),
            ),
          ),
        ],
      ),
    );
  }
}
