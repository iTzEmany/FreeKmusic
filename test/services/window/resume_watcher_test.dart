import 'dart:async';

import 'package:codecore/services/window/resume_watcher.dart';
import 'package:flutter_test/flutter_test.dart';

class _Events implements PowerEvents {
  final c = StreamController<bool>.broadcast();
  @override
  Stream<bool> get sleeping => c.stream;
  @override
  Future<void> dispose() async {}
}

Future<void> _tick() => Future<void>.delayed(Duration.zero);

void main() {
  test('resume after a suspend while playing: the backend is reopened and plays', () async {
    final ev = _Events();
    final calls = <bool>[];
    var playing = true;
    ResumeWatcher(events: ev, isPlaying: () => playing, reopen: ({required bool play}) async => calls.add(play)).start();
    ev.c.add(true);
    await _tick();
    playing = false; // the dead output makes the state drift: only the moment of sleeping counts
    ev.c.add(false);
    await _tick();
    expect(calls, [true]);
  });

  test('resume after a suspend while paused: nothing is reopened (the next play loads it)', () async {
    final ev = _Events();
    final calls = <bool>[];
    ResumeWatcher(events: ev, isPlaying: () => false, reopen: ({required bool play}) async => calls.add(play)).start();
    ev.c.add(true);
    ev.c.add(false);
    await _tick();
    expect(calls, isEmpty);
  });

  test('nothing to reopen (ended, idle, empty queue, Jam guest): skipped', () async {
    final ev = _Events();
    final calls = <bool>[];
    ResumeWatcher(
      events: ev,
      isPlaying: () => true,
      canReopen: () => false,
      reopen: ({required bool play}) async => calls.add(play),
    ).start();
    ev.c.add(true);
    ev.c.add(false);
    await _tick();
    expect(calls, isEmpty);
  });

  test('an online item waits for the network, with a bounded backoff', () async {
    final ev = _Events();
    final calls = <bool>[];
    final waits = <Duration>[];
    var checks = 0;
    ResumeWatcher(
      events: ev,
      isPlaying: () => true,
      needsNetwork: () => true,
      hasNetwork: () async => ++checks >= 3,
      delay: (d) async => waits.add(d),
      reopen: ({required bool play}) async => calls.add(play),
    ).start();
    ev.c.add(true);
    ev.c.add(false);
    await _tick();
    expect(calls, [true]);
    expect(waits.length, 2);
    expect(waits[1], greaterThan(waits[0]));
  });

  test('an online item with the network never back: gives up after the bound, no reopen', () async {
    final ev = _Events();
    final calls = <bool>[];
    var waits = 0;
    ResumeWatcher(
      events: ev,
      isPlaying: () => true,
      needsNetwork: () => true,
      hasNetwork: () async => false,
      delay: (_) async => waits++,
      reopen: ({required bool play}) async => calls.add(play),
    ).start();
    ev.c.add(true);
    ev.c.add(false);
    await _tick();
    expect(calls, isEmpty);
    expect(waits, inInclusiveRange(1, 10));
  });

  test('a resume with no suspend seen does nothing; a failing reopen is logged, not thrown', () async {
    final ev = _Events();
    var n = 0;
    ResumeWatcher(events: ev, isPlaying: () => true, reopen: ({required bool play}) async {
      n++;
      throw StateError('mpv gone');
    }).start();
    ev.c.add(false);
    await _tick();
    expect(n, 0);
    ev.c.add(true);
    ev.c.add(false);
    await _tick();
    expect(n, 1);
  });
}
