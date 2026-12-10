import 'package:codecore/core/audio/queue_id.dart';
import 'dart:async';
import 'dart:io';
import 'dart:math' show Random;

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show plusAllowedNow;
import 'package:codecore/providers/player_streams.dart' show PlayContext, audioHandlerProvider, playContextOf;
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/services/shuffle_plus/plus_allowed.dart';
import 'package:codecore/services/shuffle_plus/shuffle_mode.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';
import '../support/fake_stream_preparer.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

YtResult _r(String id) => YtResult(id: id, title: 'T$id', channel: 'C', duration: null);

final _refProvider = Provider<Ref>((ref) => ref);

const _album = PlayContext(PlayContextKind.album, 'Wall');

void main() {
  late AppDatabase db;
  late OnlineEntries online;
  late CodecoreAudioHandler handler;
  late PlayerController player;
  late List<int> ids;
  late List<PlaybackFailure> failures;
  late bool plus;
  int? downloaded;
  var lookupFails = false;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    failures = [];
    online = OnlineEntries();
    final repo = TrackRepository(db);
    handler = CodecoreAudioHandler(
      FakeBackend(),
      PlayQueue(),
      repo, streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
      onError: failures.add,
      online: online,
      preparer: FakeStreamPreparer(StreamRowRepository(db), Directory.systemTemp.createTempSync('play_online')),
    );
    ids = [
      for (final n in ['a', 'b'])
        await db.into(db.tracks).insert(TracksCompanion.insert(
              path: '/m/$n.mp3',
              title: 'Song $n',
              albumKey: 'k',
              format: 'mp3',
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: 1,
            )),
    ];
    plus = true;
    downloaded = null;
    lookupFails = false;
    player = PlayerController(
      handler,
      null,
      shufflePlus: () => plus,
      setShufflePlus: (on) => plus = on,
      libraryIdOf: (_) async {
        if (lookupFails) throw StateError('index unreadable');
        return downloaded;
      },
    );
    await handler.playQueue([for (final i in ids) QueueId(i)], 0);
  });
  tearDown(() async {
    await handler.dispose();
    await db.close();
  });

  test('append* puts later rows at the end in call order, outside the user block', () async {
    final slow = Completer<int?>();
    var first = true;
    player = PlayerController(handler, null, libraryIdOf: (_) {
      if (!first) return Future.value(null);
      first = false;
      return slow.future;
    });
    await player.addToQueue(ids[1]); // a user entry: stays right after the current track
    final x = player.appendOnline(_r('x')); // slow lookup, issued first
    final t = player.appendTrack(ids[0]);
    final y = player.appendOnline(_r('y'));
    slow.complete(null);
    await Future.wait([x, t, y]);
    final q = handler.queueIds;
    expect(q.length, 6);
    expect(q.sublist(0, 3), [ids[0], ids[1], ids[1]]);
    expect(q[3].value < 0 && q[5].value < 0 && q[4] == ids[0], isTrue);
    expect(handler.userAhead, 1);
  });

  test('playOnline inserts after the current track and jumps to it', () async {
    await player.playOnline(_r('x'));
    final q = handler.queueIds;
    expect(q.length, 3);
    expect([q[0], q[2]], ids);
    expect(QueueId(q[1].value).isOnline, isTrue);
    expect(handler.currentIndex, 1);
  });

  test('playOnline con un blocco suona il risultato online', () async {
    final c = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/c.mp3', title: 'Song c', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1));
    handler.addToQueue(QueueId(c));
    await player.playOnline(_r('x'));
    expect(QueueId(handler.queueIds[handler.currentIndex].value).isOnline, isTrue);
    expect(handler.queueIds[handler.currentIndex + 1], c, reason: 'the block stays right after');
    expect(handler.userAhead, 1);
  });

  test('a result already downloaded plays the library track, no online entry', () async {
    downloaded = ids[1];
    await player.playOnline(_r('x'));
    expect(handler.queueIds, [ids[0], ids[1], ids[1]]);
    expect(handler.currentIndex, 1);
    expect(online.idsOf(_r('x')), isEmpty);
  });

  test('enqueueOnline goes right after the current track', () async {
    await player.enqueueOnline(_r('e'));
    final q = handler.queueIds;
    expect(QueueId(q[1].value).isOnline, isTrue);
    expect(q.length, 3);
    expect(handler.currentIndex, 0);
    expect(q[0], ids[0]);
  });

  test('a row tapped in an online album plays the album from that song, with its context and no radio', () async {
    var radio = 0;
    player = PlayerController(handler, null,
        libraryIdOf: (_) async => null, similarFill: (_) async { radio++; return null; });
    final list = [for (var i = 0; i < 4; i++) _r('v$i')];
    await player.playMixed([for (final r in list) (track: null, online: r, seedTitle: null)],
        index: 2, context: _album, listKey: 'album-k');
    expect([for (final i in handler.queueIds) online.entryOf(i)?.result.id], ['v0', 'v1', 'v2', 'v3']);
    expect(online.entryOf(handler.queueIds[handler.currentIndex])?.result.id, 'v2');
    expect(playContextOf(handler)?.kind, PlayContextKind.album);
    expect(playContextOf(handler)?.name, 'Wall');
    expect(player.isPlayingList('album-k'), isTrue);
    expect(radio, 0);
  });

  List<MixItem> album(int n) => [for (var i = 0; i < n; i++) (track: null, online: _r('v$i'), seedTitle: null)];

  test('playMixed of an online list: shuffle starts at a random song, the same items', () async {
    player = PlayerController(handler, null, random: _FixedRandom(3), libraryIdOf: (_) async => null);
    await player.playMixed(album(5), shuffle: true);
    expect(handler.shuffleEnabled, isTrue);
    expect(online.entryOf(handler.queueIds[handler.currentIndex])?.result.id, 'v3');
    expect(handler.queueIds.toSet(), hasLength(5));
  });

  test('playMixed of an online list sets the modes before the first song loads', () async {
    final dir = Directory.systemTemp.createTempSync('play_online_gate');
    addTearDown(() => dir.deleteSync(recursive: true));
    handler.preparer = FakeStreamPreparer(StreamRowRepository(db), dir)..gates['youtube:v0'] = Completer<void>();
    final playing = player.playMixed(album(2), shuffle: true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(handler.shuffleEnabled, isTrue);
    handler.preparer = FakeStreamPreparer(StreamRowRepository(db), dir);
    await playing.timeout(const Duration(seconds: 1), onTimeout: () {});
  });

  test('playMixed of an online list without shuffle un-shuffles a shuffled queue, in order', () async {
    await player.setShuffle(true);
    await player.playMixed(album(5), shuffle: false);
    expect([for (final i in handler.queueIds) online.entryOf(i)?.result.id], ['v0', 'v1', 'v2', 'v3', 'v4']);
    expect(handler.shuffleEnabled, isFalse);
  });

  test('an online list with Shuffle+ chosen on its page (cycleListShuffle) plays with Shuffle+; a genre mix does not', () async {
    final listModes = <Object, ShuffleMode>{};
    player = PlayerController(handler, null,
        shufflePlus: () => plus,
        setShufflePlus: (on) => plus = on,
        listMode: (k) => listModes[k] ?? ShuffleMode.off,
        setListMode: (k, m) => listModes[k] = m,
        libraryIdOf: (_) async => null);
    plus = false;
    await player.cycleListShuffle('k'); // off -> shuffle
    await player.cycleListShuffle('k'); // shuffle -> Shuffle+
    expect(listModes['k'], ShuffleMode.plus);
    await player.playMixed(album(6), listKey: 'k');
    expect(plus, isTrue);
    expect(handler.shuffleEnabled, isTrue);
    plus = true;
    await player.playMixed([(track: null, online: _r('g0'), seedTitle: 'Song a'), ...album(5)], listKey: 'k');
    expect(plus, isFalse, reason: 'the genre mix brings its own suggestions');
  });

  group('plusAllowedNow with online lists', () {
    late Ref ref;
    setUp(() {
      final c = ProviderContainer(overrides: [
        audioHandlerProvider.overrideWithValue(handler),
        trackRepositoryProvider.overrideWithValue(TrackRepository(db)),
      ]);
      addTearDown(c.dispose);
      ref = c.read(_refProvider);
    });

    test('a genre mix of 2 library songs and 3 suggestions is a short list for the player button', () async {
      await player.playMixed([
        for (final id in ids) (track: Track(hiddenByFolder: false, saved: false, coverSource: 0, id: id, path: '/m/$id.mp3', title: 'S', albumKey: 'k', durationMs: 1, format: 'mp3', sizeBytes: 1, mtimeMs: 1, hasCover: false, isFavorite: false, enrichStatus: 0, userEdited: false, missing: false, ignored: false, kind: 0, addedAt: 1, playCount: 0), online: null, seedTitle: null),
        for (var i = 0; i < 3; i++) (track: null, online: _r('g$i'), seedTitle: 'Song a'),
      ]);
      expect(handler.queueIds.where((i) => QueueId(i.value).isOnline), hasLength(3));
      expect(await plusAllowedNow(ref), ShufflePlusBlock.shortList);
    });

    test('an online album of 6: allowed; still allowed after play next and after «Svuota»', () async {
      await player.playMixed(album(6));
      expect(await plusAllowedNow(ref), isNull);
      handler.addToQueue(QueueId(ids[0])); // play next: the queue grows, the list is the same
      expect(await plusAllowedNow(ref), isNull);
      handler.clearUpcoming();
      expect(handler.sourceIds, isNull);
      expect(handler.queueIds, hasLength(1));
      expect(await plusAllowedNow(ref), ShufflePlusBlock.online, reason: 'one online song left, no list');
    });
  });

  test('playMixed queues library and online songs in the given order; shuffle keeps the same items', () async {
    final tracks = [
      for (final id in ids)
        (await db.select(db.tracks).get()).firstWhere((t) => t.id == id),
    ];
    final mix = <MixItem>[
      (track: tracks[0], online: null, seedTitle: null),
      (track: tracks[1], online: null, seedTitle: null),
      (track: null, online: _r('s0'), seedTitle: null),
    ];
    await player.playMixed(mix);
    expect(handler.queueIds.take(2), ids);
    expect(online.entryOf(handler.queueIds[2])?.result.id, 's0');
    expect(handler.queueIds, hasLength(3));
    await player.setShuffle(true);
    await player.playMixed(mix);
    expect(handler.queueIds.toSet(), hasLength(3));
    expect(handler.queueIds.where((i) => QueueId(i.value).isOnline), hasLength(1));
    expect(handler.queueIds.where(ids.contains), hasLength(2));
    plus = true;
    await player.playMixed([mix[0], mix[1]]);
    expect(plus, isTrue, reason: 'Shuffle+ stays');
  });

  test('playMixed: a song with a seed title enters the queue as a suggestion and is logged', () async {
    final logged = <String>[];
    player = PlayerController(handler, null,
        libraryIdOf: (_) async => null, onSuggested: (r, seed) => logged.add('${r.id}<$seed'));
    final tracks = await db.select(db.tracks).get();
    await player.playMixed([
      (track: tracks[0], online: null, seedTitle: null),
      (track: null, online: _r('s0'), seedTitle: 'Song a'),
      (track: null, online: _r('s1'), seedTitle: null),
    ]);
    final entries = [for (final i in handler.queueIds.where((i) => QueueId(i.value).isOnline)) online.entryOf(i)!];
    expect([for (final e in entries) (e.result.id, e.suggested, e.seedTitle)],
        [('s0', true, 'Song a'), ('s1', false, null)]);
    expect(logged, ['s0<Song a']);
  });

  test('playFromList starts the queue at the index, keeps Shuffle+ and tells the context', () async {
    player = PlayerController(handler, null,
        shufflePlus: () => plus, setShufflePlus: (on) => plus = on);
    final tracks = await db.select(db.tracks).get();
    await player.playFromList(tracks, 1, context: const PlayContext(PlayContextKind.favorites));
    expect(handler.queueIds, [for (final t in tracks) t.id]);
    expect(handler.currentIndex, 1);
    expect(plus, isTrue, reason: 'library only: Shuffle+ stays');
    expect(playContextOf(handler)?.kind, PlayContextKind.favorites);
  });

  test('playShufflePlus turns shuffle on and Shuffle+ with it where allowed; resumeLastQueue replays the queue', () async {
    plus = false;
    ShufflePlusBlock? block;
    player = PlayerController(handler, null,
        shufflePlus: () => plus,
        setShufflePlus: (on) => plus = on,
        plusBlock: (_) async => block,
        random: _FixedRandom(1));
    expect(await player.resumeLastQueue(), isTrue, reason: 'setUp left a queue');
    await player.playShufflePlus(ids);
    expect(handler.shuffleEnabled, isTrue);
    expect(plus, isTrue);
    expect(handler.queueIds[handler.currentIndex], ids[1], reason: 'the random pick plays first');
    block = ShufflePlusBlock.shortList;
    await player.playShufflePlus(ids);
    expect(plus, isFalse);
    expect(handler.shuffleEnabled, isTrue, reason: 'plain shuffle stays');
    final empty = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
    addTearDown(empty.dispose);
    expect(await PlayerController(empty, null).resumeLastQueue(), isFalse);
  });

  test('resumeLastQueue on radio stations plays them as stations again, in the radio context', () async {
    player = PlayerController(handler, null);
    await handler.playStations([
      const RadioStation(id: 's1', name: 'S1', streamUrl: 'http://x'),
      const RadioStation(id: 's2', name: 'S2', streamUrl: 'http://y'),
    ], 1);
    expect(await player.resumeLastQueue(), isTrue);
    expect(handler.isRadio, isTrue);
    expect(handler.currentIndex, 0);
    expect(playContextOf(handler)?.kind, PlayContextKind.radio);
  });

  test('resumeLastQueue on stations keeps the name of the context', () async {
    player = PlayerController(handler, null);
    await handler.playStations([const RadioStation(id: 's1', name: 'S1', streamUrl: 'http://x')], 0);
    handler.setPlayContext(PlayContextKind.radio.index, 'Jazz');
    await player.resumeLastQueue();
    expect(playContextOf(handler)?.name, 'Jazz');
  });

  test('playMixed: a lookup failing half way leaves the queue and the suggestion log alone', () async {
    final logged = <String>[];
    var calls = 0;
    player = PlayerController(handler, null,
        libraryIdOf: (_) async => ++calls == 2 ? throw StateError('index unreadable') : null,
        onSuggested: (r, seed) => logged.add(r.id));
    await player.playMixed([
      (track: null, online: _r('s0'), seedTitle: 'Song a'),
      (track: null, online: _r('s1'), seedTitle: 'Song a'),
    ]);
    expect(logged, isEmpty);
    expect(handler.queueIds, ids);
  });

  test('resumeLastQueue keeps the context of the list, and of the stations played last', () async {
    player = PlayerController(handler, null);
    final tracks = await db.select(db.tracks).get();
    await player.playFromList(tracks, 0, context: const PlayContext(PlayContextKind.favorites));
    await player.resumeLastQueue();
    expect(playContextOf(handler)?.kind, PlayContextKind.favorites);

    // A queue of stations and a song is not a radio queue: it replays as a list,
    // with the context of the stations started last.
    await player.playStations(
        [const RadioStation(id: 's', name: 'S', streamUrl: 'http://x')], 0,
        context: const PlayContext(PlayContextKind.search));
    final station = handler.queueIds.single;
    await handler.playQueue([station, QueueId(ids[0])], 0);
    await player.resumeLastQueue();
    expect(playContextOf(handler)?.kind, PlayContextKind.search);
    expect(handler.queueIds, [station, ids[0]]);
  });

  test('a new controller on the same handler resumes the queue with the list name', () async {
    final tracks = await db.select(db.tracks).get();
    await PlayerController(handler, null)
        .playFromList(tracks, 0, context: const PlayContext(PlayContextKind.playlist, 'Mix'));
    await PlayerController(handler, null).resumeLastQueue();
    expect(playContextOf(handler)?.kind, PlayContextKind.playlist);
    expect(playContextOf(handler)?.name, 'Mix');
  });

  test('playMixed from an index starts there', () async {
    final tracks = await db.select(db.tracks).get();
    await player.playMixed([
      (track: tracks[0], online: null, seedTitle: null),
      (track: null, online: _r('s0'), seedTitle: null),
      (track: tracks[1], online: null, seedTitle: null),
    ], index: 2);
    expect(handler.queueIds[handler.currentIndex], tracks[1].id);
  });

  test('playMixed with shuffle on starts at a random item, not the first, and tells the context', () async {
    player = PlayerController(handler, null,
        random: _FixedRandom(2), libraryIdOf: (_) async => null);
    final tracks = await db.select(db.tracks).get();
    await player.setShuffle(true);
    await player.playMixed([
      (track: tracks[0], online: null, seedTitle: null),
      (track: null, online: _r('s0'), seedTitle: null),
      (track: tracks[1], online: null, seedTitle: null),
    ], context: const PlayContext(PlayContextKind.library));
    expect(handler.queueIds[handler.currentIndex], tracks[1].id);
    expect(playContextOf(handler)?.kind, PlayContextKind.library);
  });

  test('during radio an online result replaces the stations', () async {
    await handler.playStations(
        [const RadioStation(id: 's', name: 'S', streamUrl: 'http://x')], 0);
    await player.enqueueOnline(_r('x'));
    expect(handler.queueIds.length, 1);
    expect(online.entryOf(handler.queueIds.single)?.result.id, 'x');
    expect(handler.isRadio, isFalse);
  });

  test('playOnline and enqueueOnline survive an unreadable download index', () async {
    lookupFails = true;
    await player.playOnline(_r('x'));
    await player.enqueueOnline(_r('x'));
    expect(handler.queueIds, ids);
    // F-1110: the tap is not silent
    expect(failures.map((f) => f.reason), [PlaybackFailureReason.onlineUnavailable, PlaybackFailureReason.onlineUnavailable]);
  });

  test('playOnline during radio plays the result alone', () async {
    await handler.playStations(
        [const RadioStation(id: 's', name: 'S', streamUrl: 'http://x')], 0);
    await player.playOnline(_r('x'));
    expect(handler.queueIds.length, 1);
    expect(online.entryOf(handler.queueIds.single)?.result.id, 'x');
    expect(handler.isRadio, isFalse);
  });
}

class _FixedRandom implements Random {
  _FixedRandom(this.value);
  final int value;
  @override
  int nextInt(int max) => value;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}
