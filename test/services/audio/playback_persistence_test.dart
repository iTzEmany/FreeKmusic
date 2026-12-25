import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/player_streams.dart' show playContextOf;
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/audio/playback_persistence.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:io';
import '../../support/temp_dir.dart';

import '../../support/fake_backend.dart';
import '../../support/fake_stream_preparer.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

void main() {
  test('library-only queues are saved as they are', () {
    final q = savedQueue([5, 6, 7], 1);
    expect(q.ids, [5, 6, 7]);
    expect(q.index, 1);
  });

  test('an online entry in the middle is dropped and the index follows', () {
    final q = savedQueue([5, -1, 6, 7], 2);
    expect(q.ids, [5, 6, 7]);
    expect(q.index, 1); // still pointing to 6
  });

  test('current online entry: the index points to the library track after it', () {
    final q = savedQueue([5, -1, 6, 7], 1);
    expect(q.ids, [5, 6, 7]);
    expect(q.index, 1);
  });

  test('an online entry at the end: index clamps to the last kept track', () {
    final q = savedQueue([5, 6, -1], 2);
    expect(q.ids, [5, 6]);
    expect(q.index, 1);
  });

  test('only online entries save an empty queue', () {
    final q = savedQueue([-1, -2], 0);
    expect(q.ids, isEmpty);
    expect(q.index, 0);
  });

  test('a play waiting for the restore is forgotten when nothing was saved', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final backend = FakeBackend();
    final h = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
    addTearDown(h.dispose);
    final id = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/0.mp3', title: 'S0', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 0));
    await h.play(); // the media key came before the (empty) restore
    await PlaybackPersistence(h, store).restore();
    await h.restore([QueueId(id)], 0, Duration.zero); // e.g. the end of a Jam
    expect(backend.playing, isFalse);
  });

  test('the context is saved with the queue and a new handler resumes it with its name', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    CodecoreAudioHandler open() =>
        CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
    final ids = [
      for (var i = 0; i < 2; i++)
        await db.into(db.tracks).insert(TracksCompanion.insert(
            path: '/m/$i.mp3', title: 'S$i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: i)),
    ];
    final first = open();
    addTearDown(first.dispose);
    first.setPlayContext(PlayContextKind.playlist.index, 'Mix');
    await first.restore([for (final i in ids) QueueId(i)], 0, Duration.zero);
    await PlaybackPersistence(first, store).flush();

    final second = open(); // the restart
    addTearDown(second.dispose);
    await PlaybackPersistence(second, store).restore();
    await PlayerController(second, null).resumeLastQueue();
    expect(playContextOf(second)?.kind, PlayContextKind.playlist);
    expect(playContextOf(second)?.name, 'Mix');

    // What an older version saved has no context.
    SharedPreferences.setMockInitialValues({'lastQueueIds': ['${ids[0]}']});
    final old = SettingsStore(await SharedPreferences.getInstance()).readPlayback();
    expect(old.contextKind, isNull);
    final third = open();
    addTearDown(third.dispose);
    await PlaybackPersistence(third, SettingsStore(await SharedPreferences.getInstance())).restore();
    expect(third.queueIds, [ids[0]]);
    expect(playContextOf(third), isNull);

    // A kind this version does not know reads as library, the queue is restored all the same.
    for (final kind in [-1, PlayContextKind.values.length, 9999]) {
      SharedPreferences.setMockInitialValues({
        'lastQueueIds': ['${ids[0]}'],
        'lastContextKind': kind,
        'lastContextName': 'x',
      });
      final h = open();
      addTearDown(h.dispose);
      await PlaybackPersistence(h, SettingsStore(await SharedPreferences.getInstance())).restore();
      expect(h.queueIds, [ids[0]]);
      expect(playContextOf(h)?.kind, PlayContextKind.library);
    }

    // Kind 0 (album) is a real kind, not the «unknown» fallback.
    SharedPreferences.setMockInitialValues({
      'lastQueueIds': ['${ids[0]}'],
      'lastContextKind': 0,
      'lastContextName': 'Disco',
    });
    final album = open();
    addTearDown(album.dispose);
    await PlaybackPersistence(album, SettingsStore(await SharedPreferences.getInstance())).restore();
    expect(playContextOf(album)?.kind, PlayContextKind.album);
    expect(playContextOf(album)?.name, 'Disco');

    // Stored indexes never move: new kinds only go last.
    expect(PlayContextKind.values.take(8), [
      PlayContextKind.album, PlayContextKind.artist, PlayContextKind.playlist, PlayContextKind.favorites,
      PlayContextKind.library, PlayContextKind.search, PlayContextKind.podcast, PlayContextKind.radio,
    ]);
    expect(PlayContextKind.daylist.index, 8);
    expect(PlayContextKind.jam.index, 9);
  });

  // Meant to stay green after 108.3: a missing `lastQueueUser` key means 0
  // tracks in the user block, so today's saves keep restoring as they are.
  test('a save without lastQueueUser restores the same queue and current track', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final ids = [
      for (var i = 0; i < 3; i++)
        await db.into(db.tracks).insert(TracksCompanion.insert(
            path: '/m/$i.mp3', title: 'S$i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: i)),
    ];
    SharedPreferences.setMockInitialValues({
      'lastQueueIds': [for (final id in [ids[2], ids[0], ids[1]]) '$id'],
      'lastIndex': 1,
      'lastPositionMs': 0,
    });
    final h = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
    addTearDown(h.dispose);
    await PlaybackPersistence(h, SettingsStore(await SharedPreferences.getInstance())).restore();
    expect(h.queueIds, [ids[2], ids[0], ids[1]]);
    expect(h.currentTrack?.id, ids[0]);
  });

  test('lastQueueUser is saved and restored: the entries after the current are the block', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final ids = [
      for (var i = 0; i < 4; i++)
        await db.into(db.tracks).insert(TracksCompanion.insert(
            path: '/m/$i.mp3', title: 'S$i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: i)),
    ];
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());
    CodecoreAudioHandler open() {
      final h = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
      addTearDown(h.dispose);
      return h;
    }

    final a = open();
    await a.playQueue([for (final i in ids) QueueId(i)], 0);
    a.addToQueue(QueueId(ids[3]));
    a.addToQueue(QueueId(ids[2]));
    await PlaybackPersistence(a, store).flush();
    expect(store.readPlayback().userAhead, 2);

    final b = open();
    await PlaybackPersistence(b, store).restore();
    expect(b.queueIds, a.queueIds);
    expect(b.userAhead, 2);
  });

  test('an online current takes itself out of the saved block count', () {
    // [A, O (online, current), U (block), B, C]: the block is only U.
    expect(savedQueue([5, -1, 6, 7, 8], 1, userAhead: 1).userAhead, 0);
  });

  test('an online entry inside the block is dropped from the saved block count', () {
    expect(savedQueue([5, 6, -1, 7, 8], 0, userAhead: 3).userAhead, 2);
  });

  test('current online with an empty block saves 0', () {
    expect(savedQueue([5, -1, 6], 1).userAhead, 0);
  });

  test(
    'restore puts back queue, index and position without starting playback',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final ids = [
        for (var i = 0; i < 3; i++)
          await db
              .into(db.tracks)
              .insert(
                TracksCompanion.insert(
                  path: '/m/$i.mp3',
                  title: 'S$i',
                  albumKey: 'k',
                  format: 'mp3',
                  sizeBytes: 1,
                  mtimeMs: 1,
                  addedAt: i,
                ),
              ),
      ];
      SharedPreferences.setMockInitialValues({
        'lastQueueIds': [for (final id in ids) '$id'],
        'lastIndex': 1,
        'lastPositionMs': 42000,
      });
      final backend = FakeBackend();
      final h = CodecoreAudioHandler(
        backend,
        PlayQueue(),
        TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
        onError: (_) {},
      );
      addTearDown(h.dispose);
      await PlaybackPersistence(
        h,
        SettingsStore(await SharedPreferences.getInstance()),
      ).restore();
      await pumpEventQueue();
      expect(h.queueIds, ids);
      expect(h.currentIndex, 1);
      expect(backend.loaded.last, '/m/1.mp3');
      expect(backend.seeks.last, const Duration(milliseconds: 42000));
      expect(backend.playing, isFalse);
      expect(h.isPlaying, isFalse);
    },
  );

  test(
    'a restored track that fails stays put: logged, no error event, no skip (D-679)',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final ids = [
        for (var i = 0; i < 3; i++)
          await db
              .into(db.tracks)
              .insert(
                TracksCompanion.insert(
                  path: '/m/$i.mp3',
                  title: 'S$i',
                  albumKey: 'k',
                  format: 'mp3',
                  sizeBytes: 1,
                  mtimeMs: 1,
                  addedAt: i,
                ),
              ),
      ];
      SharedPreferences.setMockInitialValues({
        'lastQueueIds': [for (final id in ids) '$id'],
        'lastIndex': 1,
        'lastPositionMs': 42000,
      });
      final backend = FakeBackend()..failing.add('/m/1.mp3');
      final errors = <PlaybackFailure>[];
      final h = CodecoreAudioHandler(
        backend,
        PlayQueue(),
        TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
        onError: errors.add,
      );
      addTearDown(h.dispose);
      await PlaybackPersistence(
        h,
        SettingsStore(await SharedPreferences.getInstance()),
      ).restore();
      await pumpEventQueue();
      expect(errors, isEmpty);
      expect(h.currentIndex, 1);
      expect(backend.loaded, isEmpty);
      expect(backend.playing, isFalse);
    },
  );

  test('the queue, shuffle, context kind and name go to the preferences and come back (any context)', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final ids = [
      for (var i = 0; i < 3; i++)
        await db.into(db.tracks).insert(TracksCompanion.insert(
            path: '/m/$i.mp3', title: 'S$i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: i)),
    ];
    for (final (kind, name) in [
      (PlayContextKind.playlist, 'Mix'),
      (PlayContextKind.search, null),
      (PlayContextKind.radio, 'Rock'),
    ]) {
      for (final shuffle in [true, false]) {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final store = SettingsStore(prefs);
        CodecoreAudioHandler open() =>
            CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
        final first = open();
        addTearDown(first.dispose);
        first.setPlayContext(kind.index, name);
        await first.restore([for (final i in ids) QueueId(i)], 1, Duration.zero);
        first.setShuffleAndRepeat(shuffle: shuffle, repeat: PlayRepeat.all);
        await PlaybackPersistence(first, store).flush();
        final saved = store.readPlayback(); // the session key, written in one set
        expect(saved.queueIds, first.queueIds); // the shuffled order is saved
        expect(saved.shuffle, shuffle);
        expect(saved.contextKind, kind.index);
        expect(saved.contextName, name);

        final second = open();
        addTearDown(second.dispose);
        await PlaybackPersistence(second, store).restore();
        expect(second.queueIds, first.queueIds, reason: '$kind $shuffle');
        expect(second.shuffleEnabled, shuffle, reason: '$kind $shuffle');
        expect(second.repeatMode, PlayRepeat.all);
        expect(playContextOf(second)?.kind, kind);
        expect(playContextOf(second)?.name, name);
      }
    }
  });

  test('a lastListKey that is not a string is ignored and the queue still comes back', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final id = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/0.mp3', title: 'S0', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 0));
    SharedPreferences.setMockInitialValues({'lastQueueIds': ['$id'], 'lastListKey': 5});
    final store = SettingsStore(await SharedPreferences.getInstance());
    expect(store.readPlayback().listKey, isNull);
    final h = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
    addTearDown(h.dispose);
    String? back;
    await PlaybackPersistence(h, store).restore(applyListKey: (k, ids) => back = k);
    expect(h.queueIds, [id]);
    expect(back, isNull);
  });

  test('the store round trip of lastListKey, with and without a key', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = SettingsStore(prefs);
    await store.writePlayback(const SavedPlayback(listKey: 'library'));
    expect(store.readPlayback().listKey, 'library');
    await store.writePlayback(const SavedPlayback());
    expect(store.readPlayback().listKey, isNull);
    expect(prefs.containsKey('lastListKey'), isFalse);
  });

  group('flush with no library entries (F-1301)', () {
    late AppDatabase db;
    late Directory dir;
    late SettingsStore store;
    late List<int> ids;
    CodecoreAudioHandler? h;
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      dir = tempDir();
      ids = [
        for (var i = 0; i < 3; i++)
          await db.into(db.tracks).insert(TracksCompanion.insert(
              path: '/m/$i.mp3', title: 'S$i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: i)),
      ];
      SharedPreferences.setMockInitialValues({});
      store = SettingsStore(await SharedPreferences.getInstance());
    });
    tearDown(() async {
      await h?.dispose();
      await db.close();
    });

    test('an online-only queue keeps the stored queue but saves volume, shuffle and repeat', () async {
      await store.writePlayback(SavedPlayback(queueIds: ids, index: 2, positionMs: 777, contextName: 'Mix'));
      final online = OnlineEntries();
      h = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
          onError: (_) {}, online: online, preparer: FakeStreamPreparer(StreamRowRepository(db), dir));
      final oid = online.register(const YtResult(id: 'v1', title: 'T', channel: 'C', duration: Duration(minutes: 3)));
      await h!.playQueue([oid], 0);
      h!.setShuffleAndRepeat(shuffle: true, repeat: PlayRepeat.one);
      final p = PlaybackPersistence(h!, store)..setVolume(0.3);
      await p.flush();
      final s = store.readPlayback();
      expect(s.queueIds, ids);
      expect((s.index, s.positionMs, s.contextName), (2, 777, 'Mix'));
      expect((s.volume, s.shuffle, s.repeat), (0.3, true, PlayRepeat.one));
    });

    test('an online-only queue keeps userAhead and listKey of the old session too', () async {
      await store.writePlayback(SavedPlayback(queueIds: ids, index: 0, userAhead: 2, listKey: 'old-key'));
      final online = OnlineEntries();
      h = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
          onError: (_) {}, online: online, preparer: FakeStreamPreparer(StreamRowRepository(db), dir));
      final oid = online.register(const YtResult(id: 'v1', title: 'T', channel: 'C', duration: Duration(minutes: 3)));
      await h!.playQueue([oid], 0);
      final p = PlaybackPersistence(h!, store)..listKey = (() => 'new-key');
      await p.flush();
      final s = store.readPlayback();
      expect((s.userAhead, s.listKey), (2, 'old-key'));
    });

    test('a flush during restore keeps the restored position', () async {
      await store.writePlayback(SavedPlayback(queueIds: ids, index: 1, positionMs: 42000));
      h = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
      final p = PlaybackPersistence(h!, store);
      final r = p.restore();
      while (h!.queueIds.isEmpty) {
        await Future<void>.delayed(Duration.zero); // restore is in flight: the queue is set, the load is not done
      }
      await p.flush();
      expect(store.readPlayback().positionMs, 42000);
      await r;
    });

    test('an empty queue is saved: a restart does not bring the old queue back', () async {
      await store.writePlayback(SavedPlayback(queueIds: ids, index: 1));
      h = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
      expect(h!.queueIds, isEmpty);
      await PlaybackPersistence(h!, store).flush();
      expect(store.readPlayback().queueIds, isEmpty);
    });
  });
}
