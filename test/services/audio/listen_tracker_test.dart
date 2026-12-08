import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/services/audio/listen_tracker.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _Track implements Track {
  _Track(this.kind);
  @override
  final int kind;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Records what the tracker writes instead of using a database.
class _Spy extends PlayHistoryRepository {
  _Spy(super.db);
  final started = <({int id, int ms, int? context, String? uuid})>[];
  final finished = <int>[];
  @override
  Future<int> start(int trackId, int playedAt,
      {int? context, String? contextName, String? contextUuid, int msPlayed = 0}) async {
    started.add((id: trackId, ms: msPlayed, context: context, uuid: contextUuid));
    return 7;
  }

  @override
  Future<void> finish(int playId, int msPlayed) async => finished.add(msPlayed);
}

void main() {
  late AppDatabase db;
  late _Spy spy;
  var playing = true;
  var speed = 1.0;
  var record = true;
  late ListenTracker t;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    spy = _Spy(db);
    playing = true;
    speed = 1.0;
    record = true;
    t = ListenTracker(
      history: spy,
      recordHistory: () => record,
      isPlaying: () => playing,
      speed: () => speed,
      now: () => DateTime(2026),
    );
  });
  tearDown(() => db.close());

  test('context is kept with its uuid and cleared by null', () {
    t.setContext(2, 'Mix', 'u1');
    expect(t.context, (kind: 2, name: 'Mix'));
    expect(t.contextUuid, 'u1');
    t.setContext(null, 'x', 'u2');
    expect(t.context, isNull);
    expect(t.contextUuid, isNull);
  });

  test('tick counts playing time only: no seeks, no pause, divided by speed', () async {
    t.setContext(1, 'A', 'u');
    t.tick(const Duration(seconds: 1));
    playing = false;
    t.tick(const Duration(seconds: 2)); // paused: not counted
    playing = true;
    speed = 2.0;
    t.tick(const Duration(seconds: 3)); // 1 s at 2x = 500 ms
    t.tick(const Duration(seconds: 30)); // a seek: not counted
    t.begin(_Track(0), 5);
    expect(spy.started.single, (id: 5, ms: 500, context: 1, uuid: 'u'));
    speed = 1.0;
    t.tick(const Duration(seconds: 31));
    t.end(); // flushes the second
    await pumpEventQueue();
    expect(spy.finished, [1500]);
  });

  test('begin writes nothing when recording is off or the kind is not music', () {
    record = false;
    t.begin(_Track(0), 1);
    record = true;
    t.begin(_Track(1), 1); // podcast episode
    expect(spy.started, isEmpty);
  });

  test('flushIfDue waits for 30 s of unsaved time', () async {
    t.tick(Duration.zero);
    t.begin(_Track(0), 1);
    for (var s = 1; s <= 29; s++) {
      t.tick(Duration(seconds: s));
      t.flushIfDue();
    }
    await pumpEventQueue();
    expect(spy.finished, isEmpty);
    t.tick(const Duration(seconds: 30));
    t.flushIfDue();
    await pumpEventQueue();
    expect(spy.finished, [30000]);
  });
}
