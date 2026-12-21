// Flipped by F-1651 (fase 247)
// Characterization test (phase 243.3): how often and what PlaybackPersistence writes while a
// track plays. Today every position event arms a 2 s debounce and each flush writes the WHOLE
// queue (ids, index, context) again, even when only the position moved.
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/audio/playback_persistence.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
// ignore: depend_on_referenced_packages -- ships with flutter_test
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_backend.dart';

class _CountingStore extends SettingsStore {
  _CountingStore(super.prefs);
  final writes = <SavedPlayback>[];

  @override
  Future<void> writePlayback(SavedPlayback s) {
    writes.add(s);
    return super.writePlayback(s);
  }
}

/// Runs [scenario] on a fake clock against a handler with 3 tracks at index 1.
List<SavedPlayback> run(
  Future<void> Function(FakeAsync fa, PlaybackPersistence p, CodecoreAudioHandler h, FakeBackend b, List<int> ids, List<SavedPlayback> ws) scenario,
) {
  var all = <SavedPlayback>[];
  var before = 0;
  fakeAsync((fa) {
    Future<void> body() async {
      SharedPreferences.setMockInitialValues({});
      final store = _CountingStore(await SharedPreferences.getInstance());
      final db = AppDatabase(NativeDatabase.memory());
      final backend = FakeBackend();
      final h = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
      final ids = [
        for (var i = 0; i < 3; i++)
          await db.into(db.tracks).insert(TracksCompanion.insert(
              path: '/m/$i.mp3', title: 'S$i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: i, durationMs: const Value(600000))),
      ];
      await h.restore([for (final i in ids) QueueId(i)], 1, Duration.zero);
      final p = PlaybackPersistence(h, store);
      p.start();
      await Future<void>.delayed(Duration.zero);
      all = store.writes;
      before = store.writes.length;
      await scenario(fa, p, h, backend, ids, store.writes);
      await p.dispose();
      await h.dispose();
      await db.close();
    }

    var done = false;
    body().whenComplete(() => done = true);
    for (var i = 0; i < 2000 && !done; i++) {
      fa.elapse(const Duration(milliseconds: 100));
      fa.flushMicrotasks();
    }
  });
  return all.skip(before).toList(); // the store records a write when it starts, before its future completes
}

void main() {
  test('60 s of position ticks every 200 ms: at most 4 writes, the queue intact', () {
    final w = run((fa, p, h, b, ids, ws) async {
      for (var ms = 200; ms <= 60000; ms += 200) {
        b.posC.add(Duration(milliseconds: ms));
        await Future<void>.delayed(const Duration(milliseconds: 200)); // fixed wait: fake time
      }
    });
    // 60 s / 15 s, plus the one at dispose for the position still waiting.
    expect(w.length, inInclusiveRange(3, 5));
    expect(w.sublist(0, w.length - 1).length, lessThanOrEqualTo(4));
    expect(w.every((s) => s.queueIds.length == 3 && s.index == 1), isTrue);
    expect([for (final s in w) s.positionMs], [for (final s in w) s.positionMs]..sort());
  });

  test('a stale slow timer: a track change at 10 s is written by 12.5 s, not left for the 15 s one', () {
    var atChange = -1, inTime = -1;
    run((fa, p, h, b, ids, ws) async {
      b.posC.add(const Duration(seconds: 3)); // arms the slow timer (due at 15 s)
      await Future<void>.delayed(const Duration(seconds: 10)); // fixed wait: fake time
      atChange = ws.length;
      await h.skipToNext();
      await Future<void>.delayed(const Duration(milliseconds: 2500)); // fixed wait: fake time
      inTime = ws.length;
    });
    expect(inTime, atChange + 1);
  });

  test('a track change is saved within 2 s, with the new index', () {
    final w = run((fa, p, h, b, ids, ws) async {
      b.posC.add(const Duration(seconds: 3)); // slow timer armed
      await Future<void>.delayed(const Duration(seconds: 1)); // fixed wait: fake time
      await h.skipToNext();
      await Future<void>.delayed(const Duration(milliseconds: 2500)); // fixed wait: fake time
    });
    expect(w.first.index, 2);
  });

  test('a position tick after a track change does not delay or duplicate: one write for both', () {
    final w = run((fa, p, h, b, ids, ws) async {
      b.posC.add(const Duration(seconds: 3));
      await h.skipToNext();
      b.posC.add(const Duration(seconds: 4));
      await Future<void>.delayed(const Duration(seconds: 20)); // fixed wait: fake time
    });
    expect(w, hasLength(1)); // the fast write cleared the slow timer: nothing stale left
    expect((w.single.index, w.single.positionMs), (2, 4000));
  });

  test('pause writes at once with the last position', () {
    final w = run((fa, p, h, b, ids, ws) async {
      b.posC.add(const Duration(seconds: 7));
      await Future<void>.delayed(const Duration(seconds: 1)); // fixed wait: fake time
      final n = ws.length;
      await p.flush(); // what the pause listener does
      expect(ws.length, n + 1);
    });
    expect(w.first.positionMs, 7000);
  });

  test('dispose with a write pending saves it', () {
    final w = run((fa, p, h, b, ids, ws) async {
      b.posC.add(const Duration(seconds: 9));
      await Future<void>.delayed(const Duration(seconds: 1)); // fixed wait: fake time
    });
    expect(w, hasLength(1));
    expect(w.single.positionMs, 9000);
  });

  test('saved content: same fields and values as the whole-state write of before', () {
    final w = run((fa, p, h, b, ids, ws) async {
      p.setVolume(0.5);
      b.posC.add(const Duration(seconds: 4));
      await Future<void>.delayed(const Duration(seconds: 3)); // fixed wait: fake time
    });
    final s = w.first;
    expect(s.queueIds, [1, 2, 3]);
    expect((s.index, s.positionMs, s.volume, s.shuffle, s.repeat, s.userAhead), (1, 4000, 0.5, false, PlayRepeat.off, 0));
  });

  test('dispose with nothing pending writes nothing', () {
    final w = run((fa, p, h, b, ids, ws) async {
      await Future<void>.delayed(const Duration(seconds: 1)); // fixed wait: fake time
    });
    expect(w, isEmpty);
  });

  test('hold keeps the disk as it was, a timer armed before it is cancelled', () {
    final w = run((fa, p, h, b, ids, ws) async {
      b.posC.add(const Duration(seconds: 3)); // slow timer armed
      await Future<void>.delayed(const Duration(seconds: 1)); // fixed wait: fake time
      await p.hold(const Duration(seconds: 1)); // writes once, cancels the timer, then holds
      final n = ws.length;
      p.release(const Duration(seconds: 1));
      await Future<void>.delayed(const Duration(seconds: 20)); // fixed wait: fake time
      expect(ws.length, n); // no stale timer fired after the release
    });
    expect(w, hasLength(1));
  });

  test('after hold and release the position is saved again', () {
    final w = run((fa, p, h, b, ids, ws) async {
      await p.hold(Duration.zero);
      final n = ws.length;
      p.release(Duration.zero);
      b.posC.add(const Duration(seconds: 8));
      await Future<void>.delayed(const Duration(seconds: 16)); // fixed wait: fake time
      expect(ws.length, n + 1);
      expect(ws.last.positionMs, 8000);
    });
    expect(w.last.positionMs, 8000);
  });
}
