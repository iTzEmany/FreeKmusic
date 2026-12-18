import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_kinds.dart' show kStreamKind;
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/core/audio/audio_prefs.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/audio/track_clip.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';
import '../../support/fake_stream_preparer.dart';
import '../../support/temp_dir.dart';

const _clip = Clip(startMs: 35000, endMs: 230000);

void main() {
  late AppDatabase db;
  late TrackRepository repo;
  late FakeBackend backend;
  late FakeStreamPreparer preparer;
  late CodecoreAudioHandler handler;

  Future<int> insert(String name,
      {int ms = 280000, int? start, int? end, int? resume, int kind = 0, String? path}) async {
    final id = await db.into(db.tracks).insert(TracksCompanion.insert(
          path: path ?? '/m/$name.mp3',
          title: name,
          albumKey: 'k',
          format: 'mp3',
          sizeBytes: 1,
          mtimeMs: 1,
          addedAt: 1,
          kind: Value(kind),
          saved: Value(kind == kStreamKind),
          durationMs: Value(ms),
          trimStartMs: Value(start),
          trimEndMs: Value(end),
          resumePositionMs: Value(resume),
        ));
    return id;
  }

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackRepository(db);
    backend = FakeBackend();
    preparer = FakeStreamPreparer(StreamRowRepository(db), tempDir());
    handler = CodecoreAudioHandler(backend, PlayQueue(), repo,
        streamRows: StreamRowRepository(db),
        trackWrites: TrackWriteRepository(db),
        online: OnlineEntries(),
        preparer: preparer,
        onError: (_) {});
  });
  tearDown(() async {
    await handler.dispose();
    await db.close();
  });

  Future<void> play(List<int> ids, [int at = 0]) async {
    await handler.playQueue([for (final i in ids) QueueId(i)], at);
    await pumpEventQueue();
  }

  test('a whole track loads without a clip, a trimmed one with its bounds', () async {
    final a = await insert('a');
    final b = await insert('b', start: 35000, end: 230000);
    await play([a, b]);
    expect(backend.loadClips, [null]);
    await handler.skipToNext();
    expect(backend.loadClips, [null, _clip]);
  });

  test('a trimmed track shows the length of the part that plays', () async {
    final a = await insert('a', start: 35000, end: 230000);
    await play([a]);
    expect(handler.mediaItem.value?.duration, const Duration(seconds: 195));
  });

  test('a trimmed next track is handed to the gapless window with its clip', () async {
    final a = await insert('a');
    final b = await insert('b', start: 35000, end: 230000);
    await handler.playQueue([QueueId(a), QueueId(b)], 0);
    await handler.setTransition(TransitionMode.gapless);
    await pumpEventQueue();
    expect(backend.nextClip, _clip);
  });

  test('a saved place is absolute: it comes back as a position of the part that plays', () async {
    // 40 min file, trimmed from 0:35; saved at 10:00 -> starts 5 s earlier, 9:20 into the played part
    final a = await insert('a', ms: 2400000, start: 35000, resume: 600000);
    await play([a]);
    expect(backend.seeks.last, const Duration(minutes: 9, seconds: 20));
  });

  test('a saved place before the new start restarts the played part', () async {
    final a = await insert('a', ms: 2400000, start: 600000, resume: 300000);
    await play([a]);
    expect(backend.seeks, isEmpty);
  });

  test('the place saved while playing is absolute (player position + start)', () async {
    final a = await insert('a', ms: 2400000, start: 35000, end: 2300000);
    await play([a]);
    backend.stateC.add(BackendState.playing);
    backend.posC.add(const Duration(minutes: 10));
    await pumpEventQueue();
    expect((await repo.getById(a))!.resumePositionMs, 635000);
  });

  test('a seek to the end of a trimmed track goes to the next track', () async {
    final a = await insert('a', start: 35000, end: 230000);
    final b = await insert('b');
    await play([a, b]);
    await handler.seek(const Duration(seconds: 195));
    await pumpEventQueue();
    expect(handler.currentTrack?.id, b);
    expect(backend.seeks, isEmpty);
  });

  test('a seek inside the part that plays is passed on as it is', () async {
    final a = await insert('a', start: 35000, end: 230000);
    await play([a]);
    await handler.seek(const Duration(seconds: 60));
    expect(backend.seeks.single, const Duration(seconds: 60));
  });

  test('«Ascolta intero» plays the whole file once, then the trim is back', () async {
    final a = await insert('a', start: 35000, end: 230000);
    final b = await insert('b');
    await play([a, b]);
    await handler.skipToQueueItemFull(0);
    await pumpEventQueue();
    expect(backend.loadClips, [_clip, null]);
    expect(handler.mediaItem.value?.duration, const Duration(seconds: 280));
    await handler.skipToQueueItem(1);
    await handler.skipToQueueItem(0);
    await pumpEventQueue();
    expect(backend.loadClips.last, _clip);
  });

  test('a streamed track plays its trim from the address and from the cached file', () async {
    final s = await insert('s', kind: kStreamKind, path: 'stream:youtube:v1', start: 35000, end: 230000);
    preparer.urls['youtube:v1'] = (Uri.parse('https://x/v1'), {});
    await play([s]);
    expect(backend.loadUriClips, [_clip]);
    // no address: the cached file, same clip
    await handler.skipToQueueItem(0);
    preparer.urls.clear();
    await handler.skipToQueueItem(0);
    await pumpEventQueue();
    expect(backend.loadClips.last, _clip);
  });

  test('clip helpers', () {
    expect(inClip(const Duration(seconds: 10), _clip, 280000), Duration.zero);
    expect(inClip(const Duration(seconds: 40), _clip, 280000), const Duration(seconds: 5));
    expect(inClip(const Duration(seconds: 231), _clip, 280000), Duration.zero);
    expect(clipLengthMs(const Clip(startMs: 1000), 5000), 4000);
  });
}
