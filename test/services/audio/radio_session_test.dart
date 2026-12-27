import 'package:flutter/foundation.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/audio/radio_session.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';

RadioStation station(String id, {String url = ''}) => RadioStation(
      id: id,
      name: 'Radio $id',
      streamUrl: url.isEmpty ? 'http://radio.test/$id' : url,
    );

void main() {
  late FakeBackend backend;
  late PlayQueue queue;
  late OnlineEntries online;
  late RadioEntry entry;
  late int token;
  late int idles;
  late int loadings;
  late int airChanges;
  late List<String> failures;
  late List<(List<int>, int)> started;
  late DateTime clock;
  late RadioSession radio;
  late RadioEntry? queued; // what the queue points at

  setUp(() {
    backend = FakeBackend();
    queue = PlayQueue();
    online = OnlineEntries();
    final id = online.registerRadio(station('a'));
    entry = online.radioOf(id)!;
    token = 1;
    idles = loadings = airChanges = 0;
    failures = [];
    started = [];
    clock = DateTime(2026);
    queued = entry;
    radio = RadioSession(
      backend: backend,
      queue: queue,
      online: () => online,
      nowPlaying: () => entry,
      queueRadio: () => queued,
      loadToken: () => token,
      startList: (ids, i) async => started.add(([for (final q in ids) q.value], i)),
      publishLoading: () => loadings++,
      republish: () {},
      goIdle: () => idles++,
      onFailure: (s) => failures.add(s.id),
      onAirChanged: () => airChanges++,
      now: () => clock,
    );
  });

  test('playStations sets shuffle and repeat aside, leaveMode gives them back', () async {
    queue.shuffle = true;
    queue.repeat = PlayRepeat.all;
    await radio.playStations([station('a'), station('b')], 1);
    expect(queue.shuffle, isFalse);
    expect(queue.repeat, PlayRepeat.off);
    expect(started.single.$1, hasLength(2));
    expect(started.single.$2, 1);
    radio.leaveMode();
    expect(queue.shuffle, isTrue);
    expect(queue.repeat, PlayRepeat.all);
  });

  test('streamUri refuses an address without scheme', () {
    expect(() => radio.streamUri(station('x', url: 'nope')), throwsA(isA<BackendException>()));
    expect(radio.streamUri(station('x')).host, 'radio.test');
  });

  test('on-air text is cleaned, announced once and cleared', () async {
    final seen = <String?>[];
    radio.onAirStream.listen(seen.add);
    radio.onStreamTitle('Queen - Radio Ga Ga');
    radio.onStreamTitle('Queen - Radio Ga Ga');
    expect(radio.onAir, 'Queen - Radio Ga Ga');
    expect(airChanges, 1);
    radio.clearOnAir();
    await pumpEventQueue();
    expect(seen, ['Queen - Radio Ga Ga', null]);
  });

  test('after 3 failed attempts it gives up: failure told, idle, never another station', () {
    fakeAsync((fa) {
      backend.failing.add(entry.station.streamUrl);
      radio.loadFailed(entry, token);
      fa.elapse(const Duration(seconds: 2));
      fa.elapse(const Duration(seconds: 5));
      fa.elapse(const Duration(seconds: 15));
      fa.flushMicrotasks();
      expect(failures, ['a']);
      expect(idles, 1);
      expect(backend.loadedUris, isEmpty);
    });
  });

  test('a retry of a load that is no longer current does nothing', () {
    fakeAsync((fa) {
      radio.loadFailed(entry, token);
      token++;
      fa.elapse(const Duration(seconds: 3));
      expect(backend.loadedUris, isEmpty);
    });
  });

  test('a drop while playing retries and a reconnection plays again', () {
    fakeAsync((fa) {
      final dropped = radio.onBackendState(entry, BackendState.error, wasPlaying: true, wasLive: true);
      expect(dropped, isTrue);
      fa.elapse(const Duration(seconds: 2));
      fa.flushMicrotasks();
      expect(backend.loadedUris.single.uri.toString(), 'http://radio.test/a');
      expect(backend.playing, isTrue);
    });
  });

  test('a drop while paused is remembered: the next play connects again', () {
    final dropped = radio.onBackendState(entry, BackendState.completed, wasPlaying: false, wasLive: false);
    expect(dropped, isTrue);
    expect(radio.wentStale(), isTrue);
    expect(backend.loadedUris, isEmpty);
  });

  test('a radio paused for more than 30 s has lost its stream', () {
    radio.onBackendState(entry, BackendState.paused, wasPlaying: true, wasLive: true);
    expect(radio.wentStale(), isFalse);
    clock = clock.add(const Duration(seconds: 31));
    expect(radio.wentStale(), isTrue);
  });

  RadioSession build({void Function()? publishLoading, void Function(RadioStation)? onFailure}) => RadioSession(
        backend: backend,
        queue: queue,
        online: () => online,
        nowPlaying: () => entry,
        queueRadio: () => queued,
        loadToken: () => token,
        startList: (ids, i) async {},
        publishLoading: publishLoading ?? () => loadings++,
        republish: () {},
        goIdle: () => idles++,
        onFailure: onFailure ?? (s) => failures.add(s.id),
        onAirChanged: () {},
        now: () => clock,
      );

  void drop({bool live = true}) => radio.onBackendState(entry, BackendState.error, wasPlaying: true, wasLive: live);

  test('a second drop while a retry is pending does not start a second one', () {
    fakeAsync((fa) {
      drop();
      drop();
      fa.elapse(const Duration(seconds: 2));
      fa.flushMicrotasks();
      expect(backend.loadedUris, hasLength(1));
      expect(loadings, 2); // one «loading» for the schedule, one for the reconnection
    });
  });

  test('a drop while a load or reconnection is in flight is not new', () {
    fakeAsync((fa) {
      radio.busy = true;
      drop();
      fa.elapse(const Duration(seconds: 3));
      expect(loadings, 0);
      expect(backend.loadedUris, isEmpty);
    });
  });

  test('a late drop of a station already left does not retry it', () {
    fakeAsync((fa) {
      queued = online.radioOf(online.registerRadio(station('b')));
      drop();
      fa.elapse(const Duration(seconds: 3));
      expect(loadings, 0);
      expect(backend.loadedUris, isEmpty);
    });
  });

  test('a stream that plays for 10 s earns a fresh set of attempts', () {
    fakeAsync((fa) {
      radio.loadFailed(entry, token); // 1 attempt used
      fa.elapse(const Duration(seconds: 2));
      fa.flushMicrotasks();
      radio.onBackendState(entry, BackendState.playing, wasPlaying: false, wasLive: true);
      fa.elapse(const Duration(seconds: 10));
      backend.failing.add(entry.station.streamUrl);
      radio.reconnect(entry, token); // fails: with 3 fresh attempts the next ones come after 2, 5 and 15 s
      fa.elapse(const Duration(seconds: 21));
      fa.flushMicrotasks();
      expect(failures, isEmpty);
      fa.elapse(const Duration(seconds: 1));
      fa.flushMicrotasks();
      expect(failures, ['a']);
    });
  });

  test('a stream that drops before 10 s does not earn them', () {
    fakeAsync((fa) {
      radio.loadFailed(entry, token); // 1 attempt used
      fa.elapse(const Duration(seconds: 2));
      fa.flushMicrotasks();
      radio.onBackendState(entry, BackendState.playing, wasPlaying: false, wasLive: true);
      fa.elapse(const Duration(seconds: 9));
      radio.onBackendState(entry, BackendState.paused, wasPlaying: true, wasLive: true); // the timer is cancelled
      fa.elapse(const Duration(seconds: 5));
      backend.failing.add(entry.station.streamUrl);
      radio.reconnect(entry, token);
      fa.elapse(const Duration(seconds: 21));
      fa.flushMicrotasks();
      expect(failures, ['a']);
    });
  });

  test('resume() cancels a pending retry and starts with fresh attempts', () {
    fakeAsync((fa) {
      radio.loadFailed(entry, token); // a retry in 2 s, 1 attempt used
      radio.resume(entry, token);
      fa.flushMicrotasks();
      expect(backend.loadedUris, hasLength(1));
      fa.elapse(const Duration(seconds: 3));
      fa.flushMicrotasks();
      expect(backend.loadedUris, hasLength(1), reason: 'the old timer is gone');
    });
    fakeAsync((fa) {
      backend.loadedUris.clear();
      backend.failing.add(entry.station.streamUrl);
      radio.loadFailed(entry, token); // 1 attempt used
      radio.resume(entry, token); // fails: the next attempt is the first of a fresh set: 2 s
      fa.flushMicrotasks();
      backend.failing.clear();
      fa.elapse(const Duration(seconds: 2));
      fa.flushMicrotasks();
      expect(backend.loadedUris, hasLength(1));
    });
  });

  test('resetForJam stops the timers and attempts and drops the on-air text', () {
    fakeAsync((fa) {
      radio.onStreamTitle('Queen - Radio Ga Ga');
      radio.loadFailed(entry, token);
      radio.resetForJam();
      fa.elapse(const Duration(seconds: 3));
      expect(backend.loadedUris, isEmpty);
      expect(radio.onAir, isNull);
      expect(radio.busy, isFalse);
    });
  });

  test('reset forgets a stale stream and the pause', () {
    radio.onBackendState(entry, BackendState.paused, wasPlaying: true, wasLive: true);
    radio.onBackendState(entry, BackendState.completed, wasPlaying: false, wasLive: false); // stale
    clock = clock.add(const Duration(minutes: 5));
    expect(radio.wentStale(), isTrue);
    radio.reset();
    expect(radio.wentStale(), isFalse);
  });

  test('a reconnection superseded while loading does not play', () async {
    final done = radio.reconnect(entry, token);
    token++;
    await done;
    expect(backend.playing, isFalse);
    expect(radio.busy, isTrue, reason: 'the newer load owns the flag');
  });

  test('playStations twice keeps the shuffle and repeat of before the first radio', () async {
    queue.shuffle = true;
    queue.repeat = PlayRepeat.all;
    await radio.playStations([station('a')], 0);
    await radio.playStations([station('b')], 0);
    radio.leaveMode();
    expect(queue.shuffle, isTrue);
    expect(queue.repeat, PlayRepeat.all);
  });

  test('paused for exactly 30 s is not stale yet; a pause that was not playing is not counted', () {
    radio.onBackendState(entry, BackendState.paused, wasPlaying: true, wasLive: true);
    clock = clock.add(RadioSession.resumeAfter);
    expect(radio.wentStale(), isFalse);
    radio.reset();
    radio.onBackendState(entry, BackendState.paused, wasPlaying: false, wasLive: true);
    clock = clock.add(const Duration(minutes: 5));
    expect(radio.wentStale(), isFalse);
  });

  test('giving up goes idle even when telling the failure throws', () {
    fakeAsync((fa) {
      backend.failing.add(entry.station.streamUrl);
      final r = build(onFailure: (_) => throw StateError('hook failed'));
      r.loadFailed(entry, token);
      fa.elapse(const Duration(seconds: 2));
      fa.elapse(const Duration(seconds: 5));
      fa.elapse(const Duration(seconds: 15));
      fa.flushMicrotasks();
      expect(idles, 1);
    });
  });

  test('a new attempt that cannot be scheduled goes idle instead of hanging on «loading»', () async {
    final r = build(publishLoading: () => throw StateError('publish failed'));
    await r.reconnect(entry, token);
    expect(idles, 1);
  });

  group('reconnect logs every failure (F-1112)', () {
    late List<String> logged;
    late DebugPrintCallback before;
    setUp(() {
      logged = [];
      before = debugPrint;
      debugPrint = (m, {wrapWidth}) => logged.add(m ?? '');
    });
    tearDown(() => debugPrint = before);

    test('a failure before the load is logged and does not escape', () async {
      var calls = 0;
      final r = RadioSession(
        backend: backend,
        queue: queue,
        online: () => online,
        nowPlaying: () => entry,
        queueRadio: () => entry,
        loadToken: () => token,
        startList: (ids, i) async {},
        publishLoading: () {
          if (calls++ == 0) throw StateError('publish failed');
        },
        republish: () {},
        goIdle: () {},
        onFailure: (_) {},
        onAirChanged: () {},
        now: () => clock,
      );
      addTearDown(r.cancelTimers); // the retry Timer is real: it must not outlive a failing expect
      await r.reconnect(entry, token);
      expect(logged.any((l) => l.contains('radio reconnection failed') && l.contains('publish failed')), isTrue);
    });

    test('a failure of a load that is no longer current is logged too', () async {
      backend.failing.add(entry.station.streamUrl);
      final done = radio.reconnect(entry, token);
      token++;
      await done;
      expect(logged.any((l) => l.contains('radio reconnection failed')), isTrue);
      expect(loadings, 1); // no new attempt for a stale load
    });
  });

  test('a pause during the wait cancels the attempt, also one already loading', () {
    fakeAsync((async) {
      radio.scheduleRetry(entry, token);
      expect(radio.hold(), isTrue);
      async.elapse(const Duration(minutes: 1));
      expect(backend.loadedUris, isEmpty);
      expect(radio.retryAt, isNull);
      expect(radio.wentStale(), isTrue, reason: 'play connects again');
      // A drop seen while held asks for nothing.
      radio.onBackendState(entry, BackendState.error, wasPlaying: false, wasLive: true);
      expect(radio.retryAt, isNull);

      radio.resume(entry, token);
      radio.hold(); // while the stream is opening
      async.flushMicrotasks();
      expect(backend.playing, isFalse);
    });
  });
}
