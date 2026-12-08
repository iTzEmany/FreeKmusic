import 'dart:async';
import 'dart:math' as math;

import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart';
import 'audio_backend.dart';

/// The base volume, ReplayGain normalization and the playback speed of the player.
/// Knows nothing of the handler: it gets what it needs through the constructor.
class VolumeControl {
  VolumeControl({required this.backend, required this.windowVolumeChanged});

  final AudioBackend backend;

  /// A crossfade announces the next track with its own volume: told again.
  final void Function() windowVolumeChanged;

  double base = 1.0;
  bool normalize = false;
  double _gain = 1.0;
  final changes = StreamController<double>.broadcast();
  final requests = StreamController<double>.broadcast();

  /// Volume asked from outside the app (MPRIS): the UI owner applies it so
  /// the slider and the saved setting follow.
  void request(double v) {
    if (requests.hasListener) {
      requests.add(v);
    } else {
      unawaited(set(v));
    }
  }

  Future<void> set(double v) {
    base = v.clamp(0, 1).toDouble();
    changes.add(base);
    windowVolumeChanged();
    return _apply();
  }

  /// ReplayGain: scale the volume down for loud tracks (never above 1.0).
  Future<void> setNormalize(bool enabled) {
    normalize = enabled;
    windowVolumeChanged();
    return _apply();
  }

  /// A new track enters: its gain (a stream has none).
  void enterTrack(Track t) {
    _gain = isStreamTrack(t) ? 1.0 : gainFactor(t.replayGainDb);
    if (normalize) unawaited(_apply());
  }

  /// The volume [t] plays at: the base one, scaled by its gain when normalizing.
  double volumeFor(Track t) =>
      (base * (normalize && !isStreamTrack(t) ? gainFactor(t.replayGainDb) : 1.0)).clamp(0, 1).toDouble();

  static double gainFactor(double? db) => db == null ? 1.0 : (db >= 0 ? 1.0 : math.exp(db / 20 * math.ln10));

  Future<void> _apply() => backend.setVolume((base * (normalize ? _gain : 1.0)).clamp(0, 1));
}
