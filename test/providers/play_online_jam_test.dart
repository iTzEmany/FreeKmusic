import 'package:codecore/core/audio/queue_id.dart';
import 'dart:io';
import 'dart:math' show Random;

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/services/jam/jam_online_adder.dart';
import 'package:codecore/services/stream/stream_cache.dart';
import 'package:codecore/services/stream/stream_preparer.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';
import '../support/fake_stream_preparer.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

YtResult _r(String id) => YtResult(id: id, title: 'T$id', channel: 'C', duration: null);

void main() {
  late AppDatabase db;
  late OnlineEntries online;
  late CodecoreAudioHandler handler;
  late PlayerController player;
  late List<int> ids;
  late bool plus;
  late bool jam;
  final toJam = <List<int>>[];
  final onlineToJam = <String>[];
  int? downloaded;
  var lookupFails = false;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    online = OnlineEntries();
    final repo = TrackRepository(db);
    handler = CodecoreAudioHandler(
      FakeBackend(),
      PlayQueue(),
      repo, streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
      onError: (_) {},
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
    jam = true;
    toJam.clear();
    onlineToJam.clear();
    downloaded = null;
    lookupFails = false;
    player = PlayerController(
      handler,
      null,
      jamActive: () => jam,
      addToJam: (ids) async {
        toJam.add(ids);
        return (added: ids.length, full: false);
      },
      addOnlineToJam: (r) {
        onlineToJam.add(r.id);
        return true;
      },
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

  test('with a Jam active every queueing path goes to the shared queue, not the local one', () async {
    player.addToQueue(ids[0]);
    await player.enqueueOnline(_r('a'));
    await player.playOnline(_r('c'));
    final rows = await db.select(db.tracks).get();
    await player.playFromList(rows, 1);
    expect(toJam, [
      [ids[0]],
      [ids[1]],
    ]);
    expect(onlineToJam, ['a', 'c']);
    expect(handler.queueIds, ids);
  });

  test('playMixed in a Jam queues only the picked item: a track as a track, a song as online', () async {
    final rows = await db.select(db.tracks).get();
    final mix = <MixItem>[
      (track: rows[0], online: null, seedTitle: null),
      (track: null, online: _r('s0'), seedTitle: null),
      (track: rows[1], online: null, seedTitle: null),
    ];
    await player.playMixed(mix, index: 1);
    expect(toJam, isEmpty);
    expect(onlineToJam, ['s0']);
    await player.playMixed(mix, index: 2);
    expect(toJam, [[ids[1]]]);
    await player.playMixed(mix, index: 99);
    expect(toJam, [[ids[1]], [ids[1]]], reason: 'out of range: the last item');
    // Shuffle on and no index: the random item, as the Play button of a list.
    await player.setShuffle(true);
    player = PlayerController(handler, null,
        jamActive: () => true,
        addToJam: (i) async {
          toJam.add(i);
          return (added: i.length, full: false);
        },
        addOnlineToJam: (r) {
          onlineToJam.add(r.id);
          return true;
        },
        random: _FixedRandom(1));
    await player.playMixed(mix);
    expect(onlineToJam, ['s0', 's0']);
    expect(handler.queueIds, ids, reason: 'the local queue is untouched');
  });

  test('in a Jam Shuffle+ of a list and resuming the last queue leave the local queue alone', () async {
    await handler.playQueue([for (final i in ids) QueueId(i)], 1);
    await player.playShufflePlus(ids);
    expect(await player.resumeLastQueue(), isTrue);
    expect(handler.currentIndex, 1, reason: 'not restarted from its first song');
    expect(handler.queueIds, ids);
    expect(handler.shuffleEnabled, isFalse);
  });

  test('without a Jam the same calls stay local', () async {
    jam = false;
    player.addToQueue(ids[0]);
    await player.enqueueOnline(_r('a'));
    expect(toJam, isEmpty);
    expect(onlineToJam, isEmpty);
    expect(handler.queueIds.sublist(0, 2), [ids[0], ids[0]]);
    expect(handler.queueIds.length, 4);
  });

  test('in a Jam a stream shadow row goes as an online track, a file as a track', () async {
    final shadow = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: 'stream:youtube:abc', title: 'S', albumKey: 'k', format: '', sizeBytes: 0,
        mtimeMs: 0, addedAt: 1, kind: const Value(2)));
    final jamCtl = _SpyJam();
    final container = ProviderContainer(overrides: [
      trackRepositoryProvider.overrideWithValue(TrackRepository(db)),
      jamProvider.overrideWith(() => jamCtl),
    ]);
    addTearDown(container.dispose);
    await container.read(jamProvider.notifier).addLibraryIds([ids[0], shadow]);
    expect(jamCtl.online, ['abc']);
    expect(jamCtl.files, [ids[0]]);
  });

  test('a Jam entry (own add and own fetch) waits for the file through ready(), never an address (R-83)', () async {
    final dir = Directory.systemTemp.createTempSync('jam_ready');
    final prep = _UrlTrapPreparer(StreamRowRepository(db), dir);
    final fetched = await jamFetchByVideoId(
        const JamItem(
            id: 1, ownerDeviceId: 'o', title: 'Tv', ext: 'm4a', ref: 'yt:youtube:v', videoId: 'v'),
        prep.ready);
    expect(fetched!.existsSync(), isTrue);

    final cache = StreamCache(Directory('${dir.path}/c'), freeSpace: () async => null);
    await cache.open();
    final sent = <String>[];
    JamOnlineAdder(
      ownId: 'me',
      cache: cache,
      ready: prep.ready,
      send: (c) async {
        sent.add(c.item!.title);
        return null;
      },
      onFailed: (_) {},
    ).add(_r('w'));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(prep.asked, ['youtube:v', 'youtube:w']);
    expect(sent, ['Tw']);
  });
}

/// A preparer that has a YouTube address for every key: asking it for one fails the test.
class _UrlTrapPreparer extends FakeStreamPreparer {
  _UrlTrapPreparer(super.tracks, super.dir);

  @override
  Future<StreamStart> start(String key, YtResult r, {bool keep = true}) => throw StateError('Jam asked for an address');

  @override
  Future<StreamStart> restart(String key, YtResult r, {bool keep = true}) => throw StateError('Jam asked for an address');
}

class _SpyJam extends JamController {
  final online = <String>[];
  final files = <int>[];
  @override
  bool addOnline(YtResult r) {
    online.add(r.id);
    return true;
  }

  @override
  Future<JamAddResult> addTracks(List<Track> tracks, {bool inherited = false}) async {
    files.addAll(tracks.map((t) => t.id));
    return (added: tracks.length, full: false);
  }
}

class _FixedRandom implements Random {
  _FixedRandom(this.value);
  final int value;
  @override
  int nextInt(int max) => value;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}
