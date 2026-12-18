import 'dart:async';

import 'audio_backend.dart';

/// Calls [onTick] every [period] until the timer is cancelled (replaced in
/// tests by one that ticks by hand).
typedef RampTicker = Timer Function(Duration period, void Function() onTick);

/// The 0.5 s volume ramp at the trim points (R-387): up from the start point,
/// down before the end point. Driven by the playing position; the ramp itself
/// runs on the engine's [RampTicker]. Every track change, pause, seek and stop
/// goes through [arm] or [reset], so the factor never stays below 1.
class TrimFade {
  TrimFade(this._ticker, this._onFactor);

  static const length = Duration(milliseconds: 500);
  static const steps = 10;

  final RampTicker _ticker;
  final void Function(double factor) _onFactor;
  Clip? _clip;
  bool _inPending = false;
  bool _outStarted = false;
  Timer? _timer;

  /// A new track starts: with a start point it begins silent and ramps up on
  /// the first position ([fadeIn] false for a track already faded in by the
  /// crossfade).
  void arm(Clip? clip, {bool fadeIn = true}) {
    _cancel();
    _clip = clip;
    _inPending = fadeIn && clip != null && clip.startMs > 0;
    _outStarted = false;
    _onFactor(_inPending ? 0 : 1);
  }

  /// Pause, seek, stop, crossfade start: back to full volume. Position events
  /// re-evaluate the end ramp.
  void reset() {
    _cancel();
    _inPending = false;
    _outStarted = false;
    _onFactor(1);
  }

  /// [length] is the played part's duration. [crossfadeNext]: the end will be
  /// a crossfade, which wins over the trim ramp. [playing]: the start ramp waits for it.
  void onPosition(Duration p, Duration? length, double speed,
      {bool crossfadeNext = false, bool playing = true}) {
    final clip = _clip;
    if (clip == null) return;
    if (_inPending) {
      if (!playing) return; // loaded paused: the ramp waits for the sound
      _inPending = false;
      _ramp(0, 1, TrimFade.length, speed);
      return;
    }
    if (_outStarted || crossfadeNext || clip.endMs == null || length == null) return;
    final remaining = length - p;
    if (remaining <= Duration.zero || remaining > TrimFade.length * speed) return;
    _outStarted = true;
    _ramp(1, 0, remaining, speed);
  }

  void _ramp(double from, double to, Duration media, double speed) {
    _cancel();
    final wallMs = (media.inMilliseconds / speed).round();
    var step = 0;
    _onFactor(from);
    _timer = _ticker(Duration(milliseconds: wallMs < steps ? 1 : wallMs ~/ steps), () {
      step++;
      final t = (step / steps).clamp(0.0, 1.0);
      _onFactor(from + (to - from) * t);
      if (step >= steps) _cancel();
    });
  }

  void _cancel() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() => _cancel();
}
