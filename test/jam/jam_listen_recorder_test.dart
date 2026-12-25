import 'dart:async';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/play_context_kind.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/data/repositories/track_kinds.dart';
import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/jam/jam_listen_recorder.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';
import '../support/wait_until.dart';

const _song = JamItem(id: 1, ownerDeviceId: 'me', title: 'A', ext: 'mp3', durationMs: 200000);
const _short = JamItem(id: 2, ownerDeviceId: 'me', title: 'B', ext: 'mp3', durationMs: 20000);

JamState _state({JamItem item = _song, List<String> outputs = const ['me'], JamRepeat rep = JamRepeat.off, int version = 1, int positionAt = 0, int positionMs = 0}) =>
    JamState(
      version: version,
      items: [item],
      currentIndex: 0,
      playing: true,
      positionMs: positionMs,
      positionAt: positionAt,
      hostDeviceId: 'me',
      outputDeviceId: outputs.first,
      outputDeviceIds: outputs.length > 1 ? outputs : const [],
      rep: rep,
    );

void main() {
  late AppDatabase db;
  late FakeBackend backend;
  late JamListenRecorder recorder;
  late int id;
  final counted = <int>[];
  var loaded = 1;
  var history = true;
  Track? row;
  Future<Track?>? rows;

  Future<List<Play>> plays() => db.select(db.plays).get();

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    id = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/a.mp3', title: 'A', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
        durationMs: const Value(200000)));
    row = await (db.select(db.tracks)..where((t) => t.id.equals(id))).getSingle();
    counted.clear();
    loaded = 1;
    history = true;
    rows = null;
    backend = FakeBackend();
    recorder = JamListenRecorder(
      deviceId: 'me',
      backend: backend,
      loadedItemId: () => loaded,
      row: (_) async => rows == null ? row : await rows,
      history: () => PlayHistoryRepository(db),
      registerPlay: (t) async => counted.add(t),
      recordHistory: () => history,
      now: () => DateTime.utc(2026, 6, 15, 12),
    );
    addTearDown(recorder.dispose);
  });

  Future<void> drain() => pumpEventQueue();

  /// Real playback: a position every second from [from] to [to].
  Future<void> play(int from, int to) async {
    backend.stateC.add(BackendState.playing);
    for (var s = from; s <= to; s++) {
      backend.posC.add(Duration(seconds: s));
    }
    await drain();
  }

  test('30 s of playback count once, with the Jam context', () async {
    recorder.update(_state());
    await play(0, 29);
    expect(counted, isEmpty);
    await play(30, 40);
    recorder.update(_state(version: 2)); // the same state sent again
    await play(41, 90);
    await recorder.dispose();
    expect(counted, [id]);
    await waitUntil(() async => (await plays()).singleOrNull?.msPlayed == 90000, reason: 'the time is written');
    expect((await plays()).single.context, PlayContextKind.jam.index);
  });

  test('half of a short track is enough', () async {
    loaded = 2;
    recorder.update(_state(item: _short));
    await play(0, 10);
    expect(counted, [id]);
  });

  test('a seek forward is not listening', () async {
    recorder.update(_state());
    await play(0, 10);
    await play(150, 160);
    expect(counted, isEmpty);
  });

  test('nothing when this phone is not an output, history is off or there is no row', () async {
    recorder.update(_state(outputs: ['peer']));
    await play(0, 60);
    recorder.update(_state());
    history = false;
    await play(0, 60);
    history = true;
    row = null;
    recorder.update(_state(item: _short));
    loaded = 2;
    await play(0, 15);
    expect(counted, isEmpty);
    expect(await plays(), isEmpty);
  });

  test('a podcast episode stays out', () async {
    row = row!.copyWith(kind: kEpisodeKind);
    recorder.update(_state());
    await play(0, 60);
    expect(counted, isEmpty);
  });

  test('the positions of an item not loaded yet are ignored', () async {
    loaded = 9;
    recorder.update(_state());
    await play(0, 60);
    expect(counted, isEmpty);
  });

  test('repeat one: every round counts, one completion at a time', () async {
    recorder.update(_state(rep: JamRepeat.one));
    await play(0, 40);
    backend.stateC
      ..add(BackendState.completed)
      ..add(BackendState.completed);
    await drain();
    recorder.update(_state(rep: JamRepeat.one, version: 2));
    await play(0, 40);
    expect(counted, [id, id]);
    await waitUntil(() async => (await plays()).length == 2, reason: 'two listens');
  });

  test('repeat one with another output ending first: the jump back to the start is a new round', () async {
    recorder.update(_state(outputs: ['me', 'peer'], rep: JamRepeat.one));
    await play(0, 40);
    await play(198, 199);
    await play(0, 40);
    expect(counted, [id, id]);
  });

  test('a seek back to the start is the same listen', () async {
    recorder.update(_state());
    await play(0, 40);
    await play(0, 40);
    expect(counted, [id]);
  });

  test('leaving the outputs closes the listen; coming back does not count it again', () async {
    recorder.update(_state());
    await play(0, 40);
    recorder.update(_state(outputs: ['peer']));
    await play(41, 80);
    recorder.update(_state());
    await play(81, 130);
    expect(counted, [id]);
    await recorder.dispose();
    await waitUntil(() async => (await plays()).singleOrNull?.msPlayed == 89000, reason: 'what played here, both times');
  });

  test('repeat one: a lap that started while away counts on the way back', () async {
    recorder.update(_state(rep: JamRepeat.one));
    await play(0, 40);
    recorder.update(_state(outputs: ['peer'], rep: JamRepeat.one));
    recorder.update(_state(outputs: ['peer'], rep: JamRepeat.one, positionAt: 5000)); // the next lap
    recorder.update(_state(rep: JamRepeat.one, positionAt: 5000));
    await play(0, 40);
    expect(counted, [id, id]);
  });

  test('the other output ended the queue first: playing it again is a new listen', () async {
    recorder.update(_state(outputs: ['me', 'peer']));
    await play(0, 40);
    await play(198, 199);
    await play(0, 40);
    expect(counted, [id, id]);
  });

  test('a listen carried over from the local player is not counted again, the next round is', () async {
    recorder.heard = id;
    recorder.update(_state(rep: JamRepeat.one));
    await play(60, 120);
    expect(counted, isEmpty);
    expect(await plays(), isEmpty);
    backend.stateC.add(BackendState.completed);
    await drain();
    await play(0, 40);
    expect(counted, [id]);
  });

  test('a lookup that ends after the listen closed records nothing', () async {
    final lookup = Completer<Track?>();
    rows = lookup.future;
    recorder.update(_state());
    await play(0, 40);
    recorder.update(_state(item: _short)); // the track changed meanwhile
    lookup.complete(row);
    await drain();
    expect(counted, isEmpty);
  });

  test('a 5 s track played once counts once', () async {
    loaded = 2;
    recorder.update(_state(item: const JamItem(id: 2, ownerDeviceId: 'me', title: 'B', ext: 'mp3', durationMs: 5000)));
    backend.stateC.add(BackendState.playing);
    for (var ms = 0; ms <= 5000; ms += 200) {
      backend.posC.add(Duration(milliseconds: ms));
    }
    await drain();
    expect(counted, [id]);
  });


  test('away from the outputs, a seek and a return are still the same listen', () async {
    recorder.update(_state());
    await play(0, 40);
    recorder.update(_state(outputs: ['peer']));
    recorder.update(_state(outputs: ['peer'], positionMs: 90000, positionAt: 5000)); // a seek by the others
    recorder.update(_state(positionMs: 90000, positionAt: 5000));
    await play(90, 130);
    expect(counted, [id]);
  });

  test('the same row again as another item is a new listen', () async {
    recorder.update(_state());
    await play(0, 40);
    loaded = 2;
    recorder.update(_state(item: _short));
    await play(0, 15);
    expect(counted, [id, id]);
  });

  test('an item of unknown length needs 30 s', () async {
    recorder.update(_state(item: const JamItem(id: 1, ownerDeviceId: 'me', title: 'A', ext: 'mp3')));
    await play(0, 29);
    expect(counted, isEmpty);
    await play(30, 30);
    expect(counted, [id]);
  });

}
