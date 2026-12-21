import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';
import '../../support/fake_stream_preparer.dart';
import '../../support/temp_dir.dart';

// 247.10: while the user wants to listen and the next stream loads, the
// published state stays `playing` (the service keeps foreground + WakeLock).
void main() {
  late AppDatabase db;
  late FakeBackend backend;
  late OnlineEntries online;
  late FakeStreamPreparer preparer;
  late CodecoreAudioHandler handler;
  late Directory dir;
  late List<bool> playingSeen;
  late StreamSubscription<PlaybackState> sub;

  YtResult result(String id) => YtResult(id: id, title: 'S$id', channel: 'C', duration: const Duration(minutes: 3));
  PlaybackState state() => handler.playbackState.value;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    backend = FakeBackend();
    dir = tempDir('publisher_');
    preparer = FakeStreamPreparer(StreamRowRepository(db), dir);
    online = OnlineEntries();
    handler = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db),
        streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {}, online: online, preparer: preparer);
    playingSeen = [];
    sub = handler.playbackState.listen((s) { playingSeen.add(s.playing); });
  });
  tearDown(() async {
    await sub.cancel();
    await handler.dispose();
    await db.close();
  });

  test('a stream still loading publishes playing:true, then stays true once it plays', () async {
    final a = online.register(result('a')), b = online.register(result('b'));
    await handler.playQueue([a, b], 0);
    await pumpEventQueue();
    expect(state().playing, isTrue);
    final gate = preparer.gates['youtube:b'] = Completer<void>();
    playingSeen.clear();
    final next = handler.skipToNext();
    await pumpEventQueue();
    expect(handler.loadingStream, isTrue);
    expect(state().playing, isTrue);
    expect(state().processingState, anyOf(AudioProcessingState.loading, AudioProcessingState.buffering));
    gate.complete();
    await next;
    await pumpEventQueue();
    expect(state().playing, isTrue);
    expect(playingSeen, isNot(contains(false)), reason: 'never leaves the foreground between two streams');
  });

  test('pause during the load publishes false', () async {
    final a = online.register(result('a'));
    preparer.gates['youtube:a'] = Completer<void>();
    unawaited(handler.playQueue([a], 0));
    await pumpEventQueue();
    expect(state().playing, isTrue);
    await handler.pause();
    await pumpEventQueue();
    expect(state().playing, isFalse);
  });

  test('a final load error publishes false', () async {
    final a = online.register(result('a'));
    preparer.failing.add('youtube:a');
    await handler.playQueue([a], 0);
    await pumpEventQueue();
    expect(handler.loadingStream, isFalse);
    expect(state().playing, isFalse);
  });

  test('offline with nothing playable publishes false', () async {
    preparer.isOnline = () async => false;
    final q = [online.register(result('1')), online.register(result('2'))];
    await handler.playQueue(q, 0);
    await pumpEventQueue();
    expect(state().playing, isFalse);
  });

  test('end of the queue publishes false', () async {
    final a = online.register(result('a'));
    await handler.playQueue([a], 0);
    await pumpEventQueue();
    backend.stateC.add(BackendState.completed);
    await pumpEventQueue();
    expect(state().playing, isFalse);
  });
}
