import '../../core/app_log.dart';

/// What «removed from the recents» does (Android, D-1150): the place is saved and the audio
/// service ends. With a Jam on it waits for its end, or for the app to be opened again.
class TaskRemoval {
  TaskRemoval({required this._pause, required this._park});

  final Future<void> Function() _pause;
  final void Function() _park;

  /// A Jam, as host or guest, running, requested or starting.
  bool Function()? jamOpen;

  /// Closes what only waits for a Jam (an invitation, the speaker's announcement).
  Future<void> Function()? closeWaiting;

  /// Writes queue and position to disk.
  Future<void> Function()? save;

  var _pending = false;

  Future<void> removed() async {
    _pending = jamOpen?.call() ?? false;
    if (_pending) return;
    await _try('close the waiting Jam', closeWaiting);
    await _stop();
  }

  /// The Jam let go of the app.
  Future<void> jamOver() async {
    if (!_pending) return;
    _pending = false;
    await _stop();
  }

  void reopened() => _pending = false;

  Future<void> _stop() async {
    await _try('pause', _pause);
    await _try('save the queue', save);
    _park();
  }

  Future<void> _try(String what, Future<void> Function()? f) async {
    try {
      await f?.call();
    } on Object catch (e, st) {
      AppLog.w('removed from recents: $what failed', e, st);
    }
  }
}
