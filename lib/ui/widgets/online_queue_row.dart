import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/player_streams.dart' show audioHandlerProvider, currentTrackProvider, isPlayingProvider, onlineEntriesProvider;
import '../theme/app_theme.dart' show ccIconDensity;
import '../theme/tokens.dart';
import 'ring_progress.dart' show NowPlayingDot;
import 'equalizer_bars.dart';
import 'track_actions.dart';
import 'radio_now.dart';
import 'track_art.dart';
import 'action_catalog.dart';
import 'library_mark.dart';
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
        Icon(Icons.cloud_outlined, size: 14, color: cc.accentText),
        const SizedBox(width: CcDims.gap4),
        // Loose in a min Row: also safe where the marker has no width limit (the queue).
        Flexible(
          child: Text(
            context.l10n.suggestedBadge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: cc.accentText),
          ),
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
    this.equalizer = false,
    this.number,
  });

  final bool? current;

  /// The queue's playing row: equalizer bars over the cover.
  final bool equalizer;

  /// Place in the queue's block, between cover and title.
  final int? number;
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
    final row = InkWell(
      onTap: onTap,
      onLongPress: () => showTrackActions(context, track),
      child: Padding(
        padding: EdgeInsetsDirectional.only(start: CcDims.margin, end: i == null ? CcDims.margin : CcDims.margin + CcDims.gap48),
        child: Row(
          children: [
            TrackMark(
              track: track,
              quiet: true,
              child: Stack(
              alignment: Alignment.center,
              children: [
                TrackArt(track: track, size: 48),
                if (isCurrent && equalizer)
                  Semantics(
                    label: l.nowPlaying,
                    child: IgnorePointer(
                      child: EqualizerBars(playing: ref.watch(isPlayingProvider).value ?? false),
                    ),
                  )
                else if (isCurrent)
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
            ),
            const SizedBox(width: CcDims.gap12),
            if (number != null) QueueNumber(number!),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: isCurrent && equalizer ? theme.bodyLarge?.copyWith(color: cc.accentText) : theme.bodyLarge,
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
          ],
        ),
      ),
    );
    if (i == null) return row;
    // As a library queue row (track_row.dart): the grip is over the InkWell, not inside it, or the row's long
    // press would take the finger that waits before dragging.
    return Stack(
      fit: StackFit.passthrough,
      children: [
        row,
        PositionedDirectional(
          end: CcDims.margin,
          top: 0,
          bottom: 0,
          child: Center(
            child: ExcludeSemantics(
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
          ),
        ),
      ],
    );
  }
}

/// The place of a block row, between its cover and its title (the row's own
/// wrapper speaks it).
class QueueNumber extends StatelessWidget {
  const QueueNumber(this.number, {super.key});

  final int number;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsetsDirectional.only(end: CcDims.gap12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: CcDims.gap24),
        child: Text(
          '$number',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: context.cc.accentSoft),
        ),
      ),
    ),
  );
}
