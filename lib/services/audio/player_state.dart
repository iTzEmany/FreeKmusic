import '../../data/db/app_database.dart';
import 'audio_backend.dart';
import 'load_state.dart';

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

  int lengthOf(Track t) => t.durationMs > 0 ? t.durationMs : (duration?.inMilliseconds ?? 0);
}
