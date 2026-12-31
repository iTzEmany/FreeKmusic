// D-1554: the completion away from the screen, with a fake bridge and fake time.
import 'dart:async';

import 'package:codecore/core/clock.dart';
import 'package:codecore/core/network_kind.dart';
import 'package:codecore/core/platform.dart' show debugIsAndroidOverride;
import 'package:codecore/data/repositories/track_identity.dart' show kRecogVersion;
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/activity_log_providers.dart';
import 'package:codecore/providers/activity_providers.dart';
import 'package:codecore/providers/background_completion_providers.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/enrich_completer_providers.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/online_providers.dart';
import 'package:codecore/providers/player_streams.dart' show isPlayingProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show networkProbeProvider;
import 'package:codecore/providers/startup_providers.dart';
import 'package:codecore/providers/user_activity_provider.dart';
import 'package:codecore/services/android/background_work_bridge.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/enrich_fakes.dart';

class _Settings extends SettingsNotifier {
  _Settings([this.startOn = true]);

  final bool startOn;

  @override
  AppSettings build() => helpersOff(autoLyrics: true).copyWith(backgroundEnrich: startOn);

  void put(AppSettings s) => state = s;
}

class _Jam extends JamController {
  @override
  JamUiState build() => const JamUiState();

  void join() => state = const JamUiState(phase: JamPhase.active, role: JamRole.guest);
}

class _Life extends AppLifecycleNotifier {
  _Life(this.first);

  final AppLifecycleState? first;

  @override
  AppLifecycleState? build() => first;

  void put(AppLifecycleState s) => state = s;
}

class _Net extends NetworkProbe {
  _Net() : super(android: false);

  NetworkKind kind = const NetworkKind();
  final changed = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => changed.stream;

  @override
  Future<NetworkKind> current() async => kind;
}

class _Bridge implements BackgroundWorkBridge {
  final sent = <String>[];
  final native = StreamController<BackgroundWorkEvent>.broadcast(sync: true);
  final power = StreamController<BatteryStatus>.broadcast(sync: true);
  bool accept = true, pending = false;
  bool on = false;
  int listens = 0;
  final updates = <String>[];

  int count(String what) => sent.where((s) => s.startsWith(what)).length;

  @override
  Stream<BackgroundWorkEvent> get events => native.stream;
  @override
  Stream<BatteryStatus> get battery {
    listens++;
    return power.stream;
  }
  @override
  Future<bool> start(String text, {String? title, String? pauseLabel}) async {
    sent.add('start');
    return on = accept;
  }

  @override
  Future<void> update(String text, int done, int total, {bool awake = true}) async {
    updates.add(text);
    sent.add('${awake ? 'update' : 'rest'} $done/$total');
  }
  @override
  Future<void> stop() async {
    sent.add('stop');
    on = false;
  }

  final notices = <String>[];

  @override
  Future<void> notice(String text, int done, int total, {required String title, required String pauseLabel}) async {
    notices.add(text);
    sent.add('notice $done/$total');
  }

  @override
  Future<void> scheduleChargeJob() async => sent.add('schedule');
  @override
  Future<void> cancelChargeJob() async => sent.add('cancel');
  @override
  Future<bool> jobPending() async => pending;
  @override
  Future<void> jobDone({required bool more}) async {
    pending = false;
    sent.add('jobDone $more');
  }
  @override
  Future<void> dispose() async {}
}

class _Rig {
  _Rig(this.time, this.r, this.c, this.bridge, this.net, this.playing);

  final FakeAsync time;
  final EnrichRig r;
  final ProviderContainer c;
  final _Bridge bridge;
  final _Net net;
  final StreamController<bool> playing;

  void settle() => time.elapse(const Duration(seconds: 10));
  void life(AppLifecycleState s) {
    (c.read(appLifecycleProvider.notifier) as _Life).put(s);
    settle();
  }

  void battery(int level, {bool charging = false}) {
    bridge.power.add((level: level, charging: charging));
    settle();
  }

  void event(BackgroundWorkEvent e) {
    if (e == BackgroundWorkEvent.jobStarted) bridge.pending = true;
    bridge.native.add(e);
    settle();
  }

  void play(bool on) {
    playing.add(on);
    settle();
  }

  bool get running => c.read(enrichCompleterProvider).running;

  /// Lets the request in flight answer and the run end.
  void release() {
    final hold = r.chain.hold;
    r.chain.hold = null;
    if (hold != null && !hold.isCompleted) hold.complete();
    settle();
  }
}

/// Two songs to complete; the first request hangs until [_Rig.release].
Future<void> _with(
  SettingsStore store,
  void Function(_Rig t) body, {
  AppLifecycleState? state = AppLifecycleState.resumed,
  bool pendingJob = false,
  bool refuse = false,
  bool hold = true,
  int? level = 80,
  bool settled = true,
  int songs = 2,
  bool enabled = true,
  bool jam = false,
}) async {
  late final EnrichRig rig;
  fakeAsync((time) {
    final base = DateTime(2026, 6, 1).millisecondsSinceEpoch;
    nowMsOverride = () => base + time.elapsed.inMilliseconds;
    debugIsAndroidOverride = true;
    final r = rig = EnrichRig();
    if (hold) r.chain.hold = Completer<void>();
    final bridge = _Bridge()
      ..pending = pendingJob
      ..accept = !refuse;
    final net = _Net();
    final playing = StreamController<bool>.broadcast();
    final c = ProviderContainer(overrides: [
      settingsStoreProvider.overrideWithValue(store),
      databaseProvider.overrideWithValue(r.db),
      enrichEngineProvider.overrideWithValue(r.engine),
      creditsRepositoryProvider.overrideWithValue(r.credits),
      settingsProvider.overrideWith(() => _Settings(enabled)),
      userActivityProvider.overrideWithValue(UserActivity()),
      activityProvider.overrideWithValue(const ActivityState([], [])),
      networkProbeProvider.overrideWithValue(net),
      isPlayingProvider.overrideWith((ref) => playing.stream),
      appLifecycleProvider.overrideWith(() => _Life(state)),
      backgroundWorkProvider.overrideWithValue(bridge),
      if (jam) jamProvider.overrideWith(_Jam.new),
      // Never: the headless case, where no frame is drawn.
      startupSettledProvider.overrideWith((ref) => settled ? Future<void>.value() : Completer<void>().future),
    ]);
    for (var i = 0; i < songs; i++) {
      r.add(path: '/$i.mp3').ignore();
    }
    time.flushMicrotasks();
    c.listen(isPlayingProvider, (_, _) {});
    c.listen(backgroundCompletionProvider, (_, _) {});
    final t = _Rig(time, r, c, bridge, net, playing);
    if (level != null) bridge.power.add((level: level, charging: false));
    t.settle();
    try {
      body(t);
    } finally {
      if (!c.read(enrichCompleterProvider).paused) c.read(enrichCompleterProvider.notifier).cancel(); // it would clear a stored «Pausa»
      t.release();
      c.dispose();
      playing.close().ignore();
      time.flushMicrotasks();
      nowMsOverride = null;
      debugIsAndroidOverride = null;
    }
  });
  await rig.dispose(); // outside the fake zone: the database closed and the folder gone
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SettingsStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'recogPassDone': kRecogVersion});
    store = SettingsStore(await SharedPreferences.getInstance());
  });

  test('leaving with work due starts the service; the run ends and it stops', () async {
    await _with(store, (t) {
      expect(t.running, isTrue);
      expect(t.bridge.count('start'), 0, reason: 'not in the foreground');
      t.life(AppLifecycleState.hidden);
      t.life(AppLifecycleState.paused);
      expect(t.bridge.count('start'), 1);
      expect(t.running, isTrue);
      t.release();
      expect(t.running, isFalse);
      expect(t.r.chain.calls, 2);
      expect(t.bridge.on, isFalse);
    });
  });

  test('nothing due: no service', () async {
    await _with(store, (t) {
      t.life(AppLifecycleState.hidden);
      expect(t.bridge.count('start'), 0);
    }, hold: false);
  });

  test('back to the foreground stops the service and the run goes on', () async {
    await _with(store, (t) {
      t.life(AppLifecycleState.paused);
      t.life(AppLifecycleState.resumed);
      expect(t.bridge.on, isFalse);
      expect(t.running, isTrue);
    });
  });

  test('a refused service stops the completion as before', () async {
    await _with(store, (t) {
      t.life(AppLifecycleState.paused);
      t.release();
      expect(t.running, isFalse);
      expect(t.r.chain.calls, 1);
      expect(t.bridge.count('stop'), 0);
    }, refuse: true);
  });

  for (final (name, level) in [('below 50 %', 49), ('with an unknown level', null)]) {
    test('leaving on battery $name: no service, the run stops', () async {
      await _with(store, (t) {
        t.life(AppLifecycleState.paused);
        t.release();
        expect(t.bridge.count('start'), 0);
        expect(t.r.chain.calls, 1);
      }, level: level);
    });
  }

  test('on charge below 50 % it goes on; unplugged there the service stops', () async {
    await _with(store, (t) {
      t.battery(10, charging: true);
      t.life(AppLifecycleState.paused);
      expect(t.bridge.on, isTrue);
      t.battery(10);
      t.release();
      expect(t.bridge.on, isFalse);
      expect(t.running, isFalse);
      expect(t.r.chain.calls, 1);
    });
  });

  test('crossing 50 % on battery stops it', () async {
    await _with(store, (t) {
      t.life(AppLifecycleState.paused);
      expect(t.bridge.on, isTrue);
      t.battery(50);
      expect(t.bridge.on, isTrue);
      t.battery(49);
      expect(t.bridge.on, isFalse);
    });
  });

  test('music playing: below 50 % as before; paused there, it stops', () async {
    await _with(store, (t) {
      t.play(true);
      t.battery(10);
      t.life(AppLifecycleState.paused);
      expect(t.running, isTrue);
      t.play(false);
      t.release();
      expect(t.bridge.on, isFalse);
      expect(t.r.chain.calls, 1);
    });
  });

  test('«Pausa» on the notification pauses and stops the service', () async {
    await _with(store, (t) {
      t.life(AppLifecycleState.paused);
      t.event(BackgroundWorkEvent.pause);
      expect(t.c.read(enrichCompleterProvider).paused, isTrue);
      expect(t.bridge.on, isFalse);
      t.release();
      expect(t.r.chain.calls, 1);
    });
  });

  test('headless job without a frame: runs, then jobDone once', () async {
    await _with(store, (t) {
      expect(t.running, isTrue);
      t.event(BackgroundWorkEvent.jobStarted); // the same job, told twice
      t.release();
      expect(t.r.chain.calls, 2);
      expect(t.bridge.sent.where((s) => s.startsWith('jobDone')), ['jobDone false']);
      expect(t.bridge.count('start'), 0);
    }, state: null, pendingJob: true, settled: false, level: null);
  });

  test('a job with nothing due is done at once, once', () async {
    await _with(store, (t) {
      expect(t.bridge.sent.where((s) => s.startsWith('jobDone')), ['jobDone false']);
    }, state: null, pendingJob: true, settled: false, songs: 0);
  });

  test('a job blocked by the network is done once, with more to do', () async {
    await _with(store, (t) {
      t.net.kind = const NetworkKind(online: false);
      t.event(BackgroundWorkEvent.jobStarted);
      expect(t.bridge.sent.where((s) => s.startsWith('jobDone')), ['jobDone true']);
      expect(t.r.chain.calls, 0);
    }, state: AppLifecycleState.paused, settled: false, level: null);
  });

  test('a job starting with the app alive in the background runs; paused by hand it ends once', () async {
    await _with(store, (t) {
      expect(t.r.chain.calls, 0);
      t.event(BackgroundWorkEvent.jobStarted);
      expect(t.running, isTrue);
      t.event(BackgroundWorkEvent.pause);
      t.release();
      expect(t.bridge.sent.where((s) => s.startsWith('jobDone')), ['jobDone true']);
    }, state: AppLifecycleState.paused, settled: false, level: null);
  });

  test('a job stopped by Android aborts the song and sends no jobDone', () async {
    await _with(store, (t) {
      t.event(BackgroundWorkEvent.jobStopped);
      t.release();
      expect(t.running, isFalse);
      expect(t.r.chain.calls, 1);
      expect(t.bridge.count('jobDone'), 0);
    }, state: null, pendingJob: true, settled: false);
  });

  test('a short loss of network keeps the service, without wake lock, and the run resumes', () async {
    await _with(store, (t) {
      t.life(AppLifecycleState.paused);
      t.net.kind = const NetworkKind(online: false);
      t.net.changed.add(null);
      t.release();
      t.time.elapse(const Duration(minutes: 5));
      expect(t.bridge.on, isTrue);
      expect(t.bridge.sent.last, startsWith('rest'));
      t.net.kind = const NetworkKind();
      t.net.changed.add(null);
      t.settle();
      expect(t.r.chain.calls, greaterThan(1), reason: 'resumed');
      expect(t.bridge.count('start'), 1);
    });
  });

  test('ten minutes without network stop the service', () async {
    await _with(store, (t) {
      t.life(AppLifecycleState.paused);
      t.net.kind = const NetworkKind(metered: true);
      t.net.changed.add(null);
      t.release();
      expect(t.bridge.on, isTrue);
      t.time.elapse(const Duration(minutes: 10));
      expect(t.bridge.on, isFalse);
    });
  });

  test('a long request renews the wake lock until the service stops', () async {
    await _with(store, (t) {
      t.life(AppLifecycleState.paused);
      final before = t.bridge.count('update');
      t.time.elapse(const Duration(minutes: 35));
      expect(t.bridge.count('update'), greaterThanOrEqualTo(before + 3));
      t.release();
      final after = t.bridge.sent.length;
      t.time.elapse(const Duration(minutes: 35));
      expect(t.bridge.sent.length, after);
    });
  });

  test('a process with no channels at start retries battery and job when the app is opened', () async {
    await _with(store, (t) {
      expect(t.bridge.count('schedule'), 1);
      t.life(AppLifecycleState.resumed);
      expect(t.bridge.count('schedule'), 2);
      expect(t.bridge.listens, 2);
    }, state: AppLifecycleState.detached, level: null);
  });

  test('leaving with work due brings the job back to its short period', () async {
    await _with(store, (t) {
      t.life(AppLifecycleState.paused);
      expect(t.bridge.count('schedule'), 2);
    });
  });

  test('switched off: the service stops and the job is cancelled; on again it is scheduled', () async {
    await _with(store, (t) {
      t.life(AppLifecycleState.paused);
      final settings = t.c.read(settingsProvider.notifier) as _Settings;
      settings.put(settings.state.copyWith(backgroundEnrich: false));
      t.release();
      expect(t.bridge.on, isFalse);
      expect(t.bridge.count('cancel'), 1);
      expect(t.running, isFalse, reason: 'as before the feature');
      final scheduled = t.bridge.count('schedule');
      t.life(AppLifecycleState.resumed);
      t.life(AppLifecycleState.paused);
      expect(t.bridge.count('start'), 1);
      expect(t.bridge.count('schedule'), scheduled);
      settings.put(settings.state.copyWith(backgroundEnrich: true));
      t.settle();
      expect(t.bridge.count('schedule'), scheduled + 1);
    });
  });

  test('switched off: a running job stops at once', () async {
    await _with(store, (t) {
      final settings = t.c.read(settingsProvider.notifier) as _Settings;
      settings.put(settings.state.copyWith(backgroundEnrich: false));
      t.release();
      expect(t.running, isFalse);
      expect(t.bridge.sent.where((s) => s.startsWith('jobDone')), ['jobDone false']);
    }, state: null, pendingJob: true, settled: false);
  });

  test('off from the start: no service, the run stops on leaving', () async {
    await _with(store, (t) {
      t.life(AppLifecycleState.paused);
      t.release();
      expect(t.bridge.sent, ['cancel']);
      expect(t.r.chain.calls, 1);
    }, enabled: false);
  });

  test('a Jam joined stops the service at once', () async {
    await _with(store, (t) {
      t.life(AppLifecycleState.paused);
      (t.c.read(jamProvider.notifier) as _Jam).join();
      t.c.read(enrichCompleterProvider.notifier).recheck().ignore();
      t.settle();
      expect(t.bridge.on, isFalse);
    }, jam: true);
  });

  test('the job shows its notification while it works; the run is recorded and flagged', () async {
    final lines = <LogEntry>[];
    await _with(store, (t) {
      t.c.read(enrichCompleterProvider.notifier).addLog = (e) async => lines.add(e);
      expect(t.bridge.notices, hasLength(1));
      t.release();
      expect(t.bridge.sent.last, 'jobDone false', reason: 'the native side removes it');
      expect(t.c.read(backgroundRunProvider)?.songs, 2);
      expect(store.backgroundRun?.songs, 2);
      expect(lines.single.detail?['background'], isTrue);
    }, state: null, pendingJob: true, settled: false);
  });

  test('a job with nothing due shows no notification', () async {
    await _with(store, (t) {
      expect(t.bridge.notices, isEmpty);
      expect(t.c.read(backgroundRunProvider), isNull);
    }, state: null, pendingJob: true, settled: false, songs: 0);
  });

  test('a run in the foreground is neither recorded nor flagged', () async {
    final lines = <LogEntry>[];
    await _with(store, (t) {
      t.c.read(enrichCompleterProvider.notifier).addLog = (e) async => lines.add(e);
      t.release();
      expect(t.c.read(backgroundRunProvider), isNull);
      expect(lines.single.detail?.containsKey('background'), isFalse);
      expect(t.bridge.notices, isEmpty);
    });
  });

  test('«Pausa» between two runs stays: no job, and a job that starts anyway does nothing', () async {
    await _with(store, (t) {
      t.release();
      t.event(BackgroundWorkEvent.pause);
      expect(t.c.read(enrichCompleterProvider).paused, isTrue);
      expect(t.bridge.sent.last, 'cancel');
      final asked = t.r.chain.calls, scheduled = t.bridge.count('schedule');
      t.r.add(path: '/new.mp3').ignore();
      t.event(BackgroundWorkEvent.jobStarted);
      expect(t.r.chain.calls, asked);
      expect(t.bridge.count('schedule'), scheduled);
      expect(t.bridge.sent.where((s) => s.startsWith('jobDone')), ['jobDone false']);
      t.life(AppLifecycleState.resumed);
      t.life(AppLifecycleState.paused);
      t.life(AppLifecycleState.resumed);
      expect(t.c.read(enrichCompleterProvider).paused, isTrue, reason: 'the same window coming back');
    }, level: null);
  });

  test('«Pausa» outlives the process: nothing until a window opens', () async {
    await _with(store, (t) => t.event(BackgroundWorkEvent.pause));
    expect(store.enrichPaused, isTrue);
    await _with(store, (t) {
      expect(t.c.read(enrichCompleterProvider).paused, isTrue);
      expect(t.bridge.count('schedule'), 0);
      expect(t.r.chain.calls, 0);
      t.life(AppLifecycleState.resumed);
      expect(t.c.read(enrichCompleterProvider).paused, isFalse);
      expect(store.enrichPaused, isFalse);
      expect(t.bridge.count('schedule'), greaterThan(0));
      expect(t.r.chain.calls, greaterThan(0));
    }, state: null, settled: false);
  });

  test('the charge job follows the parts that are on', () async {
    await _with(store, (t) {
      expect(t.bridge.sent.first, 'schedule');
      (t.c.read(settingsProvider.notifier) as _Settings).put(helpersOff());
      t.settle();
      expect(t.bridge.count('cancel'), 1);
    });
  });
}
