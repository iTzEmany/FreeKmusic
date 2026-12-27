part of '../track_row.dart';

/// Rebuilds only when this row's «current / playing» state changes.
class LiveTrackRow extends ConsumerWidget {
  const LiveTrackRow({
    super.key,
    required this.track,
    required this.onTap,
    this.variant = TrackRowVariant.standard,
    this.compact = false,
    this.index,
    this.albumArtist,
    this.onMore,
    this.lead,
    this.extra = const [],
    this.times = 1,
    this.reorderIndex,
    this.selection,
    this.subtitleSuffix,
    this.keepSuffix = false,
    this.albumAsSubtitle = false,
    this.current,
    this.artistColumn = false,
    this.equalizer = false,
    this.highlight,
  });

  /// See [TrackRow.highlight].
  final String? highlight;

  /// See [TrackRow.equalizer].
  final bool equalizer;

  /// See [TrackRow.artistColumn].
  final bool artistColumn;

  /// Decides «is the playing one» when the list knows better than the id
  /// (a queue row is never the current entry); null: by id.
  final bool? current;

  final Track track;
  final VoidCallback onTap;
  final TrackRowVariant variant;
  final bool compact;
  final bool albumAsSubtitle;

  final int? index;
  final String? albumArtist;

  /// Makes the row pickable together with the others of its list (long press
  /// on a phone, Ctrl or Shift + click on a desktop).
  final RowSelection? selection;
  final String? subtitleSuffix;
  final bool keepSuffix;

  /// Replaces the default actions sheet.
  final VoidCallback? onMore;

  /// First entry of the track sheet (e.g. «Rimuovi dalla playlist»).
  final TrackAction? lead;

  /// More entries of the track sheet (see [showTrackActions]).
  final List<TrackAction> extra;

  /// See [TrackRow.times].
  final int times;
  final int? reorderIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (track.queueId.isOnline) {
      final online = OnlineQueueRow(
        track: track,
        onTap: onTap,
        reorderIndex: reorderIndex,
        current: current,
        equalizer: equalizer,
        number: variant == TrackRowVariant.queue ? index : null,
      );
      if (variant == TrackRowVariant.queue || variant == TrackRowVariant.pick) {
        return online;
      }
      return SwipeToQueue(
        swipeKey: 'swipe-queue-${track.id}',
        onQueue: () async {
          final added = await ref
              .read(playerControllerProvider)
              .addToQueue(track.id);
          if (context.mounted) showQueued(context, added);
        },
        child: online,
      );
    }
    final byId = ref.watch(
      currentTrackProvider.select((t) => t.value?.id == track.id),
    );
    final isCurrent = current ?? byId;
    final playing = isCurrent && (ref.watch(isPlayingProvider).value ?? false);
    void actions([Offset? at]) =>
        showTrackActions(context, track, lead: lead, extra: extra, at: at);
    final sel = selection;
    final (active, position) = sel == null
        ? (false, -1)
        : ref.watch(
            selectionProvider(sel.listKey)
                .select((s) => (s.active, s.positionOf(track.id))),
          );
    final picked = position >= 0;
    void tap() {
      if (sel == null) return onTap();
      final keys = HardwareKeyboard.instance;
      final shift = keys.isShiftPressed;
      if (!active && !shift && !keys.isControlPressed && !keys.isMetaPressed) {
        return onTap();
      }
      final notifier = ref.read(selectionProvider(sel.listKey).notifier);
      shift
          ? notifier.selectRange(sel.visibleIds, track.id)
          : notifier.toggle(track.id);
    }

    // A phone picks with a long press; a desktop keeps the menu there.
    final phone = switch (Theme.of(context).platform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.fuchsia => true,
      _ => false,
    };
    void longPress() {
      if (sel == null || !phone) return actions();
      HapticFeedback.selectionClick();
      ref.read(selectionProvider(sel.listKey).notifier).toggle(track.id);
    }

    final row = TrackRow(
      track: track,
      variant: variant,
      isCurrent: isCurrent,
      isPlaying: playing,
      onTap: tap,
      onMore: onMore ?? actions,
      onMoreAt: onMore == null ? actions : null,
      onLongPress: longPress,
      selectionMode: active,
      selected: picked,
      selectedPosition: picked ? position + 1 : null,
      subtitleSuffix: subtitleSuffix,
      keepSuffix: keepSuffix,
      times: times,
      albumAsSubtitle: albumAsSubtitle,
      artistColumn: artistColumn,
      equalizer: equalizer,
      highlight: highlight,
      onSecondaryTap: actions,
      onFavorite: () => toggleFavorite(context, ref, track),
      compact: compact,
      index: index,
      albumArtist: albumArtist,
      reorderIndex: reorderIndex,
    );
    // On a desktop a row can be dragged onto a playlist of the sidebar: the
    // whole selection (in the order of the picks) when the row is part of it,
    // otherwise just this track.
    Widget draggable(Widget child) {
      if (sel == null || !isDesktop) return child;
      List<int> ids() {
        final s = ref.read(selectionProvider(sel.listKey));
        return s.active && s.contains(track.id) ? s.orderedIds : [track.id];
      }

      return Draggable<TrackDragData>(
        data: TrackDragData(ids),
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: DragPill(countOf: () => ids().length),
        child: child,
      );
    }

    // Queue and pick rows have their own gestures.
    if (variant == TrackRowVariant.queue || variant == TrackRowVariant.pick) {
      return row;
    }
    if (active) return draggable(row);
    return SwipeToQueue(
      swipeKey: 'swipe-queue-${track.id}',
      onQueue: () async {
        final added = await ref
            .read(playerControllerProvider)
            .addToQueue(track.id);
        if (context.mounted) showQueued(context, added);
      },
      child: draggable(row),
    );
  }
}
