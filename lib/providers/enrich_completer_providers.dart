import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState, WidgetsBinding;
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/clock.dart';
import '../core/fire_and_log.dart';
import '../core/network_kind.dart';
import '../core/platform.dart' show isAndroid;
import '../data/db/app_database.dart';
import '../services/android/background_work_bridge.dart' show BatteryStatus;
import '../services/online/enrich/recog_pass_query.dart';
import '../services/online/enrich/enrich_completer.dart';
import '../data/repositories/enrich_parts.dart';
import '../data/repositories/track_identity.dart' show kRecogVersion;
import 'activity_log_providers.dart';
import 'activity_providers.dart';
import 'database_providers.dart';
import 'jam_providers.dart';
import 'online_providers.dart';
import 'player_streams.dart' show isPlayingProvider;
import 'settings_providers.dart';
import 'shuffle_plus_providers.dart' show networkProbeProvider;
import 'user_activity_provider.dart';

/// How long the user must leave the app alone before the next track.
const _idleFor = Duration(seconds: 5);

class EnrichCompleterState {
  const EnrichCompleterState({
    this.running = false,
    this.paused = false,
    this.waiting = false,
    this.complete = 0,
    this.total = 0,
    this.genres,
    this.curio,
    this.resting = false,
  });

  /// A run is going (also while it ends after a pause: the track in hand is aborted).
  final bool running;

  /// Stopped by hand until «Riprendi» (or the next start of the app).
  final bool paused;

  /// The run waits for the user to leave the app alone, or for another activity.
  final bool waiting;

  /// Tracks with nothing left to ask, and all of them; moves every 10 tracks.
  final int complete, total;

  /// Progress of the genre pass (phase 273.3); null while it does not run.
  final ({int done, int total})? genres;

  /// Progress of the curiosities round; null while it does not run.
  final ({int done, int total})? curio;

  /// A genre source rests: the pass is queued again (at most [EnrichCompleterNotifier.genreRetryAfter] later).
  final bool resting;

  /// Shown in the Activity centre.
  bool get visible => running || paused;

  EnrichCompleterState copyWith({
    bool? running,
    bool? paused,
    bool? waiting,
    int? complete,
    int? total,
    bool? resting,
  }) => EnrichCompleterState(
    running: running ?? this.running,
    paused: paused ?? this.paused,
    waiting: waiting ?? this.waiting,
    complete: complete ?? this.complete,
    total: total ?? this.total,
    genres: genres,
    curio: curio,
    resting: resting ?? this.resting,
  );

  EnrichCompleterState withGenres(({int done, int total})? g) => EnrichCompleterState(
    running: running,
    paused: paused,
    waiting: waiting,
    complete: complete,
    total: total,
    genres: g,
    curio: curio,
    resting: resting,
  );

  EnrichCompleterState withCurio(({int done, int total})? c) => EnrichCompleterState(
    running: running,
    paused: paused,
    waiting: waiting,
    complete: complete,
    total: total,
    genres: genres,
    curio: c,
    resting: resting,
  );
}

/// The app's lifecycle state (null before the first change on a host without one); the test moves it by hand.
class AppLifecycleNotifier extends Notifier<AppLifecycleState?> {
  @override
  AppLifecycleState? build() {
    final l = AppLifecycleListener(onStateChange: (s) => state = s);
    ref.onDispose(l.dispose);
    return WidgetsBinding.instance.lifecycleState;
  }
}

final appLifecycleProvider = NotifierProvider<AppLifecycleNotifier, AppLifecycleState?>(AppLifecycleNotifier.new);

/// What lets the completion go on once the app has left the screen (Android, D-1554). Written by the
/// background controller only.
class BackgroundPower {
  const BackgroundPower({this.held = false, this.job = false, this.headless = false, this.battery});

  /// The foreground service holds the app; [job]: the charge job does.
  final bool held, job;

  /// Started by the charge job with no window: the lifecycle never says anything.
  final bool headless;
  final BatteryStatus? battery;

  /// A job runs on charge only; an unknown level counts as too low.
  bool get powered => job || (battery?.charging ?? false) || (battery?.level ?? 0) >= 50;
}

class BackgroundPowerNotifier extends Notifier<BackgroundPower> {
  @override
  BackgroundPower build() => const BackgroundPower();

  void set(BackgroundPower p) => state = p;
}

final backgroundPowerProvider = NotifierProvider<BackgroundPowerNotifier, BackgroundPower>(BackgroundPowerNotifier.new);

/// Completes the library in the background (D-102, D-1554).
/// A pause is a stop of the run: its line goes to the Registro, and «Riprendi»
/// starts the next run where the database says (the state is all there).
class EnrichCompleterNotifier extends Notifier<EnrichCompleterState> {
  /// How often a waiting run looks at the user again.
  Duration poll = const Duration(seconds: 1);

  Future<void>? _current;
  bool _halt = false, _again = false;

  @visibleForTesting
  bool get askedAgain => _again;

  /// A run is going or waits, or the genre pass is queued for a retry.
  bool get busy => _current != null || (_genreRetry?.isActive ?? false);

  /// The Jam or the network forbade the run at the last look; [noNetwork]: the network alone.
  bool get ruledOut => _ruledOut;
  bool get noNetwork => _noNetwork;
  bool _ruledOut = false, _noNetwork = false;

  /// Nothing runs: only the genre retry is queued.
  bool get onlyRetryLeft => _current == null && (_genreRetry?.isActive ?? false);

  /// Called when [busy] or [ruledOut] may have changed without a new state.
  void Function()? onSettled;

  EnrichCompleter? _built;

  // Built on the first run: it needs the whole enrichment engine.
  EnrichCompleter get _completer => _built ??= EnrichCompleter(
    engine: ref.read(enrichEngineProvider),
    repo: ref.read(creditsRepositoryProvider),
    parts: () => autoParts(ref.read(settingsProvider)),
    waitIdle: _waitIdle,
    loadMark: () => ref.read(settingsStoreProvider).enrichMark,
    saveMark: (id) => unawaited(
      ref
          .read(settingsStoreProvider)
          .writeEnrichMark(id)
          .catchError((Object e, StackTrace st) {
            AppLog.w('completion: mark not saved', e, st);
          }),
    ),
    loadCurioMark: () => ref.read(settingsStoreProvider).enrichCurioMark,
    saveCurioMark: (id) => unawaited(
      ref.read(settingsStoreProvider).writeEnrichCurioMark(id).catchError((Object e, StackTrace st) {
        AppLog.w('completion: curiosities mark not saved', e, st);
      }),
    ),
    recogQuery: recogPassQuery(ref.read(databaseProvider)),
    recogNeeds: recogPassNeeds(ref.read(databaseProvider)),
    yieldPass: () => _again,
    loadPassAfter: () => ref.read(settingsStoreProvider).recogPassAfter,
    savePassAfter: (id) => unawaited(
      ref.read(settingsStoreProvider).writeRecogPassAfter(id).catchError((Object e, StackTrace st) {
        AppLog.w('completion: re-pass mark not saved', e, st);
      }),
    ),
    passDone: () => ref.read(settingsStoreProvider).recogPassDone >= kRecogVersion,
    markPassDone: () => unawaited(
      ref.read(settingsStoreProvider).writeRecogPassDone(kRecogVersion).catchError((Object e, StackTrace st) {
        AppLog.w('completion: re-pass done not saved', e, st);
      }),
    ),
    onProgress: (c, t) {
      if (ref.mounted) state = state.copyWith(complete: c, total: t);
    },
    onWaiting: (w) {
      if (ref.mounted) state = state.copyWith(waiting: w);
    },
    onGenres: (g) {
      if (ref.mounted) state = state.withGenres(g);
    },
    onGenrePass: _genrePassEnded,
    onCurio: (c) {
      if (ref.mounted) state = state.withCurio(c);
    },
  );

  /// The Registro line and the retry do not wait for the curiosities round, which can last hours.
  Future<void> _genrePassEnded(EnrichRound genres) async {
    if (genres.limited && !_halt && ref.mounted) {
      state = state.copyWith(resting: true);
      _genreRetry?.cancel();
      var wait = _completer.engine.genres?.restsFor ?? genreRetryAfter;
      if (wait < genreRetryMin) wait = genreRetryMin;
      if (wait > genreRetryAfter) wait = genreRetryAfter;
      // During a run, start() only asks for another one: the curiosities round gives way to it.
      _genreRetry = Timer(wait, () => fireAndLog(start(), 'genre pass retried'));
    }
    if (genres.worked > 0 || genres.failed) await _note(genres, genres: true);
    // A pass with nothing to tell still bounds how long the lines wait.
    if (_held.isNotEmpty && nowMs() - _heldSince >= _holdFor.inMilliseconds) await flushLog();
  }

  /// A resting source is tried again when it is free, but not before [genreRetryMin] nor after [genreRetryAfter].
  static const genreRetryMin = Duration(minutes: 1), genreRetryAfter = Duration(minutes: 5);
  Timer? _genreRetry;

  /// Rounds of one waiting spell, by «genre pass or the rest»: one Registro line each, not one per retry.
  // shortcut: lines still held are lost if the process dies (the data is saved); 30 minutes bound it.
  final _held = <bool, EnrichRound>{};
  bool _heldStopped = false;
  int _heldSince = 0;
  static const _holdFor = Duration(minutes: 30);

  Future<void> _note(EnrichRound round, {bool genres = false}) {
    for (final ids in round.updated.values) {
      _songs.addAll(ids);
    }
    final alone = _held.isEmpty;
    if (alone) _heldSince = nowMs();
    (_held[genres] ??= EnrichRound()).add(round);
    _heldStopped |= _halt;
    // The pass that ends a spell waits for the rest of its run, so the spell is one line each.
    final over = !state.resting && (!genres || alone) || nowMs() - _heldSince >= _holdFor.inMilliseconds;
    return over ? flushLog() : Future.value();
  }

  /// Writes what is held: the spell is over, or the service or job that carried it ends.
  Future<void> flushLog() {
    final rounds = _held.values.toList(), stopped = _heldStopped;
    _held.clear();
    _heldStopped = false;
    return Future.wait([for (final r in rounds) _log(r, stopped: stopped, failed: r.failed)]);
  }

  /// The chain of runs in hand went on away from the app: its songs, for the settings' line (D-1556).
  bool _ranAway = false, _didWork = false;
  final _songs = <int>{};

  void _noteAway(BackgroundPower p) => _ranAway = _ranAway || p.held || p.job;

  Future<void> _recordAway() {
    final record = _ranAway && _didWork ? _songs.length : null;
    // A genre retry still queued belongs to this run: its songs add up.
    if (!state.resting) _endRun();
    return record == null ? Future.value() : ref.read(backgroundRunProvider.notifier).record(record);
  }

  void _endRun() {
    fireAndLog(flushLog(), 'completion round not logged'); // before the flags below are reset
    _ranAway = _didWork = false;
    _songs.clear();
  }

  @override
  EnrichCompleterState build() {
    ref.listen(backgroundPowerProvider, (_, p) {
      if (_current != null) _noteAway(p);
    });
    ref.onDispose(() {
      _halt = true;
      _genreRetry?.cancel();
      _built?.cancel();
    });
    // A process that starts without a window must not undo a «Pausa».
    return EnrichCompleterState(paused: isAndroid && ref.read(settingsStoreProvider).enrichPaused);
  }

  /// Set by [enrichCompleterStartProvider]: reading the provider from here
  /// would close a cycle (the activity list watches this notifier, the busy
  /// flag listens to the activity list). Without it nothing waits.
  UserActivity? activity;

  /// The Registro's `add`, set by [enrichCompleterStartProvider] for the same
  /// reason (the Registro listens to the activity list). Without it a round
  /// leaves no line.
  Future<void> Function(LogEntry)? addLog;

  bool _warnedNoActivity = false;

  Future<void> _waitIdle() async {
    if (activity == null && !_warnedNoActivity) {
      _warnedNoActivity = true;
      AppLog.w('completion: no user activity wired, a plain run never starts');
    }
    // Fails closed: without the activity the user is never idle.
    while (!_halt && !(activity?.idleFor(_idleFor) ?? false)) {
      await Future<void>.delayed(poll);
    }
  }

  /// A run until nothing is due. Does nothing while paused by hand or when
  /// everything is complete. Called during a run (a switch changed, a scan
  /// ended) it asks for another one when this ends.
  Future<void> start() {
    if (state.paused) return Future.value();
    final current = _current;
    if (current != null) {
      _again = true;
      return current;
    }
    return _current = _go().whenComplete(() {
      _current = null;
      if (_again && ref.mounted) {
        _again = false;
        unawaited(start());
      } else if (ref.mounted) {
        fireAndLog(_recordAway(), 'background run not recorded');
        onSettled?.call();
      }
    });
  }

  /// D-1554: away from the screen with nothing playing, a run goes on only while the foreground service or the
  /// charge job holds the app and there is power for it (charging, or at least half the battery).
  bool _backgroundIdle() {
    if (!isAndroid) return false;
    final s = ref.read(appLifecycleProvider);
    final p = ref.read(backgroundPowerProvider);
    final away = switch (s) {
      AppLifecycleState.hidden || AppLifecycleState.paused || AppLifecycleState.detached => true,
      null => p.headless,
      _ => false,
    };
    if (!away || (ref.read(isPlayingProvider).value ?? false)) return false;
    return !((p.held || p.job) && p.powered);
  }

  /// What the last evaluation said (by [start] or [recheck]); null before the first.
  bool? _wasBlocked;

  bool _blocked(NetworkKind net) {
    final jam = ref.read(jamProvider).active;
    _noNetwork = !jam && (!net.online || (net.metered && !ref.read(settingsProvider).mobileEnrich));
    _ruledOut = jam || _noNetwork;
    return _wasBlocked = _ruledOut || _backgroundIdle();
  }

  /// A Jam, the network, the app going to the background or «mobile data» setting changed: stops a run that may no longer go on, or starts one that may.
  Future<void> recheck() async {
    final net = await ref.read(networkProbeProvider).current();
    if (!ref.mounted) return;
    final was = _wasBlocked;
    final blocked = _blocked(net);
    // Only a flip matters: a Play/Pause that changed nothing must not queue another full round.
    if (blocked != was) {
      if (!blocked) {
        final run = start();
        onSettled?.call();
        return run;
      }
      if (busy && !state.paused) cancel(); // a pause by hand is already stopping it, and stays
    }
    onSettled?.call();
  }

  /// What is due now: the counts of the line, and whether any round has something to do.
  Future<({int complete, int total, bool any})> _due() async {
    final repo = ref.read(creditsRepositoryProvider);
    final parts = autoParts(ref.read(settingsProvider));
    if (parts.isEmpty) return (complete: 0, total: 0, any: false);
    final at = DateTime.fromMillisecondsSinceEpoch(nowMs());
    // The line shows the main round; the genre pass has its own count.
    final c = await repo.enrichCounts(parts.difference(const {EnrichPart.genres}), at);
    final genresDue = parts.contains(EnrichPart.genres) && (await repo.dueGenreIds(const {}, limit: 1)).isNotEmpty;
    // A complete library still gets the one-off re-pass (R-176).
    return (complete: c.complete, total: c.total, any: c.complete < c.total || genresDue || _completer.passDue);
  }

  Future<bool> anyDue() async => (await _due()).any;

  Future<void> _go() async {
    _halt = false;
    try {
      // Same rules as the artist countries (D-683): no Jam, no metered network unless the user allows it.
      final net = await ref.read(networkProbeProvider).current();
      if (!ref.mounted) return;
      // Here, not in the retry's timer: the run that gave way still logs as part of the spell.
      if (state.resting) state = state.copyWith(resting: false);
      if (_blocked(net)) return;
      final c = await _due();
      if (_halt || !ref.mounted || !c.any) return; // stopped while counting, or nothing to do
      _didWork = true;
      _noteAway(ref.read(backgroundPowerProvider));
      state = EnrichCompleterState(
        running: true,
        complete: c.complete,
        total: c.total,
      );
      _genreRetry?.cancel();
      final round = await _completer.run();
      if (round.worked > 0 || round.failed) {
        await _note(round);
      }
      if (_completer.passInterrupted && !_halt) _again = true; // normal work first, then the pass resumes
      final pass = _completer.pass;
      if (pass != null && (pass.worked > 0 || pass.failed)) {
        await _log(pass, stopped: _halt, failed: pass.failed, recogPass: true);
      }
    } on Object catch (e, st) {
      // A programming error is not a warning.
      if (e is Error) {
        AppLog.e('completion failed', e, st);
      } else {
        AppLog.w('completion failed', e, st);
      }
    } finally {
      if (ref.mounted) state = state.copyWith(running: false, waiting: false).withGenres(null).withCurio(null);
    }
  }

  /// Stops until [resume], also between two runs: the track in hand is aborted and the
  /// bookmark stays before it. The Registro gets the line of the round so far.
  void pause() {
    _genreRetry?.cancel();
    _halt = true;
    _again = false;
    state = state.copyWith(paused: true, resting: false);
    if (_current == null) return _endRun();
    _completer.cancel();
  }

  Future<void> resume() async {
    if (!state.paused) return;
    await _current; // the run that was paused may still be ending
    if (!state.paused) return; // «Interrompi» came first
    state = state.copyWith(paused: false);
    unawaited(start());
  }

  /// «Interrompi»: the track in hand is aborted; the next start of the app
  /// (or a change of the switches) carries on.
  void cancel() {
    _genreRetry?.cancel();
    state = state.copyWith(paused: false, resting: false);
    _halt = true;
    _again = false;
    if (_current == null) _endRun();
    if (_current != null) _completer.cancel();
  }

  Future<void> _log(
    EnrichRound round, {
    required bool stopped,
    required bool failed,
    bool recogPass = false,
  }) {
    Map<String, List<int>> byPart(Map<EnrichPart, List<int>> m) => {
      for (final e in m.entries) e.key.name: e.value.toSet().toList(), // retries ask some songs again
    };
    for (final ids in round.updated.values) {
      _songs.addAll(ids);
    }
    final add = addLog;
    if (add == null) {
      AppLog.w('completion: no Registro wired, the round leaves no line');
      return Future.value();
    }
    return add(
      LogEntry(
        at: DateTime.now(),
        item: ActivityItem(
          kind: ActivityKind.enrichBackground,
          key: 'enrichBackground-${DateTime.now().microsecondsSinceEpoch}',
          name: null,
          done: round.updatedTracks,
          total: round.notFoundTracks,
          running: false,
          failed: failed,
        ),
        detail: {
          if (recogPass) 'recogPass': true,
          if (_ranAway) 'background': true,
          if (stopped) 'stopped': true,
          if (round.noAnswer) 'noAnswer': true,
          'updated': byPart(round.updated),
          'none': byPart(round.none),
          if (round.sources.isNotEmpty) 'sources': round.sources,
        },
      ),
    );
  }
}

/// The last completion run away from the app (the settings' line, D-1556).
final backgroundRunProvider = NotifierProvider<BackgroundRunNotifier, ({DateTime at, int songs})?>(
  BackgroundRunNotifier.new,
);

class BackgroundRunNotifier extends Notifier<({DateTime at, int songs})?> {
  @override
  ({DateTime at, int songs})? build() => ref.watch(settingsStoreProvider).backgroundRun;

  Future<void> record(int songs) {
    final at = DateTime.fromMillisecondsSinceEpoch(nowMs());
    state = (at: at, songs: songs);
    return ref.read(settingsStoreProvider).writeBackgroundRun(at, songs);
  }
}

final enrichCompleterProvider =
    NotifierProvider<EnrichCompleterNotifier, EnrichCompleterState>(
      EnrichCompleterNotifier.new,
    );

typedef EnrichRoundRow = ({EnrichPart part, Track track});

/// The two groups of a round line of the Registro.
class EnrichRoundView {
  const EnrichRoundView(this.updated, this.none);

  final List<EnrichRoundRow> updated, none;
}

/// The tracks behind a round line of the Registro, from its `detail`. A track
/// deleted since is left out.
final enrichRoundProvider = FutureProvider.autoDispose
    .family<EnrichRoundView, LogEntry>((ref, entry) async {
      final tracks = ref.watch(trackRepositoryProvider);
      Future<List<EnrichRoundRow>> group(String key) async {
        final raw = entry.detail?[key];
        if (raw is! Map) return const [];
        return [
          for (final part in EnrichPart.values)
            if (raw[part.name] case final List ids)
              for (final t in await tracks.getByIdsLight([
                for (final i in ids)
                  if (i is int) i,
              ]))
                (part: part, track: t),
        ];
      }

      return EnrichRoundView(await group('updated'), await group('none'));
    });
