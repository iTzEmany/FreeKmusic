import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';

import '../services/jam/jam_models.dart';
import 'jam_providers.dart';
import 'player_providers.dart';
import 'player_streams.dart' show audioHandlerProvider;

class SleepTimerState {
  const SleepTimerState({this.endsAt, this.atTrackEnd = false});

  final DateTime? endsAt;
  final bool atTrackEnd;

  bool get active => endsAt != null || atTrackEnd;
}

/// Pauses playback after N minutes (with a short fade-out) or at the end of
/// the current track. In a Jam it stops only this phone.
class SleepTimerNotifier extends Notifier<SleepTimerState> {
  static const fadeDuration = Duration(seconds: 5);
  static const _fadeSteps = 25;

  Timer? _timer;
  Timer? _fade;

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
      if (was == true && !here) cancel();
    });
    ref.listen<JamState?>(jamProvider.select((s) => s.jam), _onJam);
    return const SleepTimerState();
  }

  void _cancelTimers() {
    _timer?.cancel();
    _fade?.cancel();
    _timer = null;
    _fade = null;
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
    if (_fade != null && ref.read(jamProvider).jam != null) ref.read(jamProvider.notifier).endFade();
    _cancelTimers();
    final h = ref.read(audioHandlerProvider);
    h.pauseAtTrackEnd = false;
    state = const SleepTimerState();
  }

  /// This phone's Jam track ran out.
  Future<void> _expireJamTrack() async {
    if (!state.atTrackEnd) return;
    state = const SleepTimerState();
    await ref.read(jamProvider.notifier).sleepNow();
  }

  /// With several outputs another one may report the end first and the Jam moves on
  /// before this phone's player completes.
  void _onJam(JamState? prev, JamState? next) {
    final was = prev?.current;
    if (!state.atTrackEnd || prev == null || was == null || next == null) return;
    if (!prev.synced || was.durationMs <= 0) return;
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
      _ramp(jam.setFade, () async {
        state = const SleepTimerState();
        await jam.sleepNow();
      });
      return;
    }
    final h = ref.read(audioHandlerProvider);
    final original = ref.read(volumeProvider);
    _ramp((g) => h.setVolume(original * g), () async {
      await h.pause();
      await h.setVolume(original);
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
