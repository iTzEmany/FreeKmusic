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

  test('resume after a suspend while paused: reopened, not playing', () async {
    final ev = _Events();
    final calls = <bool>[];
    ResumeWatcher(events: ev, isPlaying: () => false, reopen: ({required bool play}) async => calls.add(play)).start();
    ev.c.add(true);
    ev.c.add(false);
    await _tick();
    expect(calls, [false]);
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
