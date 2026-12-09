import 'dart:async';

import '../../widgets/cc_sheet.dart';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show audioHandlerProvider, currentTrackProvider, queueProvider, shuffleProvider;
import '../../../providers/stream_providers.dart' show queueOfflineOutProvider;
import '../../../providers/shuffle_plus_providers.dart'
    show shufflePlusPendingProvider;
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/confirm.dart';
import '../../widgets/dismiss_background.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_header.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/track_row.dart';
import 'suggestions_screen.dart';
import '../../../data/repositories/track_kinds.dart';

/// The queue as a draggable modal sheet (Now Playing, desktop bar).
Future<void> showQueueSheet(BuildContext context) => showCcSheet<void>(
  context: context,
  isScrollControlled: true,
  // Own messenger: the root one sits under the sheet, so «Annulla» would
  // only show once it closes.
  builder: (_) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.7,
    maxChildSize: 0.95,
    builder: (_, sc) => ScaffoldMessenger(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: QueueSheet(scrollController: sc),
      ),
    ),
  ),
);

/// «Coda»: the playing track and what comes next (already played tracks are
/// hidden). Rows reorder with the handle and dismiss with a swipe + undo.
class QueueSheet extends ConsumerStatefulWidget {
  const QueueSheet({
    super.key,
    required this.scrollController,
    this.showTitle = true,
  });

  final ScrollController scrollController;

  /// The desktop side panel already has its own «Coda» title.
  final bool showTitle;

  @override
  ConsumerState<QueueSheet> createState() => _QueueSheetState();
}

/// The part of the queue a list shows: the entries after the current one and
/// a key per entry (the same track may sit twice: the queue's own entry key).
class _Upcoming {
  _Upcoming(this.first, this.tracks, this.keys, this.block);

  factory _Upcoming.of(
    List<Track> queue,
    int at,
    int block,
    List<int> entryKeys,
  ) {
    final first = at >= 0 && at < queue.length ? at + 1 : 0;
    final tracks = queue.sublist(first);
    // The list can lag the handler by a frame: then fall back to id + occurrence.
    final stable = entryKeys.length == queue.length;
    final seen = <int, int>{};
    return _Upcoming(first, tracks, [
      for (var i = 0; i < tracks.length; i++)
        stable
            ? 'q-${entryKeys[first + i]}'
            : 'q-${tracks[i].id}-${seen[tracks[i].id] = (seen[tracks[i].id] ?? -1) + 1}',
    ], block);
  }

  final int first;
  final List<Track> tracks;
  final List<String> keys;

  /// Entries right after the current one added with «Aggiungi in coda».
  final int block;
}

/// Set around the drag proxy: the section header above a row stays behind.
class _InProxy extends InheritedWidget {
  const _InProxy({required super.child});

  @override
  bool updateShouldNotify(_InProxy old) => false;
}

/// Where the entry [key] must go in [live] so that it sits where the user
/// dropped it in [dropped] (the order the drag showed), as `(from, to)` queue
/// indices for a move; null when the entry is gone or already there. Anchors
/// on the neighbours that still exist, so entries added or removed while the
/// drag lasted do not shift the drop.
({int from, int to})? mapDrop({
  required String key,
  required List<String> dropped,
  required List<String> live,
  required int first,
}) {
  final from = live.indexOf(key);
  if (from < 0) return null;
  final at = dropped.indexOf(key);
  final rest = [...live]..removeAt(from);
  var to = rest.length;
  final liveSet = rest.toSet();
  for (var i = at + 1; i < dropped.length; i++) {
    if (liveSet.contains(dropped[i])) {
      to = rest.indexOf(dropped[i]);
      break;
    }
  }
  if (to == rest.length) {
    // Nothing after it any more: sit right behind the nearest survivor.
    for (var i = at - 1; i >= 0; i--) {
      if (liveSet.contains(dropped[i])) {
        to = rest.indexOf(dropped[i]) + 1;
        break;
      }
    }
  }
  if (to == from) return null;
  return (from: first + from, to: first + to);
}

class _QueueSheetState extends ConsumerState<QueueSheet> {
  /// What the list showed when the drag started. While [_dragging] the list
  /// keeps showing it: the queue may change under the finger (an import, a
  /// suggestion) and the list must not be rebuilt with other items then.
  _Upcoming? _dragSnapshot;
  bool _dragging = false;
  int _dragStart = -1;

  /// Back to the live list. Only once the drop has finished: the dragged row's
  /// key lives in the overlay until then and must not also sit in the list.
  void _endDrag() {
    _endTimer?.cancel();
    if (mounted && _dragging) setState(() => _dragging = false);
  }

  Timer? _endTimer;

  @override
  void dispose() {
    _endTimer?.cancel();
    super.dispose();
  }

  List<Track> _lastQueue = const [];

  Widget _queueItem(
    int i,
    List<Track> upcoming,
    List<String> keys,
    int first,
    int queueLength,
    Set<int> enriching,
    bool similar,
    Widget? above,
    int block,
    int? currentId,
  ) {
    final ctrl = ref.read(playerControllerProvider);
    final l = context.l10n;
    final cc = context.cc;
    final t = upcoming[i];
    final row = Dismissible(
      key: ValueKey(keys[i]),
      background: const DismissBackground(),
      secondaryBackground: const DismissBackground(alignEnd: true),
      onDismissed: (_) async {
        final user = i < ref.read(audioHandlerProvider).userAhead;
        await ctrl.removeFromQueue(first + i);
        if (!mounted) return;
        showUndoSnack(context, l.removedFromQueue, () {
          ctrl.putBackInQueue(first + i, t.id, user: user);
        });
      },
      child: Material(
        color: cc.surface1.withValues(alpha: 0),
        child: SizedBox(
          height: trackRowExtentOf(context, false),
          // A suggestion still being enriched: its title and cover may change.
          child: Opacity(
            opacity: enriching.contains(t.id) ? 0.6 : 1,
            child: LiveTrackRow(
              track: t,
              variant: TrackRowVariant.queue,
              current: false, // the playing entry is the header's, not a row
              reorderIndex: i,
              inLibrary: similar && !t.queueId.isOnline,
              onTap: () => ctrl.jumpToQueueIndex(first + i),
            ),
          ),
        ),
      ),
    );
    final inBlock = i < block;
    // The block is one box (mockup `blkbox`): number 1, 2, 3 before each row.
    final shown = !inBlock
        ? row
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: cc.surface2,
                borderRadius: i == block - 1
                    ? const BorderRadius.vertical(
                        bottom: Radius.circular(CcDims.rCard),
                      )
                    : null,
              ),
              child: Padding(
                padding: EdgeInsets.only(bottom: i == block - 1 ? CcDims.gap4 : 0),
                child: Semantics(
                  label: l.queueBlockPosition(i + 1, block),
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: SizedBox(
                          width: 28,
                          child: Center(
                            child: Text(
                              '${i + 1}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: cc.accentSoft),
                            ),
                          ),
                        ),
                      ),
                      Expanded(child: row),
                    ],
                  ),
                ),
              ),
            ),
          );
    // Always a Column, so the item keeps its type when a block appears.
    return Column(
      key: ValueKey(keys[i]),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Builder(
          builder: (c) =>
              c.getInheritedWidgetOfExactType<_InProxy>() != null
              ? Visibility(
                  visible: false,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: above ?? const SizedBox.shrink(),
                )
              : above ?? const SizedBox.shrink(),
        ),
        if (t.id == (i == 0 ? currentId : upcoming[i - 1].id))
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
            child: Text(
              l.queueRepeated,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cc.textMuted),
            ),
          ),
        shown,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final scrollController = widget.scrollController;
    final showTitle = widget.showTitle;
    final l = context.l10n;
    // Rebuild only when the list really changed, not on every queue event.
    final queue = ref.watch(
      queueProvider.select((q) {
        final next = q.value ?? const <Track>[];
        return listEquals(_lastQueue, next) ? _lastQueue : _lastQueue = next;
      }),
    );
    ref.watch(currentTrackProvider.select((t) => t.value?.id));
    final pending = ref.watch(shufflePlusPendingProvider);
    final similar = ref.watch(similarSeedProvider);
    final shuffled = ref.watch(shuffleProvider).value ?? false;
    final ctrl = ref.read(playerControllerProvider);
    final offlineOut = ref.watch(queueOfflineOutProvider).value;
    if (queue.isEmpty) {
      return EmptyState(icon: Icons.queue_music_rounded, message: l.emptyQueue);
    }
    final handler = ref.read(audioHandlerProvider);
    final at = handler.currentIndex;
    // Entries right after the current one added with «Aggiungi in coda».
    final current = at >= 0 && at < queue.length ? queue[at] : null;
    final liveUp = _Upcoming.of(queue, at, handler.userAhead, handler.queueKeys);
    final shown = _dragging && _dragSnapshot != null ? _dragSnapshot! : liveUp;
    final first = shown.first;
    final block = shown.block;
    final upcoming = shown.tracks;
    final keys = shown.keys;

    // «Svuota» (D-865): everything after the current track goes; the undo
    // puts the exact queue back while that track still plays.
    void clearNext() {
      final before = ctrl.clearUpcoming();
      if (before == null) return;
      showUndoSnack(context, l.queueCleared, () => ctrl.restoreQueue(before));
    }

    final similarHeader = similar == null
        ? null
        : _SimilarHeader(
            title: similar.title,
            loading: similar.loading,
            total: upcoming.length,
            owned: upcoming.where((t) => !t.queueId.isOnline).length,
          );
    // With a block, the second header sits above the first entry after it.
    final rest = upcoming.length - block;
    final restCount = shuffled ? l.queueCountShuffle(rest) : l.tracksCount(rest);
    final afterBlock = block > 0 && block < upcoming.length
        ? similarHeader ?? SectionHeader(l.queueThen, count: restCount)
        : null;

    return Column(
      children: [
        _QueueTitleRow(
          showTitle: showTitle,
          hasUpcoming: upcoming.isNotEmpty,
          count: upcoming.isEmpty ? null : l.tracksCount(upcoming.length),
          onClear: clearNext,
        ),
        if (offlineOut != null) QueueOfflineBanner(count: upcoming.where((t) => !offlineOut.contains(t.id)).length),
        Expanded(
          child: ReorderableListView.builder(
            scrollController: scrollController,
            buildDefaultDragHandles: false,
            proxyDecorator: (child, _, anim) =>
                ccDragProxy(context, _InProxy(child: child), anim),
            header: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (current != null) ...[
                  SectionHeader(l.queueNowPlaying),
                  SizedBox(
                    height: trackRowExtentOf(context, false),
                    child: LiveTrackRow(
                      track: current,
                      onTap: ctrl.togglePlayPause,
                    ),
                  ),
                ],
                if (block > 0 && upcoming.isNotEmpty)
                  _BlockHeader(count: l.tracksCount(block))
                else if (similar != null)
                  similarHeader!
                else if (upcoming.isNotEmpty)
                  // The title row already says how many (once, not twice).
                  SectionHeader(l.queueNext, count: shuffled ? restCount : null),
              ],
            ),
            // Rows for the suggestions Shuffle+ is still choosing.
            footer: pending.incoming > 0
                ? Skeleton.list(
                    rows: pending.incoming,
                    rowHeight: trackRowExtentOf(context, false),
                    label: l.shufflePlusChoosing(pending.incoming),
                  )
                : similar?.loading ?? false
                ? Skeleton.list(
                    rows: 4,
                    rowHeight: trackRowExtentOf(context, false),
                    label: l.queueSimilarSearching,
                  )
                : null,
            itemCount: upcoming.length,
            onReorderStart: (i) => setState(() {
              _endTimer?.cancel();
              _dragStart = i;
              _dragSnapshot = liveUp;
              _dragging = true;
            }),
            // A drop that moves nothing never calls onReorderItem: fall back
            // to a timer longer than the drop animation.
            onReorderEnd: (i) {
              // Flutter counts the dragged row itself: its own slot is start or start + 1.
              if (i == _dragStart || i == _dragStart + 1) {
                _endTimer = Timer(CcTiming.dropSettle, _endDrag);
              }
            },
            onReorderItem: (from, to) {
              _endDrag();
              final snap = _dragSnapshot;
              if (snap == null || from < 0 || from >= snap.keys.length) return;
              final dropped = [...snap.keys];
              dropped.insert(
                to.clamp(0, dropped.length - 1),
                dropped.removeAt(from),
              );
              // Map by entry, against the queue as it is now.
              final liveNow = _Upcoming.of(
                ref.read(queueProvider).value ?? const <Track>[],
                ref.read(audioHandlerProvider).currentIndex,
                ref.read(audioHandlerProvider).userAhead,
                ref.read(audioHandlerProvider).queueKeys,
              );
              final move = mapDrop(
                key: snap.keys[from],
                dropped: dropped,
                live: liveNow.keys,
                first: liveNow.first,
              );
              if (move != null) ctrl.reorderQueue(move.from, move.to);
            },
            itemBuilder: (_, i) => _queueItem(
              i,
              upcoming,
              keys,
              first,
              queue.length,
              {...pending.enriching, ...?offlineOut},
              similar != null,
              i == block ? afterBlock : null,
              block,
              current?.id,
            ),
          ),
        ),
      ],
    );
  }
}

/// «Senza rete: N brani disponibili»: the tracks the player can still reach.
class QueueOfflineBanner extends StatelessWidget {
  const QueueOfflineBanner({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap8),
    child: Row(
      children: [
        Icon(Icons.cloud_off_rounded, size: 18, color: context.cc.textMuted),
        const SizedBox(width: CcDims.gap8),
        Expanded(
          child: Text(context.l10n.queueOfflineBanner(count), style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    ),
  );
}

/// Top of the block's box: «Prossimi in coda» and how many entries it holds.
class _BlockHeader extends StatelessWidget {
  const _BlockHeader({required this.count});

  final String count;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.gap8, 12, CcDims.gap8, 0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cc.surface2,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(CcDims.rCard),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            CcDims.gap8,
            CcDims.gap12,
            CcDims.gap8,
            CcDims.gap4,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.queueUpNext,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.titleMedium?.copyWith(color: cc.accentSoft),
                ),
              ),
              Text(
                count,
                style: theme.labelSmall?.copyWith(color: cc.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «Simili a «brano»» with the radio tag, and under it the count, or
/// «Cerco i brani simili…» while the first block comes (mockup, D-453).
class _SimilarHeader extends StatelessWidget {
  const _SimilarHeader({
    required this.title,
    required this.loading,
    required this.total,
    required this.owned,
  });

  final String title;
  final bool loading;
  final int total, owned;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CcDims.margin,
        20,
        CcDims.margin,
        CcDims.gap8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.queueSimilarTo(title),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.titleMedium,
                ),
              ),
              Text(l.queueSimilarTag, style: theme.labelSmall),
            ],
          ),
          Text(
            loading
                ? l.queueSimilarSearching
                : l.queueSimilarCount(total, owned),
            style: theme.bodySmall?.copyWith(color: cc.textMuted),
          ),
        ],
      ),
    );
  }
}

class _QueueTitleRow extends StatelessWidget {
  const _QueueTitleRow({
    required this.showTitle,
    required this.hasUpcoming,
    required this.count,
    required this.onClear,
  });

  final bool showTitle;
  final bool hasUpcoming;

  /// «12 brani» after the title: everything that follows the playing entry.
  final String? count;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CcDims.margin,
        CcDims.gap4,
        CcDims.gap8,
        0,
      ),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    if (showTitle)
                      TextSpan(
                        text: l.queue,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    if (count != null)
                      TextSpan(
                        text: showTitle ? '  $count' : count,
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: context.cc.textMuted),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (hasUpcoming)
              TextButton(onPressed: onClear, child: Text(l.queueClear)),
            // Intrinsic width; the cap only guards against overflow.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * 0.5),
              child: TextButton(
                onPressed: () => openSuggestions(context),
                child: Text(
                  l.suggestionsRecentTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
