import 'dart:async';

import '../../core/app_log.dart';
import '../../core/audio/audio_prefs.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart';
import 'audio_backend.dart';
import 'crossfade_engine.dart';
import 'load_state.dart';
import 'next_window.dart';
import 'player_state.dart';

/// How tracks follow each other (plain, gapless, crossfade) and the backend's window of the next
/// track: made again when the queue, the volume or the way of joining changes. Knows nothing of the handler.
class WindowControl {
  WindowControl({
    required this.window,
    required this.backend,
    required this.ps,
    required this.ls,
    required this.resolve,
    required this.volumeFor,
  });

  final NextWindow? window;
  final AudioBackend backend;
  final PlayerState ps;
  final LoadState ls;
  final Future<({Track track, String path})?> Function(int id) resolve;
  final double Function(Track next) volumeFor;

  TransitionMode transition = TransitionMode.normal;

  /// In the crossfade, tracks of the same album follow each other plainly.
  bool _plainInAlbum = false;
  int _crossfadeSeconds = 6;

  /// Sleep timer "end of track": the next track is loaded but not started.
  bool _pauseAtTrackEnd = false;
  bool get pauseAtTrackEnd => _pauseAtTrackEnd;
  set pauseAtTrackEnd(bool value) {
    _pauseAtTrackEnd = value;
    refreshSoon(); // nothing may follow on its own
  }

  /// Fires when [pauseAtTrackEnd] has been honoured (or playback ended with
  /// it on), so the sleep timer can clear its state.
  final pausedAtTrackEnd = StreamController<void>.broadcast();

  /// Reads and clears [pauseAtTrackEnd]: the track end that asks stops there.
  bool takePauseAtTrackEnd() {
    final stay = _pauseAtTrackEnd;
    _pauseAtTrackEnd = false;
    return stay;
  }

  /// Makes the window again, without waiting.
  void refreshSoon() => unawaited(refresh());

  /// The backend's window of the next track is stale: made again.
  void changed() {
    window?.invalidate();
    refreshSoon();
  }

  /// The file of what follows may arrive while the current track plays (R-80), or move
  /// (a download): a library track in the window stays, a cached one is looked up again.
  void onPhases() {
    final next = window?.track;
    if (ps.current == null || (next != null && !isStreamTrack(next)) || ls.loadBusy || ls.waitingStream) return;
    changed();
  }

  /// The next track is announced with its own volume: tell the backend again.
  void volumeChanged() {
    if (window == null || window!.track == null || transition != TransitionMode.crossfade) {
      return; // only a crossfade plays the next track before its turn
    }
    changed();
  }

  Future<void> refresh() async {
    final w = window;
    final current = ps.current;
    if (current == null || w == null) return;
    try {
      await w.refresh(
        current,
        enabled: transition != TransitionMode.normal && !_pauseAtTrackEnd,
        volumeFor: volumeFor,
        overlap: (a, b) =>
            transition == TransitionMode.crossfade &&
            !(_plainInAlbum &&
                a.albumKey == b.albumKey &&
                // Online entries have no album key: two of them are not «the same album».
                (a.albumKey.isNotEmpty || (!isStreamTrack(a) && !isStreamTrack(b)))),
        resolve: resolve,
      );
    } on Object catch (e, st) {
      AppLog.w('could not prepare the next track', e, st);
    }
  }

  /// Chooses how tracks follow each other. Takes effect from the next join.
  Future<void> setTransition(TransitionMode mode, {bool plainInAlbum = false, int crossfadeSeconds = 6}) async {
    if (mode == transition && plainInAlbum == _plainInAlbum && crossfadeSeconds == _crossfadeSeconds) return;
    transition = mode;
    _plainInAlbum = plainInAlbum;
    _crossfadeSeconds = crossfadeSeconds;
    final engine = backend;
    if (engine is CrossfadeEngine) {
      engine.crossfade = mode == TransitionMode.crossfade ? Duration(seconds: crossfadeSeconds) : null;
    }
    window?.invalidate();
    await refresh();
  }
}
