import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/audio/playback_persistence.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

class _LogBackend extends FakeBackend {
  final log = <String>[];
  int failedUris = 0;
  @override
  Future<void> pause() {
    log.add('pause');
    return super.pause();
  }

  @override
  Future<void> loadUri(Uri uri, {Map<String, String> headers = const {}, Clip? clip}) {
    log.add('loadUri');
    if (failing.contains(uri.toString())) failedUris++;
    return super.loadUri(uri, headers: headers, clip: clip);
  }
}

void main() {
  late AppDatabase db;
  late _LogBackend backend;
  late OnlineEntries online;
  late CodecoreAudioHandler handler;
  late List<PlaybackFailure> failures;
  late List<int> lanFailed;
  late int libraryId;
  late PlayQueue queue;

  LanSource src(String n) => LanSource(
        uri: Uri.parse('http://192.168.1.5:8080/t/$n'),
        headers: {'X-Token': 'tok$n'},
        title: 'Lan $n',
        durationMs: 200000,
      );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/a.mp3', title: 'a', albumKey: 'k', format: 'mp3',
        sizeBytes: 1, mtimeMs: 1, addedAt: 1, durationMs: const Value(200000)));
    libraryId = (await db.select(db.tracks).get()).single.id;
    backend = _LogBackend();
    online = OnlineEntries();
    failures = [];
    lanFailed = [];
    queue = PlayQueue();
    handler = CodecoreAudioHandler(backend, queue, TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
        onError: failures.add, online: online)
      ..onLanFailed = (id) => lanFailed.add(id.value);
  });
  tearDown(() async {
    await handler.dispose();
    await db.close();
  });

  test('a LAN entry loads its exact uri and headers and is not persisted', () async {
    final id = online.registerLan(src('1'));
    await handler.playQueue([id, QueueId(libraryId)], 0);
    final l = backend.loadedUris.single;
    expect(l.uri.toString(), 'http://192.168.1.5:8080/t/1');
    expect(l.headers, {'X-Token': 'tok1'});
    expect(backend.loaded, isEmpty);
    expect(handler.mediaItem.value!.title, 'Lan 1');
    expect(savedQueue([id.value, libraryId], 0).ids, [libraryId]);
  });

  test('a load failure reports once and moves to the next track', () async {
    final bad = online.registerLan(src('bad'));
    backend.failing.add(src('bad').uri.toString());
    await handler.playQueue([bad, QueueId(libraryId)], 0);
    expect(lanFailed, [bad]);
    expect(failures.single.reason, PlaybackFailureReason.onlineUnavailable);
    expect(backend.loaded, ['/m/a.mp3']);
  });

  test('an explicit start position is honoured', () async {
    final id = online.registerLan(src('1'));
    await handler.restore([id], 0, const Duration(seconds: 30));
    expect(backend.seeks, [const Duration(seconds: 30)]);
  });

  test('a run of failed LAN entries does not stop the queue: the local track plays', () async {
    final ids = [for (var i = 0; i < 4; i++) online.registerLan(src('d$i'))];
    for (var i = 0; i < 4; i++) {
      backend.failing.add(src('d$i').uri.toString());
    }
    await handler.playQueue([...ids, QueueId(libraryId)], 0);
    expect(lanFailed, ids);
    expect(backend.loaded, ['/m/a.mp3']);
    expect(backend.playing, isTrue);
  });

  test('a backend error while a LAN entry plays reports once and skips to the next', () async {
    final id = online.registerLan(src('1'));
    await handler.playQueue([id, QueueId(libraryId)], 0);
    await handler.play();
    backend.stateC.add(BackendState.error);
    await pumpEventQueue();
    expect(lanFailed, [id]);
    expect(backend.loaded, ['/m/a.mp3']);
  });

  test('karaoke is never asked for a LAN entry', () async {
    final asked = <String>[];
    handler.karaokeSource = (t, _) async {
      asked.add(t.title);
      return null;
    };
    final id = online.registerLan(src('1'));
    await handler.playQueue([id], 0);
    expect(asked, isEmpty);
    expect(backend.loadedUris, hasLength(1));
  });

  test('the playing track is paused before the LAN load', () async {
    await handler.playQueue([QueueId(libraryId)], 0);
    await handler.play();
    backend.log.clear();
    final id = online.registerLan(src('1'));
    await handler.playQueue([id], 0);
    expect(backend.log.take(2), ['pause', 'loadUri']);
  });

  group('a dead LAN device', () {
    late int local2;
    setUp(() async {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/b.mp3', title: 'b', albumKey: 'k', format: 'mp3',
          sizeBytes: 1, mtimeMs: 1, addedAt: 1, durationMs: const Value(200000)));
      local2 = (await db.select(db.tracks).get()).firstWhere((t) => t.path == '/m/b.mp3').id;
    });

    Future<List<int>> lans(int n) async {
      final ids = [for (var i = 0; i < n; i++) online.registerLan(src('x$i'))];
      for (var i = 0; i < n; i++) {
        backend.failing.add(src('x$i').uri.toString());
      }
      return [for (final q in ids) q.value];
    }

    test('a local entry plays and the host is tried once', () async {
      final l = await lans(3);
      await handler.playQueue([QueueId(l[0]), QueueId(l[1]), QueueId(l[2]), QueueId(libraryId), QueueId(local2)], 0);
      expect(backend.loaded, ['/m/a.mp3']);
      expect(backend.failedUris, 1);
      expect(lanFailed, l);
    });

    test('same with shuffle on and duplicate local ids, repeat all', () async {
      final l = await lans(3);
      queue.shuffle = true;
      queue.repeat = PlayRepeat.all;
      await handler.playQueue([QueueId(libraryId), QueueId(l[0]), QueueId(libraryId), QueueId(l[1]), QueueId(l[2]), QueueId(libraryId)], 1);
      expect(backend.loaded, ['/m/a.mp3']);
      expect(backend.playing, isTrue);
      expect(backend.failedUris, 1);
    });

    test('an all-dead queue goes idle', () async {
      final l = await lans(3);
      await handler.playQueue([for (final i in l) QueueId(i)], 0);
      expect(backend.loaded, isEmpty);
      expect(handler.mediaItem.value, isNull);
      expect(backend.failedUris, 1);
    });

    test('manual Next from a failed entry kept paused moves on', () async {
      final l = await lans(2);
      await handler.playQueue([QueueId(libraryId), QueueId(l[0]), QueueId(l[1]), QueueId(local2)], 1);
      await handler.pause();
      await handler.skipToNext();
      expect(backend.loaded.last, '/m/b.mp3');
      expect(backend.failedUris, 1);
    });
  });
}
