import 'package:codecore/core/audio/queue_id.dart';
import '../support/temp_dir.dart';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart' show trackRepositoryProvider;
import 'package:codecore/providers/jam_local_queue.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/library_providers.dart' show libraryQueriesProvider;
import 'package:codecore/providers/player_streams.dart' show audioHandlerProvider, playbackPersistenceProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart';
import 'package:codecore/services/audio/audio_backend.dart' show BackendState;
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/audio/playback_persistence.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/services/jam/jam_part_feeder.dart' show jamPartKeys;
import 'package:codecore/services/jam/jam_state.dart' show applyCommand;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_backend.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

class _Jam extends JamController {
  @override
  JamUiState build() {
    super.build();
    return const JamUiState();
  }
}

/// Counts the writes of the copy kept aside (D-341).
class _CountingPersistence extends PlaybackPersistence {
  _CountingPersistence(super.handler, super.store);
  int keeps = 0;

  @override
  Future<void> keepAside(SavedPlayback q, {required bool plus}) {
    keeps++;
    return super.keepAside(q, plus: plus);
  }
}

final _refProvider = Provider<Ref>((ref) => ref);

class _Hub extends ShareHubNotifier {
  @override
  ShareHubState build() => const ShareHubState();
}

/// What the user finds after the Jam (D-341, D-342): the queue, the shuffle mode, the disk.
void main() {
  late FakeBackend backend;
  late CodecoreAudioHandler handler;
  late AppDatabase db;
  late SettingsStore store;
  late ProviderContainer c;
  late List<int> ids;
  late List<int> before;
  late _CountingPersistence persistence;

  CodecoreAudioHandler newHandler() => CodecoreAudioHandler(
      backend, PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});

  ShuffleMode mode() => c.read(shuffleModeProvider);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = SettingsStore(await SharedPreferences.getInstance());
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    backend = FakeBackend();
    handler = newHandler();
    addTearDown(handler.dispose);
    ids = [
      for (var i = 0; i < 4; i++)
        await db.into(db.tracks).insert(TracksCompanion.insert(
              path: '/m/t$i.mp3',
              title: 'Song $i',
              albumKey: 'k',
              format: 'mp3',
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: i,
              durationMs: const Value(190000),
            )),
    ];
    persistence = _CountingPersistence(handler, store);
    c = ProviderContainer(overrides: [
      settingsStoreProvider.overrideWithValue(store),
      shareHubProvider.overrideWith(_Hub.new),
      jamProvider.overrideWith(_Jam.new),
      libraryQueriesProvider.overrideWithValue(LibraryQueries(db)),
      trackRepositoryProvider.overrideWithValue(TrackRepository(db)),
      audioHandlerProvider.overrideWithValue(handler),
      playbackPersistenceProvider.overrideWithValue(persistence),
      jamCacheDirProvider.overrideWith((ref) => tempDir()),
      jamBackendFactoryProvider.overrideWithValue(FakeBackend.new),
    ]);
    addTearDown(c.dispose);
    c.read(jamProvider);
    c.read(shufflePlusConfigProvider); // the listener that drops «+» when shuffle goes off
    c.listen(shuffleModeProvider, (_, _) {}); // as the shell does
  });

  /// The player in [m], paused on track 1 of 3 at 1:00, as the app leaves it.
  Future<void> startIn(ShuffleMode m) async {
    handler.setShuffleAndRepeat(shuffle: m != ShuffleMode.off, repeat: PlayRepeat.off);
    c.read(settingsProvider.notifier).update((s) => s.copyWith(shufflePlus: m == ShuffleMode.plus));
    await handler.restore([for (final i in ids.take(3).toList()) QueueId(i)], 1, const Duration(minutes: 1));
    await c.read(playbackPersistenceProvider)!.flush();
    await pumpEventQueue();
    before = List.of([for (final q in handler.queueIds) q.value]);
    expect(mode(), m);
  }

  const jamState = JamState(version: 1, hostDeviceId: 'h', outputDeviceId: 'h');

  JamState together(List<JamItem> items, int cur) => JamState(
      version: 2,
      hostDeviceId: 'h',
      outputDeviceId: 'h',
      mode: JamMode.together,
      items: items,
      currentIndex: cur);

  JamItem mine(int id) => JamItem(
      id: id, ownerDeviceId: '', title: 't$id', ext: 'mp3', ref: '${ids[id]}', partKey: '${ids[id]}');

  const other = JamItem(id: 9, ownerDeviceId: 'h', title: 'cur', ext: 'mp3');

  for (final m in ShuffleMode.values) {
    test('${m.name} before the Jam is ${m.name} after «Esci»', () async {
      await startIn(m);
      final jam = c.read(jamProvider.notifier);
      await jam.debugBegin(JamRole.guest, jamState);
      await handler.playQueue([QueueId(ids[3])], 0);
      await pumpEventQueue();
      await jam.end();
      await pumpEventQueue();
      expect(mode(), m);
      expect(handler.queueIds, before);
      expect(handler.currentIndex, 1);
    });

    test('${m.name} before the Jam is ${m.name} after «Termina»', () async {
      await startIn(m);
      final jam = c.read(jamProvider.notifier);
      await jam.debugBegin(JamRole.host, jamState);
      await pumpEventQueue();
      await jam.debugFinish();
      await pumpEventQueue();
      expect(mode(), m);
    });
  }

  test('a guest who leaves finds the block\'s tracks in the same order, as normal entries', () async {
    await startIn(ShuffleMode.off);
    handler.addToQueue(QueueId(ids[3]));
    handler.addToQueue(QueueId(ids[0]));
    await c.read(playbackPersistenceProvider)!.flush();
    before = List.of([for (final q in handler.queueIds) q.value]);
    final jam = c.read(jamProvider.notifier);
    await jam.debugBegin(JamRole.guest, jamState);
    await handler.playQueue([QueueId(ids[2])], 0);
    await pumpEventQueue();
    await jam.end();
    await pumpEventQueue();
    expect(handler.queueIds, before);
    expect(handler.userAhead, 0);
  });

  Future<CodecoreAudioHandler> reopen() async {
    backend = FakeBackend();
    handler = newHandler();
    addTearDown(handler.dispose);
    return handler;
  }

  test('the app closed in «Coda dell’host» reopens on the queue and mode «Esci» would give', () async {
    await startIn(ShuffleMode.plus);
    await c.read(jamProvider.notifier).debugBegin(JamRole.guest, jamState);
    await handler.playQueue([QueueId(ids[3])], 0);
    await pumpEventQueue(); // the Jam's own player state drops «+» from the settings
    final h = await reopen();
    bool? plus;
    await PlaybackPersistence(h, store).restore(applyPlus: (on) => plus = on);
    expect(h.queueIds, before);
    expect(h.currentIndex, 1);
    expect(h.shuffleEnabled, true);
    expect(plus, true);
    expect(backend.seeks.last, const Duration(minutes: 1));
  });

  test('the app closed in «Coda insieme» reopens on the part not yet played', () async {
    await startIn(ShuffleMode.plus);
    final jam = c.read(jamProvider.notifier);
    await jam.debugBegin(JamRole.guest, together([other, mine(1)], 0));
    await handler.playQueue([QueueId(ids[3])], 0);
    await pumpEventQueue();
    // The part changes meanwhile: our track 1 was played, the Jam moves on.
    jam.debugState(together([other, mine(1)], 1));
    final h = await reopen();
    bool? plus;
    await PlaybackPersistence(h, store).restore(applyPlus: (on) => plus = on);
    expect(h.queueIds, [ids[2], ids[0]]);
    expect(h.currentIndex, 0);
    expect(h.shuffleEnabled, true);
    expect(plus, true);
    expect(store.readPlayback().queueIds, [ids[2], ids[0]]);
  });

  test('no saved copy is left after the exit, or after the reopening', () async {
    await startIn(ShuffleMode.shuffle);
    final jam = c.read(jamProvider.notifier);
    await jam.debugBegin(JamRole.guest, jamState);
    expect(store.readJamAside(), isNotNull);
    await jam.end();
    expect(store.readJamAside(), isNull);

    await jam.debugBegin(JamRole.guest, jamState);
    final h = await reopen();
    var seenInside = false;
    await PlaybackPersistence(h, store).restore(applyPlus: (_) {
      // Queue back and flushed, copy still there: a kill now finds it again.
      seenInside = store.readJamAside() != null && store.readPlayback().queueIds.isNotEmpty;
    });
    expect(seenInside, true);
    expect(store.readJamAside(), isNull);
  });

  test('a copy is dropped even when applying it fails: no loop on a bad copy', () async {
    await store.writeJamAside(SavedPlayback(queueIds: ids.take(2).toList()), plus: true);
    final h = await reopen();
    await expectLater(
        PlaybackPersistence(h, store).restore(applyPlus: (_) => throw StateError('boom')),
        throwsStateError);
    expect(store.readJamAside(), isNull);
  });

  test('a host copy (no queue) keeps the saved queue and brings back its mode', () async {
    await store.writePlayback(SavedPlayback(
        queueIds: ids.take(3).toList(), index: 1, positionMs: 5000));
    await store.writeJamAside(const SavedPlayback(shuffle: true), plus: true);
    final h = await reopen();
    bool? plus;
    await PlaybackPersistence(h, store).restore(applyPlus: (on) => plus = on);
    expect(h.queueIds, ids.take(3));
    expect(h.currentIndex, 1);
    expect(h.shuffleEnabled, true);
    expect(plus, true);
  });

  test('a position exactly at the end of the track is not saved either', () async {
    await startIn(ShuffleMode.off);
    backend.posC.add(const Duration(milliseconds: 190000));
    backend.stateC.add(BackendState.paused);
    await pumpEventQueue();
    expect(handler.playbackState.value.position, const Duration(milliseconds: 190000));
    await c.read(jamProvider.notifier).debugBegin(JamRole.guest, jamState);
    expect(store.readPlayback().positionMs, 0);
  });

  test('a position exactly at the end of the track is not restored', () async {
    await handler.restore([QueueId(ids[0])], 0, const Duration(milliseconds: 190000));
    expect(backend.seeks, isEmpty);
  });

  test('a position past the end of the track is not saved either', () async {
    await startIn(ShuffleMode.off);
    backend.posC.add(const Duration(minutes: 4, seconds: 7)); // a stale, extrapolated position
    backend.stateC.add(BackendState.paused);
    await pumpEventQueue();
    expect(handler.playbackState.value.position, const Duration(minutes: 4, seconds: 7));
    await c.read(jamProvider.notifier).debugBegin(JamRole.guest, jamState);
    expect(store.readPlayback().positionMs, 0);
    expect(store.readJamAside()!.queue.positionMs, 0);
  });

  test('a position past the end of the trimmed part is not saved (R-390)', () async {
    await (db.update(db.tracks)..where((t) => t.id.equals(ids[0])))
        .write(const TracksCompanion(trimStartMs: Value(10000), trimEndMs: Value(70000)));
    await handler.restore([QueueId(ids[0])], 0, const Duration(seconds: 30));
    backend.posC.add(const Duration(seconds: 65)); // inside the file's length, past the 60 s part
    backend.stateC.add(BackendState.paused);
    await pumpEventQueue();
    await c.read(jamProvider.notifier).debugBegin(JamRole.guest, jamState);
    expect(store.readPlayback().positionMs, 0);
  });

  test('«Ascolta intero» of a trimmed track: the position is judged in the part\'s time (R-390)', () async {
    await (db.update(db.tracks)..where((t) => t.id.equals(ids[0])))
        .write(const TracksCompanion(trimStartMs: Value(10000), trimEndMs: Value(70000)));
    await handler.restore([QueueId(ids[0])], 0, Duration.zero);
    await handler.skipToQueueItemFull(0);
    backend.posC.add(const Duration(seconds: 65)); // file time: 55 s into the 60 s part
    backend.stateC.add(BackendState.paused);
    await pumpEventQueue();
    await c.read(jamProvider.notifier).debugBegin(JamRole.guest, jamState);
    expect(store.readPlayback().positionMs, 55000);
  });

  test('a position past the end of the track is not restored', () async {
    await handler.restore([QueueId(ids[0])], 0, const Duration(minutes: 4, seconds: 7));
    expect(backend.seeks.where((d) => d > const Duration(milliseconds: 190000)), isEmpty);
    expect(handler.playbackState.value.position, Duration.zero);
  });

  test('after a guest Jam, a host Jam gives back the host\'s own queue, not the guest\'s old one', () async {
    await startIn(ShuffleMode.off);
    final jam = c.read(jamProvider.notifier);
    await jam.debugBegin(JamRole.guest, jamState);
    await jam.end();
    await pumpEventQueue();
    expect(handler.queueIds, before);
    jam.reset();
    await handler.playQueue([QueueId(ids[3])], 0); // what the user plays between the two Jams
    await pumpEventQueue();
    await jam.debugBegin(JamRole.host, jamState);
    await pumpEventQueue();
    await jam.debugFinish();
    await pumpEventQueue();
    expect(handler.queueIds, [ids[3]]);
  });

  test('restoring twice puts the queue back only once', () async {
    await startIn(ShuffleMode.shuffle);
    final local = JamLocalQueue(() => c.read(_refProvider), () => const []);
    await local.save();
    await local.restore();
    handler.setShuffleAndRepeat(shuffle: false, repeat: PlayRepeat.off); // the user changes it
    await local.restore();
    expect(handler.shuffleEnabled, false, reason: 'the second restore must do nothing');
  });

  test('the same part of ours seen twice is written aside once (D-341)', () async {
    await startIn(ShuffleMode.off);
    final jam = c.read(jamProvider.notifier);
    await jam.debugBegin(JamRole.guest, together([other, mine(1)], 0));
    await pumpEventQueue();
    jam.debugState(together([other, mine(1)], 1)); // our part moved: one write
    await pumpEventQueue();
    final after = persistence.keeps;
    jam.debugState(JamState(
        version: 3,
        hostDeviceId: 'h',
        outputDeviceId: 'h',
        mode: JamMode.together,
        items: [other, mine(1)],
        currentIndex: 1)); // same part, new version: no write
    await pumpEventQueue();
    expect(persistence.keeps, after);
  });

  test('a late state after «Esci» does not overwrite the Jam', () async {
    await startIn(ShuffleMode.off);
    final jam = c.read(jamProvider.notifier);
    await jam.debugBegin(JamRole.guest, together([other, mine(1)], 0));
    jam.debugState(together([other, mine(1)], 0));
    final shown = c.read(jamProvider).jam;
    final ending = jam.end(); // the exit part is worked out before its first await
    jam.debugState(together([other], 0)); // late, without our tracks
    expect(identical(c.read(jamProvider).jam, shown), isTrue);
    await ending;
  });

  // ---- a host's own tracks played in the Jam count as listened ----

  /// The host's Jam over the seed [seed] (library ids, as the seed gives them), at item [cur].
  JamState hostJam(List<int> seed, int cur, {int pos = 0, JamMode mode = JamMode.host}) {
    final keys = jamPartKeys(seed);
    return JamState(
        version: 2,
        hostDeviceId: 'h',
        outputDeviceId: 'h',
        mode: mode,
        items: [
          for (final (n, id) in seed.indexed)
            JamItem(id: n + 1, ownerDeviceId: '', title: 't$id', ext: 'mp3', ref: '$id', partKey: keys[n], durationMs: 190000),
        ],
        currentIndex: cur,
        positionMs: pos);
  }

  Future<void> hostJamUntil(List<int> seed, int cur, {int pos = 0, JamMode mode = JamMode.host}) async {
    final jam = c.read(jamProvider.notifier);
    await jam.debugBegin(JamRole.host, hostJam(seed, 0, mode: mode), seed: seed);
    jam.debugState(hostJam(seed, cur, pos: pos, mode: mode));
    await jam.debugFinish();
    await pumpEventQueue();
  }

  test('host: played tracks stay before the current one, the queue goes on at the first not played, paused', () async {
    await startIn(ShuffleMode.off); // queue [0,1,2], on 1; the Jam plays 1, 2, 0
    await hostJamUntil([ids[1], ids[2], ids[0]], 2); // 1 and 2 played, 0 current, never started
    expect(handler.queueIds, [ids[0], ids[1], ids[2]]);
    expect(handler.currentIndex, 0);
    expect(handler.isPlaying, false);
    expect(store.readPlayback().queueIds, [ids[0], ids[1], ids[2]]);
    expect(store.readPlayback().index, 0);
    expect(store.readPlayback().positionMs, 0);
  });

  test('host: nothing of ours played, the queue is as before', () async {
    await startIn(ShuffleMode.off);
    await hostJamUntil([ids[1], ids[2], ids[0]], 0);
    expect(handler.currentIndex, 1);
    expect(backend.seeks.last, const Duration(minutes: 1));
  });

  test('host: the current track partly played resumes at the Jam position', () async {
    await startIn(ShuffleMode.off);
    await hostJamUntil([ids[1], ids[2], ids[0]], 1, pos: 30000);
    expect(handler.currentIndex, 2);
    expect(backend.seeks.last, const Duration(seconds: 30));
  });

  test('host: a current track heard to its end counts as played', () async {
    await startIn(ShuffleMode.off);
    await hostJamUntil([ids[1], ids[2], ids[0]], 1, pos: 190000);
    expect(handler.currentIndex, 0);
  });

  test('host: all played is the state of a queue that reached its end', () async {
    await startIn(ShuffleMode.off);
    await hostJamUntil([ids[1], ids[2], ids[0]], 2, pos: 190000);
    expect(handler.queueIds, [ids[0], ids[1], ids[2]]);
    expect(handler.currentIndex, 2);
  });

  test('host: the same track twice is matched by occurrence', () async {
    await handler.restore([QueueId(ids[0]), QueueId(ids[1]), QueueId(ids[0])], 0, Duration.zero);
    await pumpEventQueue();
    await hostJamUntil([ids[0], ids[1], ids[0]], 1); // the first 0 played, 1 current
    expect(handler.currentIndex, 1);
    c.read(jamProvider.notifier).reset();
    await handler.restore([QueueId(ids[0]), QueueId(ids[1]), QueueId(ids[0])], 0, Duration.zero);
    await hostJamUntil([ids[0], ids[1], ids[0]], 2); // 0 and 1 played
    expect(handler.currentIndex, 2);
  });

  test('host: a streamed entry between played tracks is not skipped', () async {
    final stream = const QueueId(-7);
    await handler.restore([QueueId(ids[0]), stream, QueueId(ids[1])], 0, Duration.zero);
    await pumpEventQueue();
    final queue = List.of(handler.queueIds);
    await hostJamUntil([ids[0], ids[1]], 1); // 0 played, 1 current
    expect(handler.queueIds, queue);
    expect(handler.currentIndex, 1); // the stream, which the Jam never had
  });

  test('host: «Coda insieme» keeps the mode and moves the queue too', () async {
    await startIn(ShuffleMode.shuffle);
    await hostJamUntil([ids[1], ids[2], ids[0]], 2, mode: JamMode.together);
    expect(mode(), ShuffleMode.shuffle);
    expect(handler.currentIndex, 0);
    expect(store.readPlayback().index, 0);
    expect(store.readPlayback().shuffle, true);
  });

  /// The host's Jam playing, then ended by the real end command [afterMs] later.
  JamState endedAfter(List<int> seed, int cur, int afterMs) {
    final playing = hostJam(seed, cur).copyWith(playing: true, positionMs: 0, positionAt: 1000);
    return applyCommand(playing, const JamCommand.end(), from: 'h', nowMs: 1000 + afterMs).state!;
  }

  Future<void> endWith(List<int> seed, JamState ended) async {
    final jam = c.read(jamProvider.notifier);
    await jam.debugBegin(JamRole.host, hostJam(seed, 0), seed: seed);
    jam.debugState(ended);
    await pumpEventQueue();
  }

  test('host: «Termina» while playing resumes where the Jam stopped, not at the last seek', () async {
    await startIn(ShuffleMode.off);
    final seed = [ids[1], ids[2], ids[0]];
    await endWith(seed, endedAfter(seed, 1, 30000));
    expect(handler.currentIndex, 2);
    expect(backend.seeks.last, const Duration(seconds: 30));
    expect(store.readPlayback().index, 2);
  });

  test('host: «Termina» with the current track run to its end counts it as played', () async {
    await startIn(ShuffleMode.off);
    final seed = [ids[1], ids[2], ids[0]];
    await endWith(seed, endedAfter(seed, 1, 190000));
    expect(handler.currentIndex, 0);
  });

  test('host: a partial track after a streamed entry resumes on itself', () async {
    await handler.restore([const QueueId(-7), QueueId(ids[0]), QueueId(ids[1])], 0, Duration.zero);
    await pumpEventQueue();
    await hostJamUntil([ids[0], ids[1]], 0, pos: 30000);
    expect(handler.currentIndex, 1);
    expect(backend.seeks.last, const Duration(seconds: 30));
  });

  test('host: the «play next» block still ahead is kept, what was played of it is not', () async {
    await handler.restore([for (final i in ids) QueueId(i)], 0, Duration.zero, userAhead: 2);
    await pumpEventQueue();
    await hostJamUntil(ids, 1); // 0 played, 1 (first of the block) never started
    expect(handler.currentIndex, 1);
    expect(handler.userAhead, 1);
  });

  test('host: a seed track the Jam never took does not hold the restart point back', () async {
    await handler.restore([for (final i in ids.take(3)) QueueId(i)], 0, Duration.zero);
    await pumpEventQueue();
    final seed = ids.take(3).toList();
    final all = hostJam(seed, 0);
    final jam = c.read(jamProvider.notifier);
    // Track 1 was refused: the Jam holds only 0 and 2, now on 2 at 30 s.
    final held = all.copyWith(items: [all.items[0], all.items[2]]);
    await jam.debugBegin(JamRole.host, held, seed: seed);
    jam.debugState(held.copyWith(currentIndex: 1, positionMs: 30000));
    await jam.debugFinish();
    await pumpEventQueue();
    expect(handler.currentIndex, 2);
    expect(backend.seeks.last, const Duration(seconds: 30));
  });

  test('host: shuffle on, current track not the first', () async {
    await startIn(ShuffleMode.shuffle); // on index 1
    await hostJamUntil([ids[1], ids[2], ids[0]], 1);
    expect(mode(), ShuffleMode.shuffle);
    expect(handler.currentIndex, 2);
    expect(store.readPlayback().index, 2);
    expect(store.readPlayback().queueIds, before);
  });
}
