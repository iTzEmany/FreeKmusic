import 'dart:async';

import 'package:codecore/core/network_kind.dart';
import 'package:codecore/core/platform.dart' show debugIsAndroidOverride;
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/activity_providers.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/enrich_completer_providers.dart';
import 'package:codecore/providers/online_providers.dart';
import 'package:codecore/providers/player_streams.dart' show isPlayingProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show networkProbeProvider;
import 'package:codecore/providers/startup_providers.dart';
import 'package:codecore/providers/user_activity_provider.dart';
import 'package:codecore/data/repositories/track_identity.dart' show kRecogVersion;
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/enrich_fakes.dart';
import '../support/wait_until.dart';

class _Settings extends SettingsNotifier {
  @override
  AppSettings build() => helpersOff(autoLyrics: true);
}

class _Life extends AppLifecycleNotifier {
  _Life(this.start);

  final AppLifecycleState start;

  @override
  AppLifecycleState? build() => start;

  void put(AppLifecycleState s) => state = s;
}

class _Net extends NetworkProbe {
  _Net() : super(android: false);

  @override
  Stream<void> get changes => const Stream<void>.empty();

  @override
  Future<NetworkKind> current() async => const NetworkKind();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late EnrichRig r;
  late ProviderContainer c;
  late StreamController<bool> playing;
  var n = 0;

  _Life life() => c.read(appLifecycleProvider.notifier) as _Life;

  // Negative wait: nothing must happen. Turns of the event queue, no clock.
  Future<void> quiet() => pumpEventQueue(times: 200);

  /// Opens the container and the start wiring; [state] is the lifecycle at the settled start.
  Future<void> open(AppLifecycleState state, {bool android = true}) async {
    debugIsAndroidOverride = android;
    SharedPreferences.setMockInitialValues({'recogPassDone': kRecogVersion});
    final store = SettingsStore(await SharedPreferences.getInstance());
    r = EnrichRig();
    playing = StreamController<bool>.broadcast();
    c = ProviderContainer(
      overrides: [
        settingsStoreProvider.overrideWithValue(store),
        databaseProvider.overrideWithValue(r.db),
        enrichEngineProvider.overrideWithValue(r.engine),
        creditsRepositoryProvider.overrideWithValue(r.credits),
        settingsProvider.overrideWith(_Settings.new),
        userActivityProvider.overrideWithValue(UserActivity()),
        activityProvider.overrideWithValue(const ActivityState([], [])),
        networkProbeProvider.overrideWithValue(_Net()),
        isPlayingProvider.overrideWith((ref) => playing.stream),
        appLifecycleProvider.overrideWith(() => _Life(state)),
        startupSettledProvider.overrideWith((ref) async {}),
      ],
    );
    await r.add(path: '/t${n++}.mp3');
    c.listen(isPlayingProvider, (_, _) {}); // a live listener, as in the app
    c.listen(enrichCompleterStartProvider, (_, _) {});
  }

  setUp(() => debugIsAndroidOverride = null);
  tearDown(() async {
    debugIsAndroidOverride = null;
    c.dispose();
    await playing.close();
    await r.dispose();
  });

  Future<void> running() => waitUntil(() => r.chain.calls >= 1, timeout: const Duration(seconds: 30), reason: 'a request');

  test('background and not playing: no request starts', () async {
    await open(AppLifecycleState.paused);
    await quiet();
    expect(r.chain.calls, 0);
  });

  test('background but playing: it runs', () async {
    await open(AppLifecycleState.paused);
    playing.add(true);
    await running();
  });

  test('foreground: it runs', () async {
    await open(AppLifecycleState.resumed);
    await running();
  });

  test('back to the foreground, or Play, resumes it', () async {
    await open(AppLifecycleState.hidden);
    await quiet();
    expect(r.chain.calls, 0);
    life().put(AppLifecycleState.resumed);
    await running();
  });

  test('Play while in the background resumes it', () async {
    await open(AppLifecycleState.paused);
    await quiet();
    playing.add(true);
    await running();
  });

  test('a run in flight stops when the app leaves and nothing plays; the track stays untouched', () async {
    await open(AppLifecycleState.resumed);
    await r.add(path: '/t${n++}.mp3');
    r.chain.hold = Completer<void>();
    await running();
    life().put(AppLifecycleState.paused);
    await quiet();
    r.chain.hold!.complete();
    await waitUntil(() => !c.read(enrichCompleterProvider).running, timeout: const Duration(seconds: 30), reason: 'the run ends');
    expect(r.chain.calls, 1, reason: 'the second track was never asked');
    final left = await r.credits.enrichCounts(autoParts(helpersOff(autoLyrics: true)), DateTime.now());
    expect(left.complete, 0, reason: 'nothing marked as done, not found or failed');
  });

  test('a manual pause stays a pause after coming back to the foreground', () async {
    await open(AppLifecycleState.resumed);
    await running();
    await waitUntil(() => !c.read(enrichCompleterProvider).running, timeout: const Duration(seconds: 30), reason: 'ends');
    c.read(enrichCompleterProvider.notifier).pause();
    life().put(AppLifecycleState.paused);
    life().put(AppLifecycleState.resumed);
    await quiet();
    expect(c.read(enrichCompleterProvider).running, isFalse);
  });

  test('a manual pause survives a recheck that stops the run', () async {
    await open(AppLifecycleState.resumed);
    await r.add(path: '/t${n++}.mp3');
    r.chain.hold = Completer<void>();
    await running();
    final notifier = c.read(enrichCompleterProvider.notifier);
    notifier.pause();
    life().put(AppLifecycleState.paused); // blocked now: recheck would cancel()
    await quiet();
    expect(c.read(enrichCompleterProvider).paused, isTrue);
    r.chain.hold!.complete();
    await waitUntil(() => !c.read(enrichCompleterProvider).running, timeout: const Duration(seconds: 30), reason: 'the run ends');
    expect(c.read(enrichCompleterProvider).paused, isTrue);
  });

  test('a Play/Pause that does not change the blocked state does not ask for another round', () async {
    await open(AppLifecycleState.resumed);
    await r.add(path: '/t${n++}.mp3');
    r.chain.hold = Completer<void>();
    await running();
    final notifier = c.read(enrichCompleterProvider.notifier);
    await notifier.recheck(); // evaluated once: not blocked
    playing.add(true);
    await quiet();
    playing.add(false);
    await quiet();
    expect(notifier.askedAgain, isFalse, reason: 'no flip, no second round queued behind this one');
    r.chain.hold!.complete();
  });

  test('not Android: the condition is ignored', () async {
    await open(AppLifecycleState.paused, android: false);
    await running();
  });
}
