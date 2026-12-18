import 'dart:async';

import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/audio/crossfade_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';

class _FakeTimer implements Timer {
  bool active = true;
  @override
  void cancel() => active = false;
  @override
  bool get isActive => active;
  @override
  int get tick => 0;
}

void main() {
  late List<FakeBackend> fakes;
  late List<_FakeTimer> timers;
  late List<void Function()> callbacks;
  late CrossfadeEngine engine;

  setUp(() {
    fakes = [];
    timers = [];
    callbacks = [];
    engine = CrossfadeEngine(() {
      final f = FakeBackend();
      fakes.add(f);
      return f;
    }, ticker: (p, cb) {
      final t = _FakeTimer();
      timers.add(t);
      callbacks.add(cb);
      return t;
    });
    engine.position.listen((_) {});
  });
  tearDown(() => engine.dispose());

  Future<void> pump() => Future<void>.delayed(const Duration(milliseconds: 2));
  Future<void> at(Duration p) async {
    fakes[0].posC.add(p);
    await pump();
  }

  void tick([int n = 1]) {
    for (var i = 0; i < n; i++) {
      if (timers.last.active) callbacks.last();
    }
  }

  double vol() => fakes[0].volumes.last;
  Future<void> loadWith(Clip? clip, {int seconds = 100}) async {
    await engine.load('/m/a.mp3', clip: clip);
    fakes[0].stateC.add(BackendState.playing);
    fakes[0].durC.add(Duration(seconds: seconds));
    await pump();
  }

  const both = Clip(startMs: 35000, endMs: 230000);

  test('start point: silent until the first position, then ramps up to 1', () async {
    await loadWith(both);
    expect(vol(), 0);
    await at(Duration.zero);
    expect(timers, hasLength(1));
    tick(5);
    expect(vol(), closeTo(0.5, 1e-9));
    tick(5);
    expect(vol(), 1);
    expect(timers.last.active, isFalse);
  });

  test('end point: ramps down over the last 0.5 s, not before', () async {
    await loadWith(const Clip(startMs: 0, endMs: 230000));
    await at(const Duration(seconds: 98));
    expect(timers, isEmpty);
    expect(vol(), 1);
    await at(const Duration(milliseconds: 99500));
    expect(timers, hasLength(1));
    tick(10);
    expect(vol(), closeTo(0, 1e-9));
  });

  test('only a start point: nothing at the end of the file', () async {
    await loadWith(const Clip(startMs: 35000));
    await at(Duration.zero);
    tick(10);
    await at(const Duration(milliseconds: 99700));
    expect(timers, hasLength(1)); // only the ramp up
    expect(vol(), 1);
  });

  test('untrimmed track: no ramp, no change', () async {
    await loadWith(null);
    await at(Duration.zero);
    await at(const Duration(milliseconds: 99700));
    expect(timers, isEmpty);
    expect(fakes[0].volumes.where((v) => v != 1), isEmpty);
  });

  test('seek mid-ramp brings the volume back to 1', () async {
    await loadWith(both);
    await at(Duration.zero);
    tick(3);
    expect(vol(), lessThan(1));
    await engine.seek(const Duration(seconds: 50));
    expect(vol(), 1);
    expect(timers.last.active, isFalse);
  });

  test('pause mid-ramp brings the volume back to 1', () async {
    await loadWith(both);
    await at(Duration.zero);
    tick(3);
    await engine.pause();
    expect(vol(), 1);
  });

  test('a new load mid-ramp-out resets to the new track state', () async {
    await loadWith(const Clip(startMs: 0, endMs: 230000));
    await at(const Duration(milliseconds: 99700));
    tick(3);
    await engine.load('/m/b.mp3');
    expect(vol(), 1);
  });

  test('with a crossfade armed the end ramp never runs', () async {
    engine.crossfade = const Duration(seconds: 6);
    await loadWith(const Clip(startMs: 0, endMs: 230000));
    await engine.setNext('/m/b.mp3');
    fakes[1].durC.add(const Duration(seconds: 80));
    await pump();
    await at(const Duration(seconds: 94)); // crossfade starts
    final started = timers.length;
    await at(const Duration(milliseconds: 99700));
    expect(timers, hasLength(started)); // only the crossfade ticker
    expect(fakes[0].volumes.every((v) => v >= 0), isTrue);
  });

  test('a clipped incoming track is not faded in on top of the crossfade', () async {
    engine.crossfade = const Duration(seconds: 6);
    await loadWith(null);
    await engine.setNext('/m/b.mp3', clip: both);
    fakes[1].durC.add(const Duration(seconds: 80));
    await pump();
    await at(const Duration(seconds: 94));
    tick(20); // whole crossfade
    expect(fakes[1].volumes.last, 1);
    expect(timers, hasLength(1));
  });

  test('loaded paused: the ramp up waits until the track plays', () async {
    await loadWith(both);
    fakes[0].stateC.add(BackendState.paused);
    await pump();
    await at(Duration.zero);
    expect(timers, isEmpty);
    expect(vol(), 0);
    fakes[0].stateC.add(BackendState.playing);
    await pump();
    await at(const Duration(milliseconds: 100));
    expect(timers, hasLength(1));
  });

  test('end ramp window grows with the speed; at or past the end nothing starts', () async {
    await loadWith(const Clip(startMs: 0, endMs: 230000));
    await engine.setSpeed(2);
    await at(const Duration(milliseconds: 98900)); // 1.1 s left: outside the 0.5 s * 2 window
    expect(timers, isEmpty);
    await at(const Duration(milliseconds: 99200)); // 0.8 s left <= 1.0 s
    expect(timers, hasLength(1));
  });

  test('a position at the end of the part starts no ramp', () async {
    await loadWith(const Clip(startMs: 0, endMs: 230000));
    await at(const Duration(seconds: 100));
    await at(const Duration(seconds: 101));
    expect(timers, isEmpty);
  });
}
