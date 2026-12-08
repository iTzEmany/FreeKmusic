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
