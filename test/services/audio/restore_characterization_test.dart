import 'package:codecore/core/audio/queue_id.dart';
// Characterization of the resume path (PlaybackPersistence.flush + restore +
// CodecoreAudioHandler.restore) as of today, defects included:
//  - F-1300 (fixed in 191.5): the position of an ONLINE current entry is no longer saved against the library track that follows it.
//  - F-1301 (fixed in 191.4): a queue of only online entries no longer replaces the last real one.
// Radio entries (online ids with no entry) are dropped like online ones.
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/audio/playback_persistence.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_backend.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

void main() {
  late AppDatabase db;
  late FakeBackend backend;
  late OnlineEntries online;
  late SettingsStore store;
  late CodecoreAudioHandler handler;
  late PlaybackPersistence persistence;
  late List<int> ids;
  late int vid, radio;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = SettingsStore(await SharedPreferences.getInstance());
    db = AppDatabase(NativeDatabase.memory());
    backend = FakeBackend();
    online = OnlineEntries();
    for (final n in ['a', 'b', 'c']) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/$n.mp3', title: n, albumKey: 'k', format: 'mp3',
          sizeBytes: 1, mtimeMs: 1, addedAt: 1, durationMs: const Value(200000)));
    }
    ids = (await db.select(db.tracks).get()).map((t) => t.id).toList();
    vid = online.register(YtResult(
        id: 'v1', title: 'Song', channel: 'C', artists: const ['A'], album: 'B',
        duration: const Duration(minutes: 3))).value;
    radio = online.registerRadio(
        const RadioStation(id: 'r', name: 'Radio r', streamUrl: 'http://radio.test/r')).value;
    handler = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
        onError: (_) {}, online: online);
    persistence = PlaybackPersistence(handler, store);
  });
  tearDown(() async {
    await persistence.dispose();
    await handler.dispose();
    await db.close();
  });

  test('a mixed queue is saved without its online and radio entries', () async {
    await handler.restore([QueueId(ids[0]), QueueId(vid), QueueId(ids[1]), QueueId(radio), QueueId(ids[2])], 2, Duration.zero);
    await persistence.flush();
    final s = store.readPlayback();
    expect(s.queueIds, ids);
    expect(s.index, 1); // still pointing at b
  });

  test('restore loads the saved library queue paused at the saved position', () async {
    await store.writePlayback(SavedPlayback(
        queueIds: ids, index: 1, positionMs: 42000));
    await persistence.restore();
    expect(handler.queueIds, ids);
    expect(handler.currentIndex, 1);
    expect(backend.loaded.last, '/m/b.mp3');
    expect(backend.seeks.last, const Duration(seconds: 42));
    expect(backend.playing, isFalse);
  });

  test('F-1300: the position of an online current is not saved against the next library track', () async {
    await handler.restore([QueueId(ids[0]), QueueId(vid), QueueId(ids[1])], 1, Duration.zero);
    persistence.start();
    backend.posC.add(const Duration(seconds: 130)); // 2:10 into the online song
    await pumpEventQueue();
    await persistence.flush();
    final s = store.readPlayback();
    expect(s.queueIds, [ids[0], ids[1]]);
    expect(s.index, 1); // the library track that followed the online one
    expect(s.positionMs, 0); // ... from its start, not at the online song's 2:10
    // A new process restores b, paused at its start.
    final h2 = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
    addTearDown(h2.dispose);
    await PlaybackPersistence(h2, store).restore();
    expect(h2.currentTrack?.title, 'b');
    expect(backend.seeks, isNot(contains(const Duration(seconds: 130))));
  });

  test('F-1301: a queue of only online entries does not replace the last library queue', () async {
    await handler.restore([for (final i in ids) QueueId(i)], 0, Duration.zero);
    await persistence.flush();
    expect(store.readPlayback().queueIds, ids);
    await handler.restore([QueueId(vid), QueueId(radio)], 0, Duration.zero);
    await persistence.flush();
    expect(store.readPlayback().queueIds, ids); // the library queue survives
    final h2 = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
    addTearDown(h2.dispose);
    await PlaybackPersistence(h2, store).restore();
    expect(h2.queueIds, ids);
  });

  test('F-1303: a pause saves the position at once, without waiting for the debounce', () async {
    await handler.restore([for (final i in ids) QueueId(i)], 0, Duration.zero);
    persistence.start();
    await handler.play();
    backend.posC.add(const Duration(seconds: 77));
    await pumpEventQueue();
    await handler.pause();
    await pumpEventQueue();
    expect(store.readPlayback().positionMs, 77000);
  });
}
