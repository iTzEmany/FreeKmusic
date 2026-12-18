import 'package:codecore/data/repositories/track_trim.dart';
import '../../data/db/app_database.dart';
import 'audio_backend.dart';
import 'load_state.dart';
import 'track_clip.dart';

/// What the player knows about the track now playing, shared by the handler and its collaborators
/// (like [LoadState], a plain holder: the collaborators read and write it, none owns the others).
class PlayerState {
  BackendState backend = BackendState.idle;
  Duration position = Duration.zero;
  Duration? duration;
  Track? current;

  /// Tap-to-first-sound timing of the load in flight (logged once, see `PlaybackEvents.onPosition`).
  LoadTiming? timing;
  bool playCounted = false;

  /// Playback speed, kept so every new track gets it again.
  double speed = 1.0;

  /// The list playback was started from (a playlist, an album, the search results…): «Svuota»
  /// builds what follows again from it. Null: none.
  List<int>? source;

  /// The part of the current file that plays; null: all of it (no trim, or «Ascolta intero»).
  Clip? clip;

  /// Length of what plays of [t]: for the current track the part [clip] names, else the trimmed part.
  int lengthOf(Track t) {
    final played = t.id == current?.id
        ? (t.durationMs > 0 && clip != null ? clipLengthMs(clip!, t.durationMs) : (clip == null ? t.durationMs : 0))
        : playedDurationMs(t);
    return played > 0 ? played : (duration?.inMilliseconds ?? 0);
  }

  /// How far ahead of the played part's own timeline the position is: «Ascolta intero» of a trimmed track
  /// reports the file's time, and a restart opens the part (D-1062), so the saved position drops its start.
  Duration wholePlayShift(int? fullId) {
    final t = current;
    return t != null && clip == null && fullId == t.id ? Duration(milliseconds: t.trimStartMs ?? 0) : Duration.zero;
  }
}
