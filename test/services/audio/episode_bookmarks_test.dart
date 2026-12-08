import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/audio/episode_bookmarks.dart';
import 'package:flutter_test/flutter_test.dart';

class _Track implements Track {
  _Track(this.id, {this.kind = 0, this.resumePositionMs});
  @override
  final int id;
  @override
  final int kind;
  @override
  final int? resumePositionMs;
  @override
  String get title => 't$id';
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  late Track? cur;
  var pos = Duration.zero;
  var seeking = false;
  late List<(int, int?)> writes;
  late List<int> heard;
  late List<int> resumed;
  late EpisodeBookmarks b;

  setUp(() {
    cur = null;
    pos = Duration.zero;
    seeking = false;
    writes = [];
    heard = [];
    resumed = [];
    b = EpisodeBookmarks(
      current: () => cur,
      position: () => pos,
      seeking: () => seeking,
      lengthOf: (_) => 100 * 60 * 1000,
      setResumePosition: (id, ms) async => writes.add((id, ms)),
      onEpisodeHeard: heard.add,
      onEpisodeResumed: resumed.add,
    );
  });

  test('an episode in the middle is saved once and told as resumed once', () async {
    cur = _Track(1, kind: 1);
    pos = const Duration(minutes: 10);
    b.save();
    b.save(); // same place: no second write, no second telling
    await pumpEventQueue();
    expect(writes, [(1, 600000)]);
    expect(resumed, [1]);
    expect(heard, isEmpty);
  });

  test('an episode past 95 % is told as heard, no place kept', () async {
    cur = _Track(1, kind: 1);
    pos = const Duration(minutes: 97);
    b.save();
    await pumpEventQueue();
    expect(heard, [1]);
    expect(writes, isEmpty);
  });

  test('no save while seeking, for noSaveId, or short music', () async {
    cur = _Track(1, kind: 1);
    pos = const Duration(minutes: 10);
    seeking = true;
    b.save();
    seeking = false;
    b.noSaveId = 1;
    b.save();
    cur = _Track(2);
    pos = const Duration(seconds: 5);
    b.save();
    await pumpEventQueue();
    expect(writes, isEmpty);
  });

  test('heardByHand forgets the place and stops saving until unheardByHand', () async {
    cur = _Track(1, kind: 1);
    pos = const Duration(minutes: 10);
    b.heardByHand(1);
    b.save();
    await pumpEventQueue();
    expect(writes, [(1, null)]);
    b.unheardByHand(1);
    b.save();
    await pumpEventQueue();
    expect(writes.last, (1, 600000));
  });

  test('a failing callback or write is logged, never thrown', () async {
    final failing = EpisodeBookmarks(
      current: () => cur,
      position: () => pos,
      seeking: () => false,
      lengthOf: (_) => 100 * 60 * 1000,
      setResumePosition: (_, _) => throw StateError('disk'),
      onEpisodeResumed: (_) => throw StateError('cb'),
    );
    cur = _Track(1, kind: 1);
    pos = const Duration(minutes: 10);
    failing.save();
    await pumpEventQueue();
  });

  test('finished track: episode heard, bookmark erased', () async {
    cur = _Track(1, kind: 1, resumePositionMs: 5000);
    b.forgetOfFinished();
    await pumpEventQueue();
    expect(heard, [1]);
    expect(writes, [(1, null)]);
    cur = _Track(2); // no bookmark: nothing to erase
    b.forgetOfFinished();
    await pumpEventQueue();
    expect(writes.length, 1);
  });
}
