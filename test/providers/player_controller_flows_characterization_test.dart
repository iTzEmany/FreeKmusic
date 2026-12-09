import 'dart:math';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/player_streams.dart' show PlayContext, audioHandlerProvider, playContextOf;
import 'package:codecore/providers/list_shuffle_providers.dart' show libraryListKey, listKeyOf;
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/shuffle_plus/plus_allowed.dart' show ShufflePlusBlock;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

/// 181.7 step 3: the four ways the app starts and edits a queue, as
/// `PlayerController` does them today, and `listPlayingProvider` following
/// `queueChanges`. Search results with similar songs are in play_from_search_test.dart.
class _LastPick implements Random {
  @override
  int nextInt(int max) => max - 1;
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0;
}

void main() {
  late AppDatabase db;
  late CodecoreAudioHandler handler;
  late List<Track> tracks;
  late bool plus;
  late PlayerController ctrl;
  ShufflePlusBlock? block;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    for (final n in ['a', 'b', 'c', 'd', 'e']) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/$n.mp3',
          title: n,
          albumKey: 'k',
          format: 'mp3',
          sizeBytes: 1,
          mtimeMs: 1,
          addedAt: 1,
          durationMs: const Value(100000)));
    }
    tracks = await db.select(db.tracks).get();
    handler = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
    plus = false;
    block = null;
    ctrl = PlayerController(handler, null,
        shufflePlus: () => plus,
        setShufflePlus: (on) => plus = on,
        plusBlock: (_) async => block,
        random: _LastPick());
  });
  tearDown(() async {
    ctrl.dispose();
    await handler.dispose();
    await db.close();
  });

  List<int> ids() => [for (final t in tracks) t.id];

  group('play from the library', () {
    test('a row tap plays the list from that row, with its context, and the queue is the list', () async {
      await ctrl.playFromList(tracks, 2, context: const PlayContext(PlayContextKind.playlist, 'Mix'));
      await pumpEventQueue();
      expect(handler.currentTrack!.id, tracks[2].id);
      expect(handler.queueIds, ids());
      final ctx = playContextOf(handler)!;
      expect((ctx.kind, ctx.name), (PlayContextKind.playlist, 'Mix'));
      expect(handler.sourceIds, ids());
    });

    test('playAll without a key starts from the first with shuffle off', () async {
      await ctrl.playAll(tracks);
      await pumpEventQueue();
      expect(handler.currentTrack!.id, tracks.first.id);
      expect(handler.shuffleEnabled, isFalse);
    });

    test('an empty list plays nothing and changes nothing', () async {
      await ctrl.playFromList(const [], 0);
      expect(handler.currentTrack, isNull);
      expect(handler.queueIds, isEmpty);
    });

    test('a list started with a key is «playing»; another key or a changed list is not', () async {
      await ctrl.playAll(tracks, listKey: 'page-1');
      await pumpEventQueue();
      expect(ctrl.isPlayingList('page-1'), isTrue);
      expect(ctrl.isPlayingList('page-2'), isFalse);
      expect(ctrl.isPlayingList(listKeyOf(ids())), isTrue, reason: 'the hash of the ids counts too');
      await ctrl.playFromList(tracks.take(2).toList(), 0);
      await pumpEventQueue();
      expect(ctrl.isPlayingList('page-1'), isFalse);
    });
  });

  group('search and play', () {
    test('a picked library song plays alone with the search context and plain shuffle off', () async {
      await ctrl.toggleShuffle();
      expect(handler.shuffleEnabled, isTrue);
      final r = await ctrl.playFromSearch(track: tracks[3]);
      await pumpEventQueue();
      expect(r, isFalse, reason: 'no similar-songs source wired: nothing fills the queue');
      expect(handler.queueIds, [tracks[3].id]);
      expect(handler.shuffleEnabled, isFalse);
      expect(playContextOf(handler)!.kind, PlayContextKind.search);
      expect(ctrl.similarTitle.value, isNull);
    });

    test('in a Jam a pick joins the shared queue and starts nothing here', () async {
      final added = <List<int>>[];
      final c = PlayerController(handler, null,
          jamActive: () => true,
          addToJam: (i) async {
            added.add(i);
            return (added: 1, full: false);
          });
      addTearDown(c.dispose);
      expect(await c.playFromSearch(track: tracks[1]), isFalse);
      expect(added, [
        [tracks[1].id]
      ]);
      expect(handler.queueIds, isEmpty);
    });
  });

  group('shuffle over everything (Shuffle+ of the library)', () {
    test('starts from a random song, shuffle on, Shuffle+ on when nothing blocks it', () async {
      await ctrl.playShufflePlus(ids(), context: const PlayContext(PlayContextKind.library));
      await pumpEventQueue();
      expect(handler.currentTrack!.id, tracks.last.id, reason: 'the _LastPick random');
      expect(handler.shuffleEnabled, isTrue);
      expect(plus, isTrue);
    });

    test('a block keeps plain shuffle: Shuffle+ off', () async {
      block = ShufflePlusBlock.noTool;
      await ctrl.playShufflePlus(ids());
      await pumpEventQueue();
      expect(handler.shuffleEnabled, isTrue);
      expect(plus, isFalse);
    });

    test('in a Jam, or with no ids, nothing starts', () async {
      await ctrl.playShufflePlus(const []);
      final c = PlayerController(handler, null, jamActive: () => true);
      addTearDown(c.dispose);
      await c.playShufflePlus(ids());
      expect(handler.queueIds, isEmpty);
    });

    test('the Home list key survives a shrunk queue (D-767): a removed track is still the same list', () async {
      await ctrl.playShufflePlus(ids(), listKey: libraryListKey);
      await pumpEventQueue();
      expect(ctrl.isPlayingList(libraryListKey), isTrue);
      await ctrl.removeFromQueue(0);
      await pumpEventQueue();
      expect(ctrl.isPlayingList(libraryListKey), isTrue);
    });
  });

  group('manage the queue', () {
    setUp(() async {
      await ctrl.playFromList(tracks, 0);
      await pumpEventQueue();
    });

    test('add puts a song at the end of what the user asked for; remove, reorder and jump act on indexes', () async {
      final before = handler.queueIds.length;
      await ctrl.addToQueue(tracks[4].id);
      expect(handler.queueIds.length, before + 1);
      expect(handler.queueIds[1], tracks[4].id, reason: 'a user add goes right after the current one');
      final target = handler.queueIds[2];
      await ctrl.jumpToQueueIndex(2);
      await pumpEventQueue();
      expect(handler.currentQueueId, target, reason: 'the jump lands on the entry that was at index 2');
      await ctrl.removeFromQueue(handler.queueIds.length - 1);
      expect(handler.queueIds.length, before);
    });

    test('reorder moves one entry', () async {
      final first = handler.queueIds.first;
      ctrl.reorderQueue(0, 3);
      expect(handler.queueIds.contains(first), isTrue);
      expect(handler.queueIds.first, isNot(first));
    });

    test('«Svuota» clears what follows and hands back the old queue for an undo', () async {
      await ctrl.addToQueue(tracks[4].id);
      final undo = ctrl.clearUpcoming();
      expect(undo, isNotNull);
      expect(handler.queueIds, [handler.queueIds.first]);
      expect(handler.sourceIds, isNull);
      final after = List.of(handler.queueIds);
      ctrl.restoreQueue(undo!);
      expect(handler.queueIds, isNot(after));
    });

    test('«Svuota» tells the lists and ends the similar-songs refill', () async {
      var events = 0;
      final sub = handler.queueChanges.listen((_) => events++);
      addTearDown(sub.cancel);
      ctrl.similarTitle.value = 'Seed';
      ctrl.clearUpcoming();
      await pumpEventQueue();
      expect(events, greaterThan(0), reason: 'the queue stream emits');
      expect(ctrl.similarTitle.value, isNull, reason: 'no refill after «Svuota»');
    });

    test('with nothing playing «Svuota» returns null', () async {
      final fresh = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
      addTearDown(fresh.dispose);
      expect(PlayerController(fresh, null).clearUpcoming(), isNull);
    });
  });

  test('listPlayingProvider follows queueChanges: true while that list plays, false after another starts', () async {
    final c = ProviderContainer(overrides: [
      audioHandlerProvider.overrideWithValue(handler),
      trackRepositoryProvider.overrideWithValue(TrackRepository(db)),
      playerControllerProvider.overrideWithValue(ctrl),
    ]);
    addTearDown(c.dispose);
    final seen = <bool>[];
    final key = listKeyOf(ids());
    c.listen(listPlayingProvider(key), (_, v) => seen.add(v), fireImmediately: true);
    expect(seen, [false]);
    await ctrl.playAll(tracks);
    await pumpEventQueue();
    expect(c.read(listPlayingProvider(key)), isTrue);
    await ctrl.playFromList(tracks.take(2).toList(), 0);
    await pumpEventQueue();
    expect(c.read(listPlayingProvider(key)), isFalse);
    expect(seen.first, isFalse);
    expect(seen, contains(true));
  });
}
