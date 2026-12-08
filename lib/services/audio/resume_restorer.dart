import '../../core/play_repeat.dart';
import '../../data/settings/playback_session.dart';

/// What a start-up restore brings back: the one place that chooses between the
/// saved session [s] and the copy kept aside by a Jam left open (D-341).
class RestorePlan {
  RestorePlan(SavedPlayback s, ({SavedPlayback queue, bool plus})? aside)
    : volume = s.volume,
      repeat = s.repeat,
      shuffle = aside?.queue.shuffle ?? s.shuffle,
      // A copy with no queue (a host) carries only the shuffle mode.
      queue = aside != null && aside.queue.queueIds.isNotEmpty ? aside.queue : s,
      plus = aside?.plus,
      contextKind = s.contextKind, // the context and list key stay the session's: the copy is the queue from before the Jam
      contextName = s.contextName,
      listKey = s.listKey;

  final double volume;
  final PlayRepeat repeat;
  final bool shuffle;

  /// The queue, index and position to load (empty: nothing to restore).
  final SavedPlayback queue;

  /// The copy's Shuffle+ flag; null when there is no copy.
  final bool? plus;
  final int? contextKind;
  final String? contextName;
  final String? listKey;

  bool get hasQueue => queue.queueIds.isNotEmpty;
}

/// Puts a saved queue back in the player, paused at its position. Knows nothing
/// of the handler: it gets what it needs through the constructor.
class ResumeRestorer {
  ResumeRestorer({
    required this.leaveRadio,
    required this.setSource,
    required this.forgetDeadLanHosts,
    required this.setItems,
    required this.queueChanged,
    required this.playOnRestore,
    required this.loadCurrent,
  });

  final void Function() leaveRadio;
  final void Function(List<int> ids) setSource;
  final void Function() forgetDeadLanHosts;
  final void Function(List<int> ids, int index, int userAhead) setItems;
  final void Function() queueChanged;
  final bool Function() playOnRestore;
  final Future<void> Function({required bool play, required bool cold, required Duration startAt}) loadCurrent;

  /// Loads the queue paused, at [position] (used to resume after a restart).
  Future<void> restore(List<int> ids, int index, Duration position, {int userAhead = 0}) async {
    leaveRadio();
    setSource(List.of(ids));
    forgetDeadLanHosts();
    setItems(ids, index, userAhead);
    queueChanged();
    // A play() that came first (a media key woke a killed process) is answered now.
    await loadCurrent(play: playOnRestore(), startAt: position, cold: !playOnRestore());
  }
}
