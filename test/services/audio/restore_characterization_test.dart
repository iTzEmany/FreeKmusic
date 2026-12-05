// Characterization of the resume path (PlaybackPersistence.flush + restore +
// CodecoreAudioHandler.restore) as of today, defects included:
//  - F-1300: the position of an ONLINE current entry is saved against the
//    library track that follows it, and comes back on that track.
//  - F-1301: a queue of only online entries saves an EMPTY queue over the last
//    real one, so the next start restores nothing.
// Radio entries (online ids with no entry) are dropped like online ones.
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/audio/playback_persistence.dart';
import 'package:codecore/services/online/youtube_service.dart';
import 'package:codecore/services/radio/radio_station.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_backend.dart';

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
        duration: const Duration(minutes: 3)));
    radio = online.registerRadio(
        const RadioStation(id: 'r', name: 'Radio r', streamUrl: 'http://radio.test/r'));
    handler = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db),
        onError: (_) {}, online: online);
    persistence = PlaybackPersistence(handler, store);
  });
  tearDown(() async {
    await persistence.dispose();
    await handler.dispose();
    await db.close();
  });

  test('a mixed queue is saved without its online and radio entries', () async {
    await handler.restore([ids[0], vid, ids[1], radio, ids[2]], 2, Duration.zero);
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

  test('CHAR-DEFECT F-1300: the position of an online current lands on the next library track', () async {
    // CHAR-DEFECT F-1300: flips on purpose in phase 191 (task 191.5)
    await handler.restore([ids[0], vid, ids[1]], 1, Duration.zero);
    persistence.start();
    backend.posC.add(const Duration(seconds: 130)); // 2:10 into the online song
    await pumpEventQueue();
    await persistence.flush();
    final s = store.readPlayback();
    expect(s.queueIds, [ids[0], ids[1]]);
    expect(s.index, 1); // the library track that followed the online one
    expect(s.positionMs, 130000); // ... with the online song's position
    // A new process restores b, paused at 2:10.
    final h2 = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db), onError: (_) {});
    addTearDown(h2.dispose);
    await PlaybackPersistence(h2, store).restore();
    expect(h2.currentTrack?.title, 'b');
    expect(backend.seeks.last, const Duration(seconds: 130));
  });

  test('CHAR-DEFECT F-1301: a queue of only online entries saves an empty queue over the last one', () async {
    // CHAR-DEFECT F-1301: flips on purpose in phase 191 (task 191.4)
    await handler.restore(ids, 0, Duration.zero);
    await persistence.flush();
    expect(store.readPlayback().queueIds, ids);
    await handler.restore([vid, radio], 0, Duration.zero);
    await persistence.flush();
    expect(store.readPlayback().queueIds, isEmpty); // the library queue is gone
    final h2 = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db), onError: (_) {});
    addTearDown(h2.dispose);
    backend.loaded.clear();
    await PlaybackPersistence(h2, store).restore();
    expect(h2.queueIds, isEmpty);
    expect(backend.loaded, isEmpty); // nothing restored at the next start
  });
}
