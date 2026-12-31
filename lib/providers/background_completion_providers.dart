/// Android: keeps the library completion going away from the screen (D-1554, D-1555): the foreground
/// service while the app is left, the charge job while it is closed.
library;

import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/fire_and_log.dart';
import '../core/platform.dart' show isAndroid;
import '../l10n/l10n_for.dart';
import '../services/android/background_work_bridge.dart';
import '../data/settings/settings_store.dart' show AppSettings;
import 'enrich_completer_providers.dart';
import 'library_providers.dart' show scanStateProvider;
import 'online_providers.dart' show autoParts;
import 'player_streams.dart' show isPlayingProvider;
import 'settings_providers.dart';
import 'startup_providers.dart' show enrichCompleterStartProvider;

final backgroundWorkProvider = Provider<BackgroundWorkBridge>((ref) {
  final bridge = BackgroundWorkBridge();
  ref.onDispose(() => fireAndLog(bridge.dispose(), 'background bridge closed'));
  return bridge;
});

/// Watched from the app's root (and by `main` in a headless start); does nothing elsewhere than Android.
final backgroundCompletionProvider = Provider<void>((ref) {
  if (!isAndroid) return;
  ref.watch(enrichCompleterStartProvider); // the completer's own triggers and wiring
  final controller = _BackgroundCompletion(ref);
  ref.onDispose(controller.dispose);
});

/// How often a running service is told it still runs: its WakeLock lasts 30 minutes.
const _renewEvery = Duration(minutes: 10);

/// How long the service stays without a network: once stopped in the background it cannot start again.
const _networkGrace = Duration(minutes: 10);

/// The switch is on and there is a part to complete (D-1556).
bool _enabled(AppSettings s) => s.backgroundEnrich && autoParts(s).isNotEmpty;

class _BackgroundCompletion {
  _BackgroundCompletion(this.ref)
    : bridge = ref.read(backgroundWorkProvider),
      completer = ref.read(enrichCompleterProvider.notifier) {
    completer.onSettled = _sync;
    ref.listen(appLifecycleProvider, (_, s) => _onLifecycle(s));
    ref.listen(enrichCompleterProvider.select((s) => s.paused), (_, p) => _pausedChanged(p));
    ref.listen(enrichCompleterProvider, (_, _) => _sync());
    ref.listen(isPlayingProvider.select((s) => s.value), (_, _) => _sync());
    ref.listen(settingsProvider.select(_enabled), (_, on) => _switched(on));
    // Songs added: the job may be on its slow period.
    ref.listen(scanStateProvider.select((s) => s.running), (was, now) {
      if (was == true && !now) _reschedule();
    });
    _events = bridge.events.listen(_onEvent);
    _listenBattery();
    _window(ref.read(appLifecycleProvider));
    _schedule(_on);
    _askForJob();
  }

  final Ref ref;
  final BackgroundWorkBridge bridge;
  final EnrichCompleterNotifier completer;
  late final StreamSubscription<BackgroundWorkEvent> _events;
  StreamSubscription<BatteryStatus>? _batterySub;

  bool _service = false, _job = false, _headless = false, _finishing = false;
  BatteryStatus? _battery;
  (String, int, int, bool)? _shown;
  (String, int, int)? _noticed;
  Timer? _renew, _grace;
  bool _graceOver = false, _windowGone = true;

  void dispose() {
    fireAndLog(_events.cancel(), 'background events closed');
    _stopBattery();
    _stopTimers();
  }

  void _stopTimers() {
    _renew?.cancel();
    _grace?.cancel();
    _renew = _grace = null;
    _graceOver = false;
  }

  bool get _paused => ref.read(enrichCompleterProvider).paused;

  bool get _on => _enabled(ref.read(settingsProvider)) && !_paused;

  /// No charge job while paused, so that none undoes it.
  void _pausedChanged(bool paused) {
    fireAndLog(ref.read(settingsStoreProvider).writeEnrichPaused(paused), 'pause not saved');
    if (paused) return _schedule(false);
    _reschedule();
  }

  /// A window opening anew (never a job's process) ends «Pausa».
  void _window(AppLifecycleState? s) {
    if (s == AppLifecycleState.detached) _windowGone = true;
    if (s != AppLifecycleState.resumed || !_windowGone) return;
    _windowGone = false;
    if (_paused) fireAndLog(completer.resume(), 'completion resumed by opening the app');
  }

  void _reschedule() {
    if (_on) _schedule(true);
  }

  /// Off: the service and a running job stop at once; the run goes on only as it would without them.
  void _switched(bool on) {
    if (on) return _schedule(true);
    if (_service) {
      _releaseService();
      fireAndLog(bridge.stop(), 'completion service stop');
    }
    if (_job) {
      _job = false;
      _flushLog();
      _publish();
      fireAndLog(bridge.jobDone(more: false), 'charge job done');
    }
    _schedule(false);
    _recheck();
  }

  void _stopBattery() {
    final sub = _batterySub;
    if (sub != null) fireAndLog(sub.cancel(), 'battery closed');
  }

  void _schedule(bool on) =>
      fireAndLog(on && !_paused ? bridge.scheduleChargeJob() : bridge.cancelChargeJob(), 'charge job');

  void _listenBattery() {
    _stopBattery();
    _batterySub = bridge.battery.listen((b) {
      final was = _power.powered;
      _battery = b;
      _publish();
      if (_away) {
        _sync(); // the charger matters below the level too
        if (_power.powered != was) _recheck();
      }
    }, onError: (Object e, StackTrace st) => AppLog.w('battery not read', e, st));
  }

  BackgroundPower get _power => BackgroundPower(held: _service, job: _job, headless: _headless, battery: _battery);

  void _publish() => ref.read(backgroundPowerProvider.notifier).set(_power);

  void _recheck() => fireAndLog(completer.recheck(), 'enrich recheck');

  bool get _away => switch (ref.read(appLifecycleProvider)) {
    AppLifecycleState.hidden || AppLifecycleState.paused || AppLifecycleState.detached => true,
    null => _headless,
    _ => false,
  };

  bool get _allowed =>
      _on &&
      ((ref.read(isPlayingProvider).value ?? false) || _power.powered);

  /// Something to do now or soon, that no rule forbids. A lone genre retry is waited for on charge only.
  bool get _wanted =>
      _allowed &&
      completer.busy &&
      !completer.ruledOut &&
      !(completer.onlyRetryLeft && !(_battery?.charging ?? false));

  void _onLifecycle(AppLifecycleState? s) {
    _window(s);
    // The activity brings the channels a process started by widget or media button lacked.
    if (s == AppLifecycleState.resumed && _battery == null) {
      _listenBattery();
      _reschedule();
    }
    final leaving = s == AppLifecycleState.hidden || s == AppLifecycleState.paused;
    if (leaving) {
      fireAndLog(
        completer.anyDue().then((due) {
          if (due && ref.mounted) _reschedule();
        }),
        'charge job on leaving',
      );
    }
    // Only here: later than the moment of leaving, Android 12+ refuses the start.
    if (leaving && !_service && _wanted) {
      fireAndLog(_startService(), 'completion service');
    } else {
      _sync();
    }
  }

  Future<void> _startService() async {
    // Held before the answer: the completer looks at it while the start is on its way.
    _service = true;
    _publish();
    final state = ref.read(enrichCompleterProvider);
    final l = l10nFor(ref.read(settingsProvider).language);
    _shown = null;
    final ok = await bridge.start(_line(state).$1, title: 'FreeKmusic', pauseLabel: l.pause);
    if (!ref.mounted) return;
    AppLog.i(ok ? 'completion: service on' : 'completion: service refused');
    if (ok) return _sync(); // the progress bar, or a stop if it is no longer wanted
    _releaseService();
    _recheck();
  }

  void _flushLog() => fireAndLog(completer.flushLog(), 'completion round not logged');

  void _releaseService() {
    _flushLog();
    _service = false;
    _shown = _noticed = null; // the next one starts from scratch
    _stopTimers();
    _publish();
  }

  (String, int, int) _line(EnrichCompleterState s) {
    final l = l10nFor(ref.read(settingsProvider).language);
    final g = s.genres, c = s.curio;
    final (done, total) = g != null
        ? (g.done, g.total)
        : c != null
        ? (c.done, c.total)
        : (s.complete, s.total);
    final text = s.waiting
        ? l.activityEnrichWaiting
        : g != null
        ? l.genreProgress(g.done, g.total)
        : c != null
        ? '${l.enrichPartCurio}: ${c.done}/${c.total}'
        : s.resting && !s.running
        ? l.genreWaitResting
        : l.activityEnrichBackground(s.complete, s.total);
    return (text, done, total);
  }

  /// Brings service and job in line with what the completer is doing.
  void _sync() {
    if (!ref.mounted) return;
    if (_service) _syncService();
    if (_job && !_service) _notice();
    if (_job && !completer.busy) fireAndLog(_finishJob(), 'charge job done');
  }

  void _syncService() {
    final state = ref.read(enrichCompleterProvider);
    if (!completer.noNetwork) {
      _grace?.cancel();
      _grace = null;
      _graceOver = false;
    }
    if (_away && _wanted) {
      _show(_line(state), awake: true);
      if (!state.running) {
        _renew?.cancel();
        _renew = null;
      } else {
        // A long round may not change its line for longer than the WakeLock lasts.
        _renew ??= Timer.periodic(_renewEvery, (_) {
          final line = _line(ref.read(enrichCompleterProvider));
          fireAndLog(bridge.update(line.$1, line.$2, line.$3), 'completion wake lock');
        });
      }
    } else if (_away && _allowed && completer.noNetwork && !_graceOver) {
      _renew?.cancel();
      _renew = null;
      _grace ??= Timer(_networkGrace, () {
        _graceOver = true;
        _sync();
      });
      final l = l10nFor(ref.read(settingsProvider).language);
      _show((l.activityEnrichWaiting, state.complete, state.total), awake: false);
    } else {
      AppLog.i('completion: service off');
      _releaseService();
      fireAndLog(bridge.stop(), 'completion service stop');
      if (_away) _recheck();
    }
  }

  /// A job without a service says it works, once it has found something to do.
  void _notice() {
    final state = ref.read(enrichCompleterProvider);
    if (!(state.running || state.resting) || state.paused || completer.ruledOut) return;
    final line = _line(state);
    if (line == _noticed) return;
    _noticed = line;
    final l = l10nFor(ref.read(settingsProvider).language);
    fireAndLog(
      bridge.notice(line.$1, line.$2, line.$3, title: 'FreeKmusic', pauseLabel: l.pause),
      'charge job notification',
    );
  }

  void _show((String, int, int) line, {required bool awake}) {
    final next = (line.$1, line.$2, line.$3, awake);
    if (next == _shown) return;
    _shown = next;
    fireAndLog(bridge.update(line.$1, line.$2, line.$3, awake: awake), 'completion notification');
  }

  /// Asks the native side, so that a job told twice (or one already over) runs once.
  void _askForJob() => fireAndLog(
    bridge.jobPending().then((pending) {
      if (pending && ref.mounted) _onJob();
    }),
    'charge job asked for',
  );

  void _onJob() {
    if (!_on) {
      // Switched off since it was scheduled.
      fireAndLog(bridge.jobDone(more: false), 'charge job done');
      _schedule(false);
      return;
    }
    _noticed = null;
    if (_job) return;
    _job = true;
    if (ref.read(appLifecycleProvider) == null) _headless = true;
    _publish();
    if (_battery == null) _listenBattery(); // the channels may have come with the job
    AppLog.i('completion: charge job started');
    fireAndLog(completer.start(), 'enrich start by the charge job');
    _sync();
  }

  Future<void> _finishJob() async {
    if (_finishing) return;
    _finishing = true;
    var more = true;
    try {
      more = ref.read(enrichCompleterProvider).paused || completer.ruledOut || await completer.anyDue();
    } on Object catch (e, st) {
      AppLog.w('completion: what is left is unknown', e, st);
    } finally {
      _finishing = false;
    }
    // Stopped by Android meanwhile, or new work arrived.
    if (!ref.mounted || !_job || completer.busy) return;
    _job = false;
    _flushLog();
    _publish();
    AppLog.i('completion: charge job done, more: $more');
    await bridge.jobDone(more: more);
  }

  void _onEvent(BackgroundWorkEvent event) {
    switch (event) {
      case BackgroundWorkEvent.pause:
        completer.pause();
        _sync();
      case BackgroundWorkEvent.jobStarted:
        _askForJob();
      case BackgroundWorkEvent.jobStopped:
        if (!_job) return;
        _job = false;
        _flushLog();
        _publish();
        AppLog.i('completion: charge job stopped by Android');
        // Away with nothing else holding the app: the song in hand is aborted, what was read is saved.
        if (_away) _recheck();
      case BackgroundWorkEvent.notStarted:
        _releaseService();
        _recheck();
    }
  }
}
