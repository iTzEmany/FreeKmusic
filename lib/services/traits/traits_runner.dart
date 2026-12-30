import 'dart:async';
import 'dart:io';

import '../../core/app_log.dart';
import '../../data/repositories/track_traits_repository.dart';

typedef Measured = ({double? bpm, double intensity});

/// [running] = there is work and the rules let it go on (also while it waits for the user to stop touching).
typedef TraitsRunnerState = ({bool running, bool manual, bool paused});

/// Measures tempo and intensity, one song at a time, saved after each (R-426, R-427, R-445). A pass starts on
/// «Misura ora», with at most [smallBatch] songs left, or on charge with the user idle; the rules are checked
/// again between songs.
class TraitsRunner {
  TraitsRunner({
    required this.repository,
    required this.measure,
    required this.charging,
    required this.idle,
    this.prepare,
    this.onState,
    bool Function(String path)? exists,
  }) : _exists = exists ?? ((p) => File(p).existsSync());

  static const smallBatch = 20;
  static const idleSpan = Duration(seconds: 5);
  static const _poll = Duration(seconds: 1);

  final TrackTraitsRepository repository;
  final Future<Measured> Function(String path) measure;

  /// The current value first, then each change; a computer is always charging.
  final Stream<bool> charging;

  /// The user has left the app alone for [idleSpan].
  final bool Function() idle;

  /// Loads what [measure] needs: a failure here is not the song's fault, nothing is saved.
  final Future<void> Function()? prepare;
  final void Function(TraitsRunnerState state)? onState;
  final bool Function(String path) _exists;

  TraitsRunnerState _state = (running: false, manual: false, paused: false);
  TraitsRunnerState get state => _state;

  StreamSubscription<bool>? _sub;
  bool? _charging;
  bool _started = false, _disposed = false, _looping = false, _again = false;
  Timer? _timer;
  Completer<void>? _sleeping;

  void start() {
    if (_started || _disposed) return;
    _started = true;
    _sub = charging.listen(
      (on) {
        // A new plug-in ends a «Pausa».
        if (on && _charging == false) _set(paused: false);
        _charging = on;
        poke();
      },
      onError: (Object e, StackTrace st) => AppLog.w('charging state unknown', e, st),
    );
    poke();
  }

  /// Songs or the charger changed: look at the rules again.
  void poke() {
    if (!_started || _disposed) return;
    _again = true;
    _wake();
    if (!_looping) unawaited(_run());
  }

  void measureNow() {
    _set(manual: true, paused: false);
    poke();
  }

  /// Stops after the current song; automatic starts too, until a new plug-in or [measureNow].
  void pause() {
    _set(running: false, manual: false, paused: true);
    _wake();
  }

  Future<void> dispose() async {
    _disposed = true;
    _wake();
    await _sub?.cancel();
  }

  void _set({bool? running, bool? manual, bool? paused}) {
    final next = (
      running: running ?? _state.running,
      manual: manual ?? _state.manual,
      paused: paused ?? _state.paused,
    );
    if (next == _state || _disposed) return;
    _state = next;
    onState?.call(next);
  }

  Future<void> _run() async {
    _looping = true;
    try {
      while (_again && !_disposed) {
        _again = false;
        await _pass();
      }
    } on Object catch (e, st) {
      AppLog.w('measuring stopped, will try again at the next change', e, st);
      _set(manual: false);
    } finally {
      _looping = false;
      _set(running: false);
    }
  }

  Future<void> _pass() async {
    // Absent files (SD card out): left alone for this pass, never saved as unreadable.
    final skip = <int>{};
    var ready = false;
    while (!_disposed && !_state.paused) {
      final next = await repository.nextPending(skip: skip);
      if (next == null) {
        _set(manual: false);
        break;
      }
      final free = _state.manual || await repository.pendingCount() - skip.length <= smallBatch;
      if (!free && _charging != true) break;
      if (!_exists(next.path)) {
        skip.add(next.id);
        continue;
      }
      if (_disposed || _state.paused) break;
      _set(running: true);
      if (!free && !idle()) {
        await _sleep();
        continue;
      }
      if (!ready) {
        await prepare?.call();
        ready = true;
      }
      Measured? result;
      Object? error;
      try {
        result = await measure(next.path);
      } on Object catch (e, st) {
        if (!_exists(next.path)) {
          skip.add(next.id);
          continue;
        }
        AppLog.w('song ${next.id} not measured', e, st);
        error = e;
      }
      if (_disposed) break;
      try {
        if (result != null) {
          await repository.saveMeasure(next, bpm: result.bpm, intensity: result.intensity);
        } else {
          await repository.saveMeasureError(next, '$error');
        }
      } on Object catch (e, st) {
        AppLog.w('measure of song ${next.id} not saved', e, st);
        skip.add(next.id);
      }
    }
    _set(running: false);
  }

  Future<void> _sleep() {
    final done = _sleeping = Completer<void>();
    _timer = Timer(_poll, _wake);
    return done.future;
  }

  void _wake() {
    _timer?.cancel();
    final s = _sleeping;
    _sleeping = null;
    s?.complete();
  }
}
