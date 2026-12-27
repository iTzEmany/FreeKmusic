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
import 'package:codecore/services/audio/radio_interruptions.dart';
import 'package:codecore/core/audio/queue_id.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';

/// A player that was already «playing»: it says so during the load, and nothing on play().
class _AlreadyPlaying extends FakeBackend {
  bool quiet = false;

  /// The player breaks at the next seek: after the load returned, before it is over.
  bool breaksOnSeek = false;

  @override
  Future<void> seek(Duration position) async {
    await super.seek(position);
    if (!breaksOnSeek) return;
    breaksOnSeek = false;
    stateC.add(BackendState.error);
    await pumpEventQueue();
  }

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
    for (final n in ['a', 'b', 'c', 'd']) {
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

  /// The open track loads, plays and breaks twice at once: a dead audio output.
  Future<void> breakTwice() async {
    await breakPlayer();
    await breakPlayer();
  }

  test('an output that breaks after every load stops at three skips, it does not burn the queue', () async {
    handler.setShuffleAndRepeat(shuffle: false, repeat: PlayRepeat.all);
    await playAt(Duration.zero);
    for (var i = 0; i < 3; i++) {
      await breakTwice();
    }
    expect(handler.currentTrack, isNull);
    expect(backend.loaded, isNot(contains('/m/d.mp3')));
    expect(failures, hasLength(3));
  });

  test('a track that really plays starts the count of broken ones over', () async {
    handler.setShuffleAndRepeat(shuffle: false, repeat: PlayRepeat.all);
    await playAt(Duration.zero);
    await breakTwice();
    await breakTwice();
    for (var s = 1; s <= 12; s++) {
      backend.posC.add(Duration(seconds: s));
      await pumpEventQueue();
    }
    await breakTwice(); // 12 s further on: opened again, then skipped
    expect(handler.currentTrack, isNotNull);
  });

  Future<int> playEpisode() async {
    final id = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: 'https://voci.test/e.mp3', title: 'e', albumKey: 'p', format: 'mp3', kind: const Value(1),
        sizeBytes: 0, mtimeMs: 0, addedAt: 1, durationMs: const Value(3000000)));
    await handler.playQueue([QueueId(id), QueueId(ids.first)], 0);
    await pumpEventQueue();
    backend.posC.add(const Duration(seconds: 40));
    await pumpEventQueue();
    return id;
  }

  test('a paused episode that breaks stays, and play opens it again where it was', () async {
    final id = await playEpisode();
    await handler.pause();
    await pumpEventQueue();
    await breakPlayer();
    expect(handler.currentTrack?.id, id);
    expect(failures, isEmpty);
    expect(backend.playing, isFalse);
    await handler.play();
    await pumpEventQueue();
    expect(backend.loadedUris, hasLength(2));
    expect(backend.seeks.last, const Duration(seconds: 40));
    expect(backend.playing, isTrue);
  });

  test('a file paused by the system (headphones, a call) that breaks does not start again', () async {
    await playAt(const Duration(seconds: 40));
    backend.playing = false;
    backend.stateC.add(BackendState.paused); // not through the app's pause
    await pumpEventQueue();
    await breakPlayer();
    expect(backend.playing, isFalse);
    expect(backend.loaded, ['/m/a.mp3']);
  });

  test('an error that arrives while the load is still going is not lost', () async {
    await playAt(const Duration(seconds: 40));
    backend.breaksOnSeek = true;
    await breakPlayer(); // opened again, and it breaks at the seek back
    await pumpEventQueue(times: 100);
    expect(failures.single.reason, PlaybackFailureReason.unplayable);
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

  test('headphones out or another app while the radio waits to retry: it holds', () async {
    await handler.playStations([station], 0);
    await pumpEventQueue();
    await breakPlayer();
    await holdRadio(handler);
    await pumpEventQueue();
    expect(handler.radioLink.retryAt, isNull);
    expect(handler.playbackState.value.playing, isFalse);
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
