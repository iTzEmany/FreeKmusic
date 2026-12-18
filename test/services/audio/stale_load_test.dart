import 'dart:async';
import 'dart:io';

import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';
import '../../support/fake_stream_preparer.dart';
import '../../support/temp_dir.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

/// A backend whose loads wait for a gate, so a newer load can start while an older one awaits.
class GatedBackend extends FakeBackend {
  final fileGates = <String, Completer<void>>{};
  final uriGates = <String, Completer<void>>{};

  @override
  Future<void> load(String filePath, {Clip? clip}) async {
    await fileGates[filePath]?.future;
    return super.load(filePath, clip: clip);
  }

  @override
  Future<void> loadUri(Uri uri, {Map<String, String> headers = const {}, Clip? clip}) async {
    await uriGates[uri.toString()]?.future;
    return super.loadUri(uri, headers: headers, clip: clip);
  }
}

void main() {
  late AppDatabase db;
  late GatedBackend backend;
  late OnlineEntries online;
  late FakeStreamPreparer preparer;
  late CodecoreAudioHandler handler;
  late Directory dir;
  late List<int> ids;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    backend = GatedBackend();
    dir = tempDir('stale_load_');
    for (final n in ['a', 'b']) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/$n.mp3', title: n, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, durationMs: const Value(100000)));
    }
    ids = (await db.select(db.tracks).get()).map((t) => t.id).toList();
    preparer = FakeStreamPreparer(StreamRowRepository(db), dir);
    online = OnlineEntries();
    handler = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {}, online: online, preparer: preparer);
  });
  tearDown(() async {
    await handler.dispose();
    await db.close();
  });

  test('a library load superseded while the backend loads never starts playback', () async {
    final gate = backend.fileGates['/m/a.mp3'] = Completer<void>();
    final stale = handler.playQueue([QueueId(ids[0])], 0);
    await pumpEventQueue();
    await handler.playQueue([QueueId(ids[1])], 0);
    await pumpEventQueue();
    gate.complete();
    await stale;
    await pumpEventQueue();
    expect(handler.currentTrack!.title, 'b');
    expect(handler.loadingStream, isFalse);
    expect(handler.queueIds, [QueueId(ids[1])]);
  });

  group('a stream load superseded', () {
    final uri = Uri.parse('https://rr1.googlevideo.com/first');
    late QueueId stream;

    setUp(() {
      preparer.urls['youtube:v1'] = (uri, const {});
      stream = online.register(YtResult(id: 'v1', title: 'Song', channel: 'C', duration: const Duration(minutes: 3)));
    });

    test('while its address opens: the file is not awaited nor bound', () async {
      final gate = backend.uriGates[uri.toString()] = Completer<void>();
      final stale = handler.playQueue([stream], 0);
      await pumpEventQueue();
      await handler.playQueue([QueueId(ids[0])], 0);
      gate.complete();
      await stale;
      await pumpEventQueue();
      expect(handler.currentTrack!.title, 'a');
      expect(preparer.asked, isEmpty, reason: 'no `ready` for a superseded address');
      expect(online[stream]!.trackId, isNull);
    });

    test('while it waits for the file after a refused address: it is neither loaded nor bound', () async {
      backend.failing.add(uri.toString());
      final gate = preparer.gates['youtube:v1'] = Completer<void>();
      final stale = handler.playQueue([stream], 0);
      await pumpEventQueue();
      await handler.playQueue([QueueId(ids[0])], 0);
      gate.complete();
      await stale;
      await pumpEventQueue();
      expect(handler.currentTrack!.title, 'a');
      expect(backend.loaded.where((p) => p.contains('youtube')), isEmpty);
      expect(online[stream]!.trackId, isNull);
      expect(handler.loadingStream, isFalse);
    });
  });
}
