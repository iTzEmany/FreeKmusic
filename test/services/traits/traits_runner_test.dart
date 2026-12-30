import 'dart:async';

import 'package:codecore/data/repositories/track_traits_repository.dart';
import 'package:codecore/providers/user_activity_provider.dart';
import 'package:codecore/services/traits/traits_runner.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo extends Fake implements TrackTraitsRepository {
  _Repo(int n) : songs = List.generate(n, (i) => i + 1);

  final List<int> songs;
  final measured = <int>[];
  final errors = <int, String>{};
  var queries = 0;

  Iterable<int> get _pending => songs.where((id) => !measured.contains(id) && !errors.containsKey(id));

  @override
  Future<int> pendingCount() async => _pending.length;

  @override
  Future<PendingMeasure?> nextPending({Set<int> skip = const {}}) async {
    queries++;
    final id = _pending.where((id) => !skip.contains(id)).firstOrNull;
    return id == null ? null : (id: id, path: '$id', sizeBytes: 1, mtimeMs: 1);
  }

  @override
  Future<void> saveMeasure(PendingMeasure t, {required double? bpm, required double intensity}) async =>
      measured.add(t.id);

  @override
  Future<void> saveMeasureError(PendingMeasure t, String error) async => errors[t.id] = error;
}

/// One song takes [song]; [started] lists the paths asked.
const song = Duration(seconds: 10);

class _Rig {
  _Rig(this.async, this.repo, {bool charging = false, this.absent = const {}, this.broken = const {}}) {
    final clock = async.getClock(DateTime(2026, 6, 15, 12));
    activity = UserActivity(now: clock.now);
    runner = TraitsRunner(
      repository: repo,
      measure: (path) async {
        started.add(int.parse(path));
        await Future<void>.delayed(song);
        if (broken.contains(int.parse(path))) throw Exception('cannot decode');
        return (bpm: 100.0, intensity: 50.0);
      },
      charging: _power.stream,
      idle: () => activity.idleFor(TraitsRunner.idleSpan),
      exists: (p) => !absent.contains(int.parse(p)),
    )..start();
    plug(charging);
  }

  final FakeAsync async;
  final _Repo repo;
  final Set<int> absent, broken;
  final started = <int>[];
  final _power = StreamController<bool>();
  late final UserActivity activity;
  late final TraitsRunner runner;

  void plug(bool on) {
    _power.add(on);
    async.flushMicrotasks();
  }

  void pass(int seconds) => async.elapse(Duration(seconds: seconds));

  void end() {
    runner.dispose();
    _power.close();
    async.elapse(const Duration(minutes: 1));
    expect(async.pendingTimers, isEmpty);
  }
}

void _run(void Function(FakeAsync async) body) => fakeAsync(body);

void main() {
  test('on charge with the user idle it starts and measures everything, saving after each song', () {
    _run((a) {
      final r = _Rig(a, _Repo(30), charging: true);
      r.pass(11);
      expect(r.repo.measured, [1]);
      expect(r.runner.state.running, isTrue);
      r.pass(400);
      expect(r.repo.measured, hasLength(30));
      expect(r.runner.state, (running: false, manual: false, paused: false));
      final queries = r.repo.queries;
      r.pass(600);
      expect(r.repo.queries, queries, reason: 'nothing pending: no polling');
      r.end();
    });
  });

  test('unplugged it stops after the current song; plugged again it goes on from the next', () {
    _run((a) {
      final r = _Rig(a, _Repo(40), charging: true);
      r.pass(5);
      r.plug(false);
      r.pass(60);
      expect(r.repo.measured, [1]);
      expect(r.runner.state.running, isFalse);
      r.plug(true);
      r.pass(10);
      expect(r.repo.measured, [1, 2]);
      r.end();
    });
  });

  test('on battery 20 songs are all measured, 21 none', () {
    _run((a) {
      final few = _Rig(a, _Repo(20));
      final many = _Rig(a, _Repo(21));
      a.elapse(const Duration(minutes: 10));
      expect(few.repo.measured, hasLength(20));
      expect(many.started, isEmpty);
      expect(many.runner.state.running, isFalse);
      few.end();
      many.end();
    });
  });

  test('«Misura ora» on battery runs to the end', () {
    _run((a) {
      final r = _Rig(a, _Repo(25));
      r.runner.measureNow();
      r.pass(300);
      expect(r.repo.measured, hasLength(25));
      expect(r.runner.state.manual, isFalse);
      r.end();
    });
  });

  test('«Pausa» stops and keeps what was done, also against new songs; «Misura ora» resumes', () {
    _run((a) {
      final r = _Rig(a, _Repo(30), charging: true);
      r.pass(5);
      r.runner.pause();
      r.pass(60);
      r.runner.poke();
      r.pass(60);
      expect(r.repo.measured, [1]);
      expect(r.runner.state, (running: false, manual: false, paused: true));
      r.runner.measureNow();
      r.pass(20);
      expect(r.repo.measured, [1, 2, 3]);
      r.end();
    });
  });

  test('a new plug-in ends the pause', () {
    _run((a) {
      final r = _Rig(a, _Repo(30), charging: true);
      r.runner.pause();
      r.pass(60);
      r.plug(false);
      r.plug(true);
      r.pass(30);
      expect(r.runner.state.paused, isFalse);
      expect(r.repo.measured, isNotEmpty);
      r.end();
    });
  });

  test('a touch while waiting delays the start by the idle time', () {
    _run((a) {
      final r = _Rig(a, _Repo(30));
      r.activity.touch();
      r.plug(true);
      r.pass(3);
      r.activity.touch();
      r.pass(4);
      expect(r.started, isEmpty);
      expect(r.runner.state.running, isTrue, reason: 'the service starts while the app is still in front');
      r.pass(2);
      expect(r.started, [1]);
      r.end();
    });
  });

  test('an error is saved and the next song goes on', () {
    _run((a) {
      final r = _Rig(a, _Repo(3), broken: {1});
      r.pass(60);
      expect(r.repo.errors.keys, [1]);
      expect(r.repo.measured, [2, 3]);
      r.end();
    });
  });

  test('an absent file is skipped, not saved, and does not loop', () {
    _run((a) {
      final r = _Rig(a, _Repo(3), absent: {1});
      r.runner.measureNow();
      r.pass(60);
      expect(r.started, [2, 3]);
      expect(r.repo.errors, isEmpty);
      expect(r.runner.state, (running: false, manual: false, paused: false));
      r.end();
    });
  });

  test('a new runner after a cut run starts from the first unmeasured song', () {
    _run((a) {
      final repo = _Repo(10);
      final first = _Rig(a, repo);
      first.pass(25);
      first.end();
      final done = [...repo.measured];
      expect(done, [1, 2]);
      final second = _Rig(a, repo);
      second.pass(11);
      expect(second.started.first, 3);
      second.end();
    });
  });
}
