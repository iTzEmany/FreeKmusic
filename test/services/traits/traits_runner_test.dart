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
  Future<List<PendingMeasure>> pendingSongs({int limit = 50, Set<int> skip = const {}}) async {
    queries++;
    return [
      for (final id in _pending.where((id) => !skip.contains(id)).take(limit))
        (id: id, path: '$id', sizeBytes: 1, mtimeMs: 1),
    ];
  }

  @override
  Future<void> saveMeasure(PendingMeasure t, {required double? bpm, required double intensity}) async =>
      measured.add(t.id);

  @override
  Future<void> saveMeasureError(PendingMeasure t, String error) async => errors[t.id] = error;
}

/// One song takes [song]; [started] lists the paths asked.
const song = Duration(seconds: 10);

const _off = (running: false, manual: false, paused: false, waiting: false);

class _Rig {
  _Rig(
    this.async,
    this.repo, {
    bool charging = false,
    Set<int> absent = const {},
    this.broken = const {},
    this.locked = const {},
    this.failPrepare = false,
  }) : absent = {...absent} {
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
      prepare: () async {
        if (failPrepare) throw Exception('no library');
      },
      onUnreachable: (n) => unreachable = n,
      stamp: (p) async {
        final gone = this.absent.contains(int.parse(p));
        if (statTime > Duration.zero) await Future<void>.delayed(statTime);
        return gone ? null : (size: sizes[int.parse(p)] ?? 1, mtimeMs: 1);
      },
      canRead: (p) async => !locked.contains(int.parse(p)),
    )..start();
    plug(charging);
  }

  final FakeAsync async;
  final _Repo repo;
  final Set<int> absent, broken, locked;
  final bool failPrepare;
  final sizes = <int, int>{};
  var statTime = Duration.zero;
  var unreachable = 0;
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
      expect(r.runner.state, _off);
      final queries = r.repo.queries;
      expect(queries, lessThan(5), reason: 'songs are read in blocks');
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

  test('a small battery batch goes to its end; what arrived meanwhile waits for the charger', () {
    _run((a) {
      final repo = _Repo(15);
      final r = _Rig(a, repo);
      r.pass(25);
      repo.songs.addAll([for (var i = 16; i <= 45; i++) i]);
      r.runner.poke();
      r.pass(600);
      expect(repo.measured, hasLength(15));
      r.plug(true);
      r.pass(600);
      expect(repo.measured, hasLength(45));
      r.end();
    });
  });

  test('the count of unreachable files goes away when songs that can be measured wait for the charger', () {
    _run((a) {
      final repo = _Repo(30);
      final r = _Rig(a, repo, absent: {for (var i = 1; i <= 30; i++) i});
      r.pass(60);
      expect(r.unreachable, 30);
      repo.songs.addAll([for (var i = 31; i <= 80; i++) i]);
      r.runner.poke();
      r.pass(60);
      expect(repo.measured, isEmpty);
      expect(r.unreachable, 0);
      r.end();
    });
  });

  test('«Misura ora» and a small batch do not wait for the user to stop', () {
    _run((a) {
      final big = _Rig(a, _Repo(30), charging: true);
      final small = _Rig(a, _Repo(30));
      big.activity.touch();
      small.activity.touch();
      big.runner.measureNow();
      small.repo.songs.removeRange(3, 30);
      small.runner.poke();
      a.flushMicrotasks();
      expect(big.started, [1]);
      expect(small.started, [1]);
      big.end();
      small.end();
    });
  });

  test('files back while one is being looked at are not left as unreachable', () {
    _run((a) {
      final r = _Rig(a, _Repo(1), absent: {1});
      r.statTime = const Duration(seconds: 1);
      r.runner.measureNow();
      a.elapse(const Duration(milliseconds: 500));
      r.absent.clear();
      r.runner.recheck();
      r.pass(60);
      expect(r.repo.measured, [1]);
      r.end();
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
      expect(r.runner.state, (running: false, manual: false, paused: true, waiting: false));
      r.runner.measureNow();
      r.pass(20);
      expect(r.repo.measured, [1, 2, 3]);
      r.end();
    });
  });

  test('a new plug-in ends the pause, a repeated «charging» does not', () {
    _run((a) {
      final r = _Rig(a, _Repo(30), charging: true);
      r.runner.pause();
      r.plug(true);
      r.pass(30);
      expect(r.runner.state.paused, isTrue);
      r.plug(false);
      r.plug(true);
      r.pass(30);
      expect(r.runner.state.paused, isFalse);
      expect(r.repo.measured, isNotEmpty);
      r.end();
    });
  });

  test('waiting for the user to stop: it says so and reads nothing', () {
    _run((a) {
      final r = _Rig(a, _Repo(30));
      r.activity.touch();
      r.plug(true);
      a.flushMicrotasks();
      expect(r.runner.state, (running: true, manual: false, paused: false, waiting: true),
          reason: 'the service starts while the app is still in front');
      final queries = r.repo.queries;
      for (var i = 0; i < 10; i++) {
        r.activity.touch();
        r.pass(3);
      }
      expect(r.started, isEmpty);
      expect(r.repo.queries, queries);
      r.pass(6);
      expect(r.started, [1]);
      expect(r.runner.state.waiting, isFalse);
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

  test('a library that does not load saves nothing', () {
    _run((a) {
      final r = _Rig(a, _Repo(3), failPrepare: true);
      r.pass(60);
      expect(r.started, isEmpty);
      expect(r.repo.errors, isEmpty);
      expect(r.repo.measured, isEmpty);
      expect(r.runner.state, _off);
      r.end();
    });
  });

  test('a file that cannot be opened now is skipped, not saved as unreadable', () {
    _run((a) {
      final r = _Rig(a, _Repo(3), broken: {1}, locked: {1});
      r.pass(60);
      expect(r.repo.errors, isEmpty);
      expect(r.repo.measured, [2, 3]);
      expect(r.unreachable, 1);
      r.end();
    });
  });

  test('removed or rewritten during the measure: neither result nor error is saved', () {
    _run((a) {
      final r = _Rig(a, _Repo(3), broken: {1});
      r.pass(5);
      r.absent.add(1);
      r.pass(10);
      r.sizes[2] = 2;
      r.pass(60);
      expect(r.repo.errors, isEmpty);
      expect(r.started, [1, 2, 3, 2], reason: 'the rewritten one is measured again, as it is now');
      expect(r.repo.measured, [3, 2]);
      r.end();
    });
  });

  test('absent files are skipped once, do not count towards the 20 and are looked at again on request', () {
    _run((a) {
      final repo = _Repo(4003);
      final r = _Rig(a, repo, absent: {for (var i = 1; i <= 4000; i++) i});
      r.pass(60);
      expect(repo.measured, [4001, 4002, 4003]);
      expect(repo.errors, isEmpty);
      expect(r.unreachable, 4000);
      expect(repo.queries, lessThan(200));
      final queries = repo.queries;
      r.runner.poke();
      r.pass(1);
      expect(repo.queries, queries + 1, reason: 'a write does not walk the absent files again');
      r.absent.remove(1);
      r.runner.recheck();
      r.pass(30);
      expect(repo.measured.last, 1);
      r.end();
    });
  });

  test('a new runner after a cut run starts from the first unmeasured song', () {
    _run((a) {
      final repo = _Repo(10);
      final first = _Rig(a, repo);
      first.pass(25);
      first.end();
      expect(repo.measured, [1, 2]);
      final second = _Rig(a, repo);
      second.pass(11);
      expect(second.started.first, 3);
      second.end();
    });
  });
}
