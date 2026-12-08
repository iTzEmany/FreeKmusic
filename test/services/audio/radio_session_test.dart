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
    radio = RadioSession(
      backend: backend,
      queue: queue,
      online: () => online,
      nowPlaying: () => entry,
      queueRadio: () => entry,
      loadToken: () => token,
      startList: (ids, i) async => started.add((ids, i)),
      publishLoading: () => loadings++,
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
        goIdle: () {},
        onFailure: (_) {},
        onAirChanged: () {},
        now: () => clock,
      );
      await r.reconnect(entry, token);
      expect(logged.any((l) => l.contains('radio reconnection failed') && l.contains('publish failed')), isTrue);
      r.cancelTimers();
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
}
