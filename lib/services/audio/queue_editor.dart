import 'dart:async';

import '../../core/audio/queue_id.dart';
import '../../data/db/app_database.dart';
import 'audio_backend.dart';
import 'load_state.dart';
import 'online_entries.dart';
import 'play_queue.dart';
import 'player_state.dart';

/// The edits of the play queue (remove, insert, move, clear, undo) and what follows from each:
/// the lists are told, the gapless window is made again, the current track reloads when it went.
/// Knows nothing of the handler: it gets what it needs through the constructor.
class QueueEditor {
  QueueEditor({
    required this.queue,
    required this.ls,
    required this.ps,
    required this.online,
    required this.queueChanged,
    required this.refreshWindow,
    required this.loadCurrent,
    required this.trackChanged,
  });

  final PlayQueue queue;
  final LoadState ls;
  final PlayerState ps;
  final OnlineEntries? Function() online;
  final void Function() queueChanged;
  final Future<void> Function() refreshWindow;
  final Future<void> Function({required bool play}) loadCurrent;

  /// The current track's row changed identity (a merge): screens and the session show it again.
  final void Function(Track track) trackChanged;

  List<int>? _sourceBeforeClear;
  Set<int> _undoIds = {};

  /// The undo of «Svuota» or of a removal is no longer possible (a new list starts, or the undo
  /// was used or refused): what it pinned in the registry is let go.
  void forgetUndo() {
    _sourceBeforeClear = null;
    _undoIds = {};
  }

  /// The ids still in use: the queue, the current track, the list playback came from and what an
  /// undo of «Svuota» or of a removal brings back (until the next new list). `OnlineEntries` never drops these.
  Set<int> get inUse => {
        ...queue.items,
        ...?ps.source,
        ...?_sourceBeforeClear,
        ..._undoIds,
        if (queue.currentId != null) queue.currentId!,
        if (ps.current != null) ps.current!.id,
      };

  void _changed() {
    queueChanged();
    unawaited(refreshWindow());
  }

  Future<void> _afterRemove(bool wasCurrent) async {
    queueChanged();
    if (wasCurrent) {
      await loadCurrent(play: ps.backend == BackendState.playing);
    } else {
      unawaited(refreshWindow());
    }
  }

  /// `PlayQueue.next`, telling the lists when a shuffled lap restarts.
  int? nextInQueue({bool auto = false}) {
    final lap = queue.shuffle &&
        queue.currentIndex == queue.items.length - 1 &&
        !(auto && queue.repeat == PlayRepeat.one);
    final id = queue.next(auto: auto);
    if (lap && id != null) queueChanged(); // a new lap reshuffled everything
    return id;
  }

  Future<void> removeFromQueue(int index) {
    if (index >= 0 && index < queue.items.length) _undoIds = {..._undoIds, queue.items[index]};
    return _afterRemove(queue.removeAt(index));
  }

  /// Takes every occurrence of [ids] out of the queue and out of the list playback started from
  /// (so «Svuota» never builds them again), for tracks about to be deleted from disk. When the
  /// playing one is among them the next one is loaded, keeping play/pause (or playback stops with
  /// an empty queue). Completes once the player has let go of the files: on Windows a file that is
  /// open cannot be deleted.
  Future<void> removeTracks(Set<int> ids) async {
    if (ids.isEmpty) return;
    online()?.unbindRows(ids);
    if (ids.contains(ls.shadowId)) ls.shadowId = null; // its listens would go to a deleted row
    ps.source = ps.source?.where((id) => !ids.contains(id)).toList();
    final items = List.of(queue.items); // the loop removes from the queue
    final currentGone = ps.current != null && ids.contains(ps.current!.id);
    final playing = ps.backend == BackendState.playing;
    // An online entry playing its library file goes with it, or it would reload.
    final qid = queue.currentId;
    final gone = currentGone && qid != null && QueueId(qid).isOnline ? {...ids, qid} : ids;
    var removed = false;
    // From the end, so the natural indices still to visit do not shift.
    for (var i = items.length - 1; i >= 0; i--) {
      if (!gone.contains(items[i])) continue;
      queue.removeAt(i);
      removed = true;
    }
    if (queue.isEmpty) ps.source = null;
    if (!removed && !currentGone) return;
    queueChanged();
    if (currentGone) await loadCurrent(play: playing);
    // The gapless window may hold the next track open as well.
    await refreshWindow();
  }

  /// Puts the online (or library) entry [id] at [index] of the play order;
  /// the current track keeps playing. Returns the index actually used.
  int insertAt(int index, QueueId id) {
    if (queue.isEmpty) ps.source = null;
    final at = queue.insertAt(index, id.value);
    _changed();
    return at;
  }

  /// Swaps the stream entry [old] for the library track [replacement] (it was
  /// downloaded) at the same place of the queue. The entry now playing keeps
  /// streaming. Returns whether anything changed.
  bool replaceQueueId(QueueId old, QueueId replacement) {
    final oldId = old.value, newId = replacement.value;
    // A merged shadow row: its listens count on the kept row, and its online entries follow.
    if (ls.shadowId == oldId) ls.shadowId = newId;
    online()?.rebindRow(oldId, newId);
    ps.source = ps.source?.map((i) => i == oldId ? newId : i).toList(); // like removeTracks, «Svuota» keeps following
    // Only a library row (id > 0) is merged under the playing track; an online entry keeps streaming under its id.
    final merged = oldId > 0;
    final cur = ps.current;
    if (merged && cur != null && cur.id == oldId) {
      ps.current = cur.copyWith(id: newId); // the listen counts on the kept row
      trackChanged(ps.current!);
    }
    if (queue.replaceId(oldId, newId, includeCurrent: merged) == 0) return false;
    _changed();
    return true;
  }

  /// Takes the first occurrence of [id] out of the queue (not out of
  /// the list playback started from); when it was the playing one the next is loaded.
  Future<void> removeQueueId(QueueId id) {
    _undoIds = {..._undoIds, id.value};
    return _afterRemove(queue.removeId(id.value));
  }

  void moveInQueue(int from, int to) {
    queue.move(from, to);
    _changed();
  }

  /// «Svuota»: everything after the current track is dropped (D-865).
  /// Returns the queue as it was, for an undo; null with nothing playing.
  QueueState? clearUpcoming() {
    if (queue.currentId == null) return null;
    final before = queue.saveState();
    queue.rebuildUpcoming(null);
    _sourceBeforeClear = ps.source;
    _undoIds = {...before.ids};
    ps.source = null;
    _changed();
    return before;
  }

  /// Undoes [clearUpcoming] while the same track still plays; what was added
  /// to the queue since the clear stays, after the restored entries.
  void restoreQueue(QueueState state) {
    final added = queue.items.sublist(queue.currentIndex + 1);
    final source = _sourceBeforeClear;
    final ok = queue.restoreState(state);
    forgetUndo();
    if (!ok) return;
    ps.source = source;
    for (final id in added) {
      queue.insertAt(queue.items.length, id);
    }
    _changed();
  }

  /// Undo of a queue removal: see [PlayQueue.putBack].
  void putBackInQueue(int index, QueueId id, {required bool user}) {
    if (queue.isEmpty) ps.source = null;
    queue.putBack(index, id.value, user: user);
    _changed();
  }

  void addToQueue(QueueId id) {
    if (queue.isEmpty) ps.source = null;
    queue.enqueue(id.value);
    _changed();
  }
}
