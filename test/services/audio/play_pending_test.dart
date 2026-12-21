// 247.10 playPending: it lasts only while a play is really awaited, never past a backend pause.
import 'dart:async';

import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/load_state.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';

/// Like just_audio: a state is emitted only when it changes, and `play()` says `ready`, not `playing`, with [silentPlay].
class DistinctBackend extends FakeBackend {
  BackendState? last;
  bool silentPlay = false, silentPause = false;
  void emit(BackendState s) {
    if (s == last) return;
    last = s;
    stateC.add(s);
  }

  @override
  Future<void> load(String filePath, {Clip? clip}) async {
    loaded.add(filePath);
    emit(playing ? BackendState.loading : BackendState.paused);
    emit(playing ? BackendState.playing : BackendState.paused);
  }

  @override
  Future<void> play() async {
    playing = true;
    emit(silentPlay ? BackendState.ready : BackendState.playing); // ready: buffered, not yet playing
  }

  @override
  Future<void> pause() async {
    playing = false;
    if (!silentPause) emit(BackendState.paused);
  }
}

class _Timers {
  final due = <void Function()>[];
  Timer make(Duration d, void Function() f) {
    due.add(f);
    return _T(() => due.remove(f));
  }
}

class _T implements Timer {
  _T(this.onCancel);
  final void Function() onCancel;
  @override
  void cancel() => onCancel();
  @override
  bool get isActive => true;
  @override
  int get tick => 0;
}

Future<(AppDatabase, List<int>)> _db() async {
  final db = AppDatabase(NativeDatabase.memory());
  final ids = <int>[];
  for (final n in ['a', 'b']) {
    ids.add(await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/$n.mp3', title: n, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, durationMs: const Value(100000))));
  }
  return (db, ids);
}

CodecoreAudioHandler _h(AppDatabase db, FakeBackend b, _Timers t) => CodecoreAudioHandler(
    b, PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {}, pendingTimer: t.make);

void main() {
  test('external pause after an auto-advance publishes playing:false', () async {
    final (db, ids) = await _db();
    final b = DistinctBackend()..playingSurvivesLoad = true;
    final h = _h(db, b, _Timers());
    await h.playQueue([for (final i in ids) QueueId(i)], 0);
    await pumpEventQueue();
    await h.skipToNext();
    await pumpEventQueue();
    expect(h.playbackState.value.playing, isTrue);
    b.playing = false;
    b.stateC.add(BackendState.paused);
    await pumpEventQueue();
    expect(h.playbackState.value.playing, isFalse);
    await h.dispose();
    await db.close();
  });

  test('a backend that pauses before its first playing: the session stops saying playing', () async {
    final (db, ids) = await _db();
    final b = DistinctBackend()..silentPlay = true;
    final h = _h(db, b, _Timers());
    await h.playQueue([for (final i in ids) QueueId(i)], 0);
    await pumpEventQueue();
    b.playing = false;
    b.stateC.add(BackendState.paused);
    await pumpEventQueue();
    expect(h.playbackState.value.playing, isFalse);
    await h.dispose();
    await db.close();
  });

  test('a backend that never says anything: the bound clears playing and republishes', () async {
    final (db, ids) = await _db();
    final b = DistinctBackend()..silentPlay = true;
    final t = _Timers();
    final h = _h(db, b, t);
    await h.playQueue([for (final i in ids) QueueId(i)], 0);
    await pumpEventQueue();
    expect(h.playbackState.value.playing, isTrue);
    expect(t.due, hasLength(1));
    t.due.single();
    await pumpEventQueue();
    expect(h.playbackState.value.playing, isFalse);
    await h.dispose();
    await db.close();
  });

  test('pause while pending republishes at once, without a backend event', () async {
    final (db, ids) = await _db();
    final b = DistinctBackend()..silentPlay = true;
    final h = _h(db, b, _Timers());
    await h.playQueue([for (final i in ids) QueueId(i)], 0);
    await pumpEventQueue();
    expect(h.playbackState.value.playing, isTrue);
    b.silentPause = true;
    await h.pause();
    expect(h.playbackState.value.playing, isFalse);
    await h.dispose();
    await db.close();
  });

  group('LoadState.playPending', () {
    test('set arms one timer, clear cancels it, expiry clears and tells', () {
      final t = _Timers();
      var told = 0;
      final ls = LoadState(timer: t.make)..onPendingExpired = () => told++;
      ls.playPending = true;
      final first = t.due.single;
      ls.playPending = true;
      expect(t.due, hasLength(1));
      expect(t.due.single, isNot(first), reason: 'setting it again restarts the bound');
      ls.playPending = false;
      expect(t.due, isEmpty);
      ls.playPending = true;
      t.due.single();
      expect((ls.playPending, told), (false, 1));
    });
  });
}
