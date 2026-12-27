import 'dart:async';
import 'dart:io';
import '../../support/temp_dir.dart';

import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/just_audio_backend.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/stream/stream_preparer.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';

import '../../support/fake_backend.dart';
import '../../support/fake_stream_preparer.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

/// Waits for [done] (the file of a restart comes through real I/O, which a fixed
/// number of event turns does not cover), then lets the recovery end.
Future<void> until(bool Function() done) async {
  for (var i = 0; i < 500 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  await pumpEventQueue();
}

void main() {
  test('a refused stream is told by the status or by ExoPlayer\'s «Source error»', () {
    expect(streamLooksExpired(Exception('Response code: 403')), isTrue);
    expect(streamLooksExpired(Exception('status 410 Gone')), isTrue);
    expect(streamLooksExpired(PlayerException(0, 'Source error', null)), isTrue);
    expect(streamLooksExpired(PlayerException(1, 'Renderer error', null)), isFalse);
    expect(streamLooksExpired(Exception('boom')), isFalse);
  });

  group('an address that fails while playing (R-76)', () {
    final first = Uri.parse('https://rr1.googlevideo.com/first');
    final second = Uri.parse('https://rr2.googlevideo.com/second');
    const pos = Duration(seconds: 42);
    late AppDatabase db;
    late FakeBackend backend;
    late FakeStreamPreparer preparer;
    late OnlineEntries online;
    late CodecoreAudioHandler handler;
    late Directory dir;
    late List<PlaybackFailure> failures;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      backend = FakeBackend();
      failures = [];
      dir = tempDir();
      preparer = FakeStreamPreparer(StreamRowRepository(db), dir);
      online = OnlineEntries();
      handler = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
          onError: failures.add, online: online, preparer: preparer);
      preparer.urls['youtube:v1'] = (first, const {});
      final id = online.register(YtResult(
          id: 'v1', title: 'Song', channel: 'C', artists: const ['A'], album: 'B',
          duration: const Duration(minutes: 3)));
      await handler.playQueue([id], 0);
      backend.stateC.add(BackendState.playing);
      backend.posC.add(pos);
      await pumpEventQueue();
      expect(backend.loadedUris.single.uri, first);
    });
    tearDown(() async {
      await handler.dispose();
      await db.close();
    });

    void fail() => backend.stateC.add(BackendState.error);

    test('the file is there: it loads and goes on from the same place', () async {
      fail();
      await until(() => backend.loaded.isNotEmpty);
      expect(preparer.restarted, ['youtube:v1']);
      expect(backend.loaded.single, endsWith('youtube_v1.m4a'));
      expect(backend.seeks.last, pos);
      expect(backend.playing, isTrue);
      expect(failures, isEmpty);
    });

    test('a fresh address: loadUri and seek, no file', () async {
      preparer.restarts['youtube:v1'] = [StreamStart.url(second, const {})];
      fail();
      await pumpEventQueue();
      expect(backend.loadedUris.last.uri, second);
      expect(backend.loaded, isEmpty);
      expect(backend.seeks.last, pos);
    });

    test('the fresh address fails too: the file, from the same place', () async {
      preparer.restarts['youtube:v1'] = [StreamStart.url(second, const {})];
      backend.expiring.add(second.toString());
      fail();
      await until(() => backend.loaded.isNotEmpty);
      expect(backend.loaded.single, endsWith('youtube_v1.m4a'));
      expect(backend.seeks.last, pos);
      expect(failures, isEmpty);
    });

    test('a pause while it recovers: it ends paused', () async {
      final gate = preparer.gates['youtube:v1'] = Completer<void>();
      fail();
      await pumpEventQueue();
      await handler.pause();
      gate.complete();
      await until(() => backend.loaded.isNotEmpty);
      expect(backend.loaded.single, endsWith('youtube_v1.m4a'));
      expect(backend.playing, isFalse);
    });

    test('an offline restart tells the network is unavailable', () async {
      preparer.failing.add('youtube:v1');
      preparer.failure = const YtException(YtErrorKind.network, 'down');
      fail();
      await pumpEventQueue();
      expect(failures.first.reason, PlaybackFailureReason.networkUnavailable);
    });

    test('a skip during the recovery: the old address is not loaded over the new track', () async {
      final gate = preparer.restartGate = Completer<void>();
      preparer.restarts['youtube:v1'] = [StreamStart.url(second, const {})];
      fail();
      await pumpEventQueue();
      await handler.playQueue([online.register(YtResult(
          id: 'v2', title: 'Two', channel: 'C', artists: const ['A'], album: 'B',
          duration: const Duration(minutes: 3)))], 0);
      gate.complete();
      await pumpEventQueue();
      expect(backend.loadedUris.map((u) => u.uri), [first]);
    });

    test('an error during the restart does not start another one; nor does play', () async {
      final gate = preparer.restartGate = Completer<void>();
      fail();
      await pumpEventQueue();
      fail();
      await handler.play();
      await pumpEventQueue();
      expect(preparer.restarted, ['youtube:v1']);
      gate.complete();
      await until(() => backend.loaded.isNotEmpty);
      expect(preparer.restarted, ['youtube:v1']);
    });

    test('three errors in a row: two restarts, then the file', () async {
      preparer.restarts['youtube:v1'] = [StreamStart.url(second, const {}), StreamStart.url(second, const {})];
      for (final loads in [2, 3]) {
        fail();
        await until(() => backend.loadedUris.length == loads);
      }
      fail();
      await until(() => backend.loaded.isNotEmpty);
      expect(preparer.restarted.length, 2);
      expect(backend.loaded.single, endsWith('youtube_v1.m4a'));
    });

    test('paused: nothing happens until play', () async {
      await handler.pause();
      fail();
      await pumpEventQueue();
      expect(preparer.restarted, isEmpty);
      await handler.play();
      await until(() => backend.loaded.isNotEmpty);
      expect(preparer.restarted, ['youtube:v1']);
      expect(backend.loaded.single, endsWith('youtube_v1.m4a'));
      expect(backend.seeks.last, pos);
    });

    test('an episode whose stream fails for good keeps the last place reached', () async {
      final id = await db.into(db.tracks).insert(TracksCompanion.insert(
          path: 'stream:youtube:e1', title: 'Ep', albumKey: 'p', format: 'm4a', sizeBytes: 0, mtimeMs: 0,
          addedAt: 0, kind: const Value(1), durationMs: const Value(3600000)));
      preparer.urls['youtube:e1'] = (first, const {});
      await handler.playQueue([QueueId(id)], 0);
      backend.stateC.add(BackendState.playing);
      backend.posC.add(const Duration(minutes: 5));
      await pumpEventQueue();
      backend.posC.add(const Duration(minutes: 5, seconds: 10)); // too soon for the periodic save
      await pumpEventQueue();
      preparer.failing.add('youtube:e1');
      fail();
      await until(() => failures.isNotEmpty);
      expect((await TrackRepository(db).getById(id))!.resumePositionMs, 310000);
    });
  });
}
