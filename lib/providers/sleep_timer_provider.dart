import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';

import '../services/jam/jam_models.dart';
import 'jam_providers.dart';
import 'player_providers.dart';
import 'player_streams.dart' show audioHandlerProvider;

class SleepTimerState {
  const SleepTimerState({this.endsAt, this.atTrackEnd = false, this.asleep = false});

  final DateTime? endsAt;
  final bool atTrackEnd;

  /// Ran out in a Jam: this phone stays silent until it is out of it.
  final bool asleep;

  bool get active => endsAt != null || atTrackEnd || asleep;
}

/// Pauses playback after N minutes (with a short fade-out) or at the end of
/// the current track. In a Jam it stops only this phone.
class SleepTimerNotifier extends Notifier<SleepTimerState> {
  static const fadeDuration = Duration(seconds: 5);
  static const _fadeSteps = 25;

  /// Asleep, the exit is asked again this often.
  static const retryEvery = Duration(seconds: 3);

  /// How long a phone that left is still watched: another output's older command can bring it back.
  static const leftGrace = Duration(seconds: 10);

  Timer? _timer, _fade, _retry, _left;
  var _sending = false;

  /// Gives back the volume the running fade, or «asleep», took down.
  void Function()? _restore;

  @override
  SleepTimerState build() {
    ref.onDispose(_cancelTimers);
    // «End of track» is over once the handler has stopped at it.
    final sub = ref
        .read(audioHandlerProvider)
        .pausedAtTrackEnd
        .listen((_) {
      if (state.atTrackEnd) state = const SleepTimerState();
    });
    ref.onDispose(sub.cancel);
    // A timer belongs to what was playing: a Jam starting or ending, or this phone
    // no longer being an output, drops it.
    ref.listen(jamProvider.select((s) => s.active), (_, _) => cancel());
    ref.listen(jamOutputHereProvider, (was, here) {
      if (was == true && !here && !state.asleep) cancel();
    });
    ref.listen<JamState?>(jamProvider.select((s) => s.jam), _onJam);
    return const SleepTimerState();
  }

  void _cancelTimers() {
    for (final t in [_timer, _fade, _retry, _left]) {
      t?.cancel();
    }
    _timer = _fade = _retry = _left = null;
  }

  void startMinutes(int minutes) {
    cancel();
    final total = Duration(minutes: minutes);
    state = SleepTimerState(endsAt: DateTime.now().add(total));
    _timer = Timer(
      total > fadeDuration ? total - fadeDuration : Duration.zero,
      _startFade,
    );
  }

  void startAtTrackEnd() {
    cancel();
    if (ref.read(jamProvider).active) {
      ref.read(jamProvider.notifier).beforeTrackEnded = _expireJamTrack;
    } else {
      ref.read(audioHandlerProvider).pauseAtTrackEnd = true;
    }
    state = const SleepTimerState(atTrackEnd: true);
  }

  void cancel() {
    _cancelTimers();
    final restore = _restore;
    _restore = null;
    restore?.call();
    if (state.asleep) ref.read(jamProvider.notifier).onUserSound = null;
    final h = ref.read(audioHandlerProvider);
    h.pauseAtTrackEnd = false;
    state = const SleepTimerState();
  }

  /// This phone's Jam track ran out.
  Future<void> _expireJamTrack() async {
    if (!state.atTrackEnd) return;
    await _fallAsleep();
  }

  /// The time ran out in a Jam: silent, and out of the outputs (or the Jam paused) for good.
  Future<void> _fallAsleep() async {
    final jam = ref.read(jamProvider.notifier);
    _restore = jam.endFade;
    jam.onUserSound = cancel;
    state = const SleepTimerState(asleep: true);
    if (!jam.playsHere) return cancel();
    _retry = Timer.periodic(retryEvery, (_) => _enforce());
    await _leave();
  }

  Future<void> _leave() async {
    if (_sending) return;
    _sending = true;
    final jam = ref.read(jamProvider.notifier);
    try {
      await jam.setFade(0);
      await jam.sleepNow();
    } on Object catch (e, st) {
      AppLog.w('sleep timer: could not stop this phone', e, st);
    } finally {
      _sending = false;
    }
  }

  /// Ends «asleep» once nothing can sound here, else asks to get out again.
  void _enforce() {
    if (!state.asleep) return;
    if (!(ref.read(jamProvider).jam?.playing ?? false)) return cancel();
    if (!ref.read(jamProvider.notifier).playsHere) {
      _left ??= Timer(leftGrace, cancel);
      return;
    }
    _left?.cancel();
    _left = null;
    _leave(); // catches its own errors
  }

  /// With several outputs another one may report the end first and the Jam moves on
  /// before this phone's player completes.
  void _onJam(JamState? prev, JamState? next) {
    if (state.asleep) return _enforce();
    final was = prev?.current;
    if (!state.atTrackEnd || prev == null || was == null || next == null) return;
    if (was.durationMs <= 0) return;
    final moved = next.current?.id != was.id || (next.positionMs == 0 && next.positionAt != prev.positionAt);
    if (!moved) return;
    final at = prev.positionAtTime(ref.read(jamProvider.notifier).jamNowMs());
    if (at < was.durationMs - 3000) return;
    _expireJamTrack().catchError((Object e, StackTrace st) => AppLog.w('sleep timer: could not stop this phone', e, st));
  }

  void _startFade() {
    if (ref.read(jamProvider).active) {
      // Only this phone's player: the shared volume is everybody's.
      final jam = ref.read(jamProvider.notifier);
      _restore = jam.endFade;
      _ramp(jam.setFade, _fallAsleep);
      return;
    }
    final h = ref.read(audioHandlerProvider);
    final original = ref.read(volumeProvider);
    _restore = () {
      h.setVolume(original).catchError((Object e, StackTrace st) => AppLog.w('sleep timer: volume not restored', e, st));
    };
    _ramp((g) => h.setVolume(original * g), () async {
      await h.pause();
      await h.setVolume(original);
      _restore = null;
      state = const SleepTimerState();
    });
  }

  void _ramp(Future<void> Function(double gain) gain, Future<void> Function() done) {
    var step = 0;
    final interval = Duration(
      milliseconds: fadeDuration.inMilliseconds ~/ _fadeSteps,
    );
    _fade = Timer.periodic(interval, (t) async {
      step++;
      if (step < _fadeSteps) {
        await gain(1 - step / _fadeSteps);
        return;
      }
      t.cancel();
      _fade = null;
      await done();
    });
  }
}

final sleepTimerProvider =
    NotifierProvider<SleepTimerNotifier, SleepTimerState>(
      SleepTimerNotifier.new,
    );
