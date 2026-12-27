import 'package:audio_service/audio_service.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/core/audio/queue_id.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';

/// A player that was already «playing»: it says so during the load, and nothing on play().
class _AlreadyPlaying extends FakeBackend {
  bool quiet = false;

  @override
  Future<void> loadUri(Uri uri, {Map<String, String> headers = const {}, Clip? clip}) async {
    await super.loadUri(uri, headers: headers, clip: clip);
    if (!quiet) return;
    stateC.add(BackendState.playing);
    await pumpEventQueue();
  }

  @override
  Future<void> play() async {
    if (!quiet) await super.play();
  }
}

void main() {
  late AppDatabase db;
  late _AlreadyPlaying backend;
  late CodecoreAudioHandler handler;
  late List<PlaybackFailure> failures;
  late List<int> ids;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    for (final n in ['a', 'b']) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/$n.mp3', title: n, albumKey: 'k', format: 'mp3',
          sizeBytes: 1, mtimeMs: 1, addedAt: 1, durationMs: const Value(200000)));
    }
    ids = [for (final t in await db.select(db.tracks).get()) t.id];
    backend = _AlreadyPlaying();
    failures = [];
    handler = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db),
        streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
        onError: failures.add, online: OnlineEntries());
  });
  tearDown(() async {
    await handler.dispose();
    await db.close();
  });

  Future<void> playAt(Duration at) async {
    await handler.playQueue([for (final i in ids) QueueId(i)], 0);
    await pumpEventQueue();
    backend.posC.add(at);
    await pumpEventQueue();
  }

  Future<void> breakPlayer() async {
    backend.stateC.add(BackendState.error);
    await pumpEventQueue();
  }

  test('a file that breaks is opened again where it was, then skipped if it breaks there again', () async {
    await playAt(const Duration(seconds: 40));
    await breakPlayer();
    expect(backend.loaded, ['/m/a.mp3', '/m/a.mp3']);
    expect(backend.seeks.last, const Duration(seconds: 40));
    expect(failures, isEmpty);
    await breakPlayer();
    expect(failures.single.reason, PlaybackFailureReason.unplayable);
    expect(backend.loaded.last, '/m/b.mp3');
  });

  test('a file deleted while playing is a missing file, and the next one plays', () async {
    await playAt(const Duration(seconds: 5));
    backend.failing.add('/m/a.mp3');
    await breakPlayer();
    expect(failures.single.reason, PlaybackFailureReason.fileMissing);
    expect(backend.loaded.last, '/m/b.mp3');
  });

  test('a later break elsewhere in the same file is opened again, not skipped', () async {
    await playAt(const Duration(seconds: 40));
    await breakPlayer();
    backend.posC.add(const Duration(seconds: 120));
    await pumpEventQueue();
    await breakPlayer();
    expect(failures, isEmpty);
    expect(backend.loaded, everyElement('/m/a.mp3'));
  });

  test('a paused file that breaks stays paused; an error after stop does nothing', () async {
    await playAt(const Duration(seconds: 40));
    await handler.pause();
    await pumpEventQueue();
    await breakPlayer();
    expect(handler.isPlaying, isFalse);
    expect(backend.playing, isFalse);
    await handler.stop();
    await pumpEventQueue();
    final loads = backend.loaded.length;
    await breakPlayer();
    expect(backend.loaded, hasLength(loads));
    expect(failures, isEmpty);
  });

  const station = RadioStation(id: 'r', name: 'Radio r', streamUrl: 'http://radio.test/r', faviconUrl: '');

  test('a radio that drops says it is connecting and will try again; idle while connecting is not shown', () async {
    await handler.playStations([station], 0);
    await pumpEventQueue();
    final seen = <AudioProcessingState>[];
    final sub = handler.playbackState.listen((s) => seen.add(s.processingState));
    await breakPlayer();
    expect(handler.radioLink.retryAt, isNotNull);
    expect(seen.last, AudioProcessingState.loading);
    backend.stateC.add(BackendState.idle);
    await pumpEventQueue();
    expect(seen.last, AudioProcessingState.loading);
    await sub.cancel();
  });

  test('a station loaded by a player already «playing» ends the «connecting» state', () async {
    backend.quiet = true;
    final links = <bool>[];
    final sub = handler.playbackState.listen((_) => links.add(handler.radioLink.connecting));
    await handler.playStations([station], 0);
    await pumpEventQueue();
    expect(links.last, isFalse);
    await sub.cancel();
  });
}
