import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/player_streams.dart' show audioHandlerProvider, currentTrackProvider, onlineEntriesProvider;
import '../theme/app_theme.dart' show ccIconDensity;
import '../theme/tokens.dart';
import 'ring_progress.dart' show NowPlayingDot;
import 'track_actions.dart';
import 'radio_now.dart';
import 'track_art.dart';
import 'action_catalog.dart';
import '../../core/audio/queue_id.dart';

/// «Suggerito»: the small cloud and the word, shown wherever a streamed
/// entry is listed.
class SuggestedMarker extends StatelessWidget {
  const SuggestedMarker({super.key});

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.cloud_outlined, size: 14, color: cc.accent),
        const SizedBox(width: CcDims.gap4),
        Text(
          context.l10n.suggestedBadge,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: cc.accent),
        ),
      ],
    );
  }
}

/// A streamed entry in a list (the queue): thumbnail, title, artist and the
/// «Suggerito» marker. Same height as a queue row; reorders with the handle
/// when [reorderIndex] is given. Its menu has only the online actions.
class OnlineQueueRow extends ConsumerWidget {
  const OnlineQueueRow({
    super.key,
    required this.track,
    required this.onTap,
    this.reorderIndex,
    this.current,
  });

  final bool? current;
  final Track track;
  final VoidCallback onTap;
  final int? reorderIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final l = context.l10n;
    final byId = ref.watch(
      currentTrackProvider.select(
        (_) => ref.read(audioHandlerProvider).currentQueueId == track.id,
      ),
    );
    final isCurrent = current ?? byId;
    final i = reorderIndex;
    final radio = radioOfTrack(ref, track);
    final suggested =
        ref.watch(onlineEntriesProvider)?[QueueId(track.id)]?.suggested ?? false;
    return InkWell(
      onTap: onTap,
      onLongPress: () => showTrackActions(context, track),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
        child: Row(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                TrackArt(track: track, size: 48),
                if (isCurrent)
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: cc.bg.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(CcDims.rList),
                    ),
                    alignment: Alignment.center,
                    child: const NowPlayingDot(),
                  ),
              ],
            ),
            const SizedBox(width: CcDims.gap12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.bodyLarge,
                  ),
                  const SizedBox(height: CcDims.gap2),
                  // One label for the marker and the artist: a separate ', '
                  // would be read as its own item.
                  Semantics(
                    label: radio == null && suggested
                        ? (track.artist == null
                              ? l.suggestedBadge
                              : '${l.suggestedBadge}, ${track.artist}')
                        : null,
                    excludeSemantics: radio == null && suggested,
                    child: Row(
                      children: [
                        if (radio != null)
                          Icon(Icons.circle, size: 8, color: cc.accent)
                        else if (suggested)
                          const SuggestedMarker(),
                        if (radio != null) ...[
                          const SizedBox(width: CcDims.gap6),
                          Text(l.radioLive, style: theme.bodySmall),
                        ] else if (track.artist != null) ...[
                          if (suggested) Text(', ', style: theme.bodySmall),
                          Flexible(
                            child: Text(
                              track.artist!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.bodySmall,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: CatalogAction.more.label(l),
              visualDensity: ccIconDensity,
              onPressed: () => showTrackActions(context, track),
              icon: Icon(CatalogAction.more.icon, color: cc.textMuted),
            ),
            if (i != null)
              // As a library queue row (track_row/tail.dart): 48x48 to grab, not a stop of its own.
              ExcludeSemantics(
                child: ReorderableDragStartListener(
                  index: i,
                  child: ColoredBox(
                    color: Colors.transparent,
                    child: SizedBox.square(
                      dimension: CcDims.gap48,
                      child: Icon(Icons.drag_handle_rounded, color: cc.textMuted),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
