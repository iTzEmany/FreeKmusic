import 'equalizer.dart';

enum BackendState { idle, loading, ready, playing, paused, completed, error }

class BackendException implements Exception {
  const BackendException(this.message,
      {this.fileMissing = false, this.expired = false, this.interrupted = false});

  final String message;
  final bool fileMissing;

  /// A stream address that was refused (HTTP 403/410): it can be asked again.
  final bool expired;

  /// The load was cut by another request on the player: the file is not at fault.
  final bool interrupted;

  @override
  String toString() => 'BackendException: $message';
}

/// The part of a file that is played: from [startMs] to [endMs] (null: to the
/// end of the file). Positions and durations the backend reports are relative
/// to [startMs].
class Clip {
  const Clip({required this.startMs, this.endMs});

  final int startMs;
  final int? endMs;

  @override
  bool operator ==(Object other) =>
      other is Clip && other.startMs == startMs && other.endMs == endMs;

  @override
  int get hashCode => Object.hash(startMs, endMs);

  @override
  String toString() => 'Clip($startMs..$endMs)';
}

abstract class AudioBackend {
  Stream<Duration> get position;
  Stream<Duration?> get duration;
  Stream<BackendState> get state;

  /// Throws [BackendException] when the file cannot be played.
  Future<void> load(String filePath, {Clip? clip});

  /// Streams from [uri] (Jam: another device on the LAN). Same errors as [load].
  Future<void> loadUri(Uri uri,
      {Map<String, String> headers = const {}, Clip? clip});

  /// The «now playing» text of a live stream (ICY), null where the stream or
  /// the platform gives none.
  Stream<String?> get streamTitle;
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> seek(Duration position);
  Future<void> setVolume(double volume);

  /// Playback rate (1.0 = normal), used by the Jam to absorb small drifts.
  Future<void> setSpeed(double speed);

  /// The equalizer of this backend, or null where there is none (desktop, the
  /// Jam's player, previews).
  Equalizer? get equalizer;

  /// Current position read on demand (not from the throttled stream).
  Duration get positionNow;
  Future<void> dispose();
}

/// A backend that can hold the next track ready, so the change from one to the
/// other needs no new load: either a seamless join (gapless) or an overlap
/// (crossfade). The queue stays the only authority on the order: the backend
/// plays what it is given and says when it moved on.
abstract class GaplessCapable {
  /// Prepares [path] to follow the current track (null: nothing follows), at
  /// [volume] once it is playing. A new call replaces the previous one.
  /// [overlap] says whether the two tracks may play over each other (a
  /// crossfade) or must simply follow one another.
  Future<void> setNext(String? path,
      {double volume = 1.0, bool overlap = true, Clip? clip});

  /// Fires when playback has moved on to the track given to [setNext].
  Stream<void> get advanced;

  /// Silences the player and drops what follows, but keeps its native side
  /// alive for the next load. Unlike `stop`, which on Android tears the native
  /// player down and builds a new one (with a new audio effect) at the next
  /// load: done at every track change it exhausts the system's audio effects.
  Future<void> park();
}
