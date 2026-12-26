import '../../core/app_log.dart';

/// What «removed from the recents» does (Android, D-1150): the place is saved and the audio
/// service ends. With a Jam on it waits for its end, or for the app to be opened again.
class TaskRemoval {
  TaskRemoval({required this._pause, required this._park});

  final Future<void> Function() _pause;
  final void Function() _park;

  /// A Jam, as host or guest, running, requested or starting, or a request waiting.
  bool Function()? jamOpen;

  /// Closes what only waits for a Jam (an invitation, the speaker's announcement).
  Future<void> Function()? closeWaiting;

  /// Writes queue and position to disk.
  Future<void> Function()? save;

  var _pending = false;
  var _opened = 0; // bumped by [reopened]: a stop already under way is abandoned

  Future<void> removed() async {
    final opened = _opened;
    _pending = jamOpen?.call() ?? false;
    if (_pending) return;
    await _try('close the waiting Jam', closeWaiting);
    await _stop(opened);
  }

  /// The Jam let go of the app.
  Future<void> jamOver() async {
    if (!_pending) return;
    _pending = false;
    await _stop(_opened);
  }

  void reopened() {
    _pending = false;
    _opened++;
  }

  /// What was waited for was answered or gave up: stops unless a Jam is still open.
  Future<void> recheck() async {
    if (_pending) await removed();
  }

  Future<void> _stop(int opened) async {
    if (opened != _opened) return;
    await _try('pause', _pause);
    if (opened != _opened) return;
    await _try('save the queue', save);
    if (opened == _opened) _park();
  }

  Future<void> _try(String what, Future<void> Function()? f) async {
    try {
      await f?.call();
    } on Object catch (e, st) {
      AppLog.w('removed from recents: $what failed', e, st);
    }
  }
}
