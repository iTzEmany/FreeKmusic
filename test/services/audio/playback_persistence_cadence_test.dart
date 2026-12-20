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

void main() {
  test('60 s of simulated playback: one write every 2 s, each with the whole queue', () {
    final w = <SavedPlayback>[];
    // Everything runs on the fake clock: the handler listens to the backend inside the zone, so the
    // debounce timer of PlaybackPersistence is a fake one too.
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
        final before = store.writes.length;
        for (var s = 1; s <= 60; s++) {
          backend.posC.add(Duration(seconds: s));
          await Future<void>.delayed(const Duration(seconds: 1)); // fixed wait: fake time
        }
        await Future<void>.delayed(const Duration(seconds: 2)); // fixed wait: fake time, the last debounce
        w.addAll(store.writes.skip(before));
        await p.dispose();
        await h.dispose();
        await db.close();
      }

      body();
      for (var i = 0; i < 400; i++) {
        fa.elapse(const Duration(milliseconds: 250));
        fa.flushMicrotasks();
      }
    });
    // The position moves every second, the debounce turns that into one write every 2 s (F-1651).
    expect(w, hasLength(30));
    expect([for (final s in w) s.positionMs], [for (var s = 2; s <= 60; s += 2) s * 1000]);
    // Each write carries the whole queue, index and context again, though only the position changed.
    expect(w.every((s) => s.queueIds.length == 3 && s.index == 1), isTrue);
    expect(w.map((s) => s.queueIds.join(',')).toSet(), {'1,2,3'});
  });
}
