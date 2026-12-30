import 'dart:async';
import 'dart:io';

import '../../core/app_log.dart';
import '../../core/fire_and_log.dart';
import '../../data/repositories/track_traits_repository.dart';

typedef Measured = ({double? bpm, double intensity});

/// [running] = there is work and the rules let it go on; [waiting] = it only waits for the user to stop touching.
typedef TraitsRunnerState = ({bool running, bool manual, bool paused, bool waiting});

/// Size and date of a file on disk.
typedef DiskStamp = ({int size, int mtimeMs});

/// Measures tempo and intensity, one song at a time, saved after each (R-426, R-427, R-445). A pass starts on
/// «Misura ora», with at most [smallBatch] reachable songs left, or on charge with the user idle; the rules are
/// checked again between songs, but a batch that started small goes on to its end.
class TraitsRunner {
  TraitsRunner({
    required this.repository,
    required this.measure,
    required this.charging,
    required this.idle,
    this.prepare,
    this.onState,
    this.onUnreachable,
    Future<DiskStamp?> Function(String path)? stamp,
    Future<bool> Function(String path)? canRead,
  }) : _stamp = stamp ?? _diskStamp,
       _canRead = canRead ?? _opens;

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

  /// How many songs are left only because their files cannot be reached now (0 while others are measured).
  final void Function(int count)? onUnreachable;
  final Future<DiskStamp?> Function(String path) _stamp;
  final Future<bool> Function(String path) _canRead;

  static Future<DiskStamp?> _diskStamp(String path) async {
    final s = await FileStat.stat(path);
    return s.type == FileSystemEntityType.notFound
        ? null
        : (size: s.size, mtimeMs: s.modified.millisecondsSinceEpoch);
  }

  static Future<bool> _opens(String path) async {
    try {
      final file = await File(path).open();
      try {
        await file.read(1);
      } finally {
        await file.close();
      }
      return true;
    } on FileSystemException catch (e, st) {
      AppLog.w('file cannot be opened now', e, st);
      return false;
    }
  }

  TraitsRunnerState _state = (running: false, manual: false, paused: false, waiting: false);
  TraitsRunnerState get state => _state;

  /// Songs whose file is absent or cannot be opened (SD card out): left alone until [recheck], a new plug-in or
  /// «Misura ora»; never saved as unreadable.
  final _unreachable = <int>{};

  /// Times [_unreachable] was emptied: what a file looked like before that is not noted after it.
  var _forgets = 0;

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
        if (on && _charging == false) {
          _set(paused: false);
          _forget();
        }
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
    if (!_looping) fireAndLog(_run(), 'measure');
  }

  /// Unreachable files may be back.
  void recheck() {
    _forget();
    poke();
  }

  void measureNow() {
    _forget();
    _set(manual: true, paused: false);
    poke();
  }

  /// Stops after the current song; automatic starts too, until a new plug-in or [measureNow].
  void pause() {
    _set(running: false, manual: false, paused: true, waiting: false);
    _wake();
  }

  Future<void> dispose() async {
    _disposed = true;
    _wake();
    await _sub?.cancel();
  }

  void _forget() {
    _forgets++;
    _unreachable.clear();
    if (!_disposed) onUnreachable?.call(0);
  }

  void _set({bool? running, bool? manual, bool? paused, bool? waiting}) {
    final next = (
      running: running ?? _state.running,
      manual: manual ?? _state.manual,
      paused: paused ?? _state.paused,
      waiting: waiting ?? _state.waiting,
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
      _set(running: false, waiting: false);
    }
  }

  bool get _halted => _disposed || _state.paused;

  Future<void> _pass() async {
    // Left for the next pass: changed while measured, or not saved.
    final failed = <int>{};
    var queue = <PendingMeasure>[];
    var small = false, ready = false;
    while (!_halted) {
      if (queue.isEmpty) {
        queue = [...await repository.pendingSongs(skip: {..._unreachable, ...failed})];
        small = false; // what arrived meanwhile goes through the rules again
        if (queue.isEmpty) {
          _set(manual: false);
          if (!_disposed) onUnreachable?.call(_unreachable.length);
          break;
        }
        continue;
      }
      final next = queue.first;
      var forgets = _forgets;
      final before = await _stamp(next.path);
      if (_halted) break;
      if (before == null) {
        // Asked to look again meanwhile: the same song is looked at once more.
        if (forgets == _forgets) {
          queue.removeAt(0);
          _unreachable.add(next.id);
        }
        continue;
      }
      if (!(_state.manual || small || (_charging == true && idle()))) {
        small = await _isSmall(failed);
        if (_halted) break;
        if (!small) {
          if (_charging != true) {
            onUnreachable?.call(0); // songs that can be measured are left
            break;
          }
          _set(running: true, waiting: true);
          // No queries here: only the clock and the charger can change the answer.
          while (!_halted && !_state.manual && _charging == true && !idle()) {
            await _sleep();
          }
          _set(waiting: false);
        }
        continue;
      }
      _set(running: true);
      onUnreachable?.call(0);
      if (!ready) {
        await prepare?.call();
        ready = true;
      }
      Measured? result;
      Object? error;
      try {
        result = await measure(next.path);
      } on Object catch (e, st) {
        AppLog.w('song ${next.id} not measured', e, st);
        error = e;
      }
      if (_disposed) break;
      queue.removeAt(0);
      forgets = _forgets;
      final after = await _stamp(next.path);
      final gone = after == null || (error != null && !await _canRead(next.path));
      if (_disposed) break;
      if (gone) {
        if (forgets == _forgets) _unreachable.add(next.id);
        continue;
      }
      // Rewritten meanwhile: neither the result nor the error is of this file.
      if (after != before) {
        failed.add(next.id);
        continue;
      }
      try {
        if (result != null) {
          await repository.saveMeasure(next, bpm: result.bpm, intensity: result.intensity);
        } else {
          await repository.saveMeasureError(next, '$error');
        }
      } on Object catch (e, st) {
        AppLog.w('measure of song ${next.id} not saved', e, st);
        failed.add(next.id);
      }
    }
    _set(running: false, waiting: false);
  }

  /// At most [smallBatch] reachable songs left. Reads only as far as needed to know.
  Future<bool> _isSmall(Set<int> failed) async {
    final seen = {..._unreachable, ...failed};
    var n = 0;
    while (!_disposed) {
      final block = await repository.pendingSongs(skip: seen);
      if (block.isEmpty) return true;
      for (final song in block) {
        seen.add(song.id);
        final forgets = _forgets;
        final stamp = await _stamp(song.path);
        if (_halted) return false;
        if (stamp == null) {
          if (forgets == _forgets) _unreachable.add(song.id);
        } else if (++n > smallBatch) {
          return false;
        }
      }
    }
    return false;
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
