import 'package:codecore/core/audio/queue_id.dart';
// Characterization of what CodecoreAudioHandler PUBLISHES to the system
// session: every `playbackState` and `mediaItem` emission, in order, in six
// scenarios (start, skip, URL error, end of queue, radio dropping, remote
// Jam). The sequences are text goldens in test/goldens/sequences/*.txt,
// compared line by line: a red run names the scenario and the first line that
// differs. A refactor of the handler must keep them identical.
//
// Regenerate (only for an intended change, then read the diff by hand):
//   UPDATE_GOLDENS=1 flutter test test/services/audio/publish_sequence_characterization_test.dart
//
// Line format: `ps <processingState> playing=<b> controls=<a,b> pos=<s>` and
// `mi <title> dur=<s>`; `updateTime` is left out (clock). The seed values of
// the two subjects are skipped.
import 'dart:async';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/audio/remote_transport.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';
import '../../support/fake_stream_preparer.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

final _update = Platform.environment['UPDATE_GOLDENS'] == '1';

class _Rec {
  _Rec(CodecoreAudioHandler h) {
    _subs
      ..add(h.playbackState.skip(1).listen((p) => lines.add(
          'ps ${p.processingState.name} playing=${p.playing} '
          'controls=${p.controls.map((c) => c.action.name).join(',')} '
          'pos=${p.updatePosition.inSeconds}')))
      ..add(h.mediaItem.skip(1).listen((m) => lines.add(
          'mi ${m?.title} dur=${m?.duration?.inSeconds}')));
  }
  final lines = <String>[];
  final _subs = <StreamSubscription<Object?>>[];
  Future<void> stop() async {
    for (final s in _subs) {
      await s.cancel();
    }
  }
}

class _Remote implements RemoteTransport {
  _Remote(this.status);
  @override
  RemoteStatus status;
  final c = StreamController<RemoteStatus>.broadcast();
  @override
  Stream<RemoteStatus> get changes => c.stream;
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> next() async {}
  @override
  Future<void> previous() async {}
  @override
  Future<void> seek(Duration position) async {}
}

void _golden(String name, List<String> lines) {
  final file = File('test/goldens/sequences/$name.txt');
  final text = '${lines.join('\n')}\n';
  if (_update) {
    file.writeAsStringSync(text);
    return;
  }
  expect(file.existsSync(), isTrue, reason: 'missing golden $name (UPDATE_GOLDENS=1)');
  final want = file.readAsLinesSync();
  for (var i = 0; i < lines.length || i < want.length; i++) {
    expect(i < lines.length ? lines[i] : '<end>', i < want.length ? want[i] : '<end>',
        reason: '$name line ${i + 1}');
  }
}

void main() {
  late AppDatabase db;
  late FakeBackend backend;
  late List<int> ids;
  late Directory dir;
  late List<PlaybackFailure> failures;

  CodecoreAudioHandler make({OnlineEntries? online, FakeStreamPreparer? preparer}) =>
      CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
          onError: failures.add, online: online, preparer: preparer);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    backend = FakeBackend();
    failures = [];
    dir = Directory.systemTemp.createTempSync('publish_seq');
    for (final n in ['a', 'b', 'c']) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/$n.mp3', title: n, albumKey: 'k', format: 'mp3',
          sizeBytes: 1, mtimeMs: 1, addedAt: 1, durationMs: const Value(200000)));
    }
    ids = (await db.select(db.tracks).get()).map((t) => t.id).toList();
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  test('start: a queue loads, plays, reports its position', () async {
    final h = make();
    final rec = _Rec(h);
    await h.playQueue([for (final i in ids) QueueId(i)], 0);
    backend.stateC.add(BackendState.playing);
    backend.durC.add(const Duration(seconds: 200));
    backend.posC.add(const Duration(seconds: 1));
    await pumpEventQueue();
    await rec.stop();
    await h.dispose();
    _golden('start', rec.lines);
  });

  test('skip: next, then previous', () async {
    final h = make();
    await h.playQueue([for (final i in ids) QueueId(i)], 0);
    backend.stateC.add(BackendState.playing);
    await pumpEventQueue();
    final rec = _Rec(h);
    await h.skipToNext();
    await pumpEventQueue();
    await h.skipToPrevious();
    await pumpEventQueue();
    await rec.stop();
    await h.dispose();
    _golden('skip', rec.lines);
  });

  test('url error: a streamed entry whose address fails, then the next track', () async {
    final online = OnlineEntries();
    final preparer = FakeStreamPreparer(StreamRowRepository(db), dir);
    final bad = Uri.parse('https://rr1.googlevideo.com/bad');
    preparer.urls['youtube:v1'] = (bad, const {});
    backend.failing.add(bad.toString());
    final vid = online.register(YtResult(
        id: 'v1', title: 'Song', channel: 'C', artists: const ['A'], album: 'B',
        duration: const Duration(minutes: 3)));
    final h = make(online: online, preparer: preparer);
    final rec = _Rec(h);
    await h.playQueue([vid, QueueId(ids[0])], 0);
    await pumpEventQueue();
    await rec.stop();
    final reasons = failures.map((f) => f.reason.name).toList();
    await h.dispose();
    _golden('url_error', [...rec.lines, 'failures ${reasons.join(',')}']);
  });

  test('end of queue: the last track completes', () async {
    final h = make();
    await h.playQueue([for (final i in ids) QueueId(i)], 2);
    backend.stateC.add(BackendState.playing);
    await pumpEventQueue();
    final rec = _Rec(h);
    backend.stateC.add(BackendState.completed);
    await pumpEventQueue();
    await rec.stop();
    await h.dispose();
    _golden('end_of_queue', rec.lines);
  });

  testWidgets('radio dropping: the stream closes, reconnects, then fails for good', (tester) async {
    final online = OnlineEntries();
    final h = make(online: online);
    final rec = _Rec(h);
    await h.playStations(
        [const RadioStation(id: 'a', name: 'Radio a', streamUrl: 'http://radio.test/a')], 0);
    backend.stateC.add(BackendState.completed); // the server closed it
    await tester.pump(const Duration(milliseconds: 2100)); // reconnect works
    backend.failing.add('http://radio.test/a');
    backend.stateC.add(BackendState.completed); // drops again, now nothing opens
    for (final ms in [2100, 5100, 15100]) {
      await tester.pump(Duration(milliseconds: ms));
    }
    // No dispose/cancel awaited: the fake clock of testWidgets would hang on them (like radio_playback_test).
    final reasons = failures.map((f) => f.reason.name).toList();
    _golden('radio_drop', [...rec.lines, 'failures ${reasons.join(',')}']);
  });

  test('remote Jam: attach, status changes, detach', () async {
    final h = make();
    await h.playQueue([for (final i in ids) QueueId(i)], 0);
    backend.stateC.add(BackendState.playing);
    await pumpEventQueue();
    final rec = _Rec(h);
    final remote = _Remote(const RemoteStatus(
        title: 'Jam song', artist: 'Band', duration: Duration(minutes: 3),
        position: Duration(seconds: 42), playing: true, canSkip: true));
    h.attachRemote(remote);
    remote.c.add(const RemoteStatus(
        title: 'Jam two', artist: 'Band', duration: Duration(minutes: 4),
        position: Duration.zero, playing: false, canSkip: false));
    await pumpEventQueue();
    remote.c.add(const RemoteStatus());
    await pumpEventQueue();
    h.attachRemote(null);
    await pumpEventQueue();
    await rec.stop();
    await h.dispose();
    _golden('remote_jam', rec.lines);
  });
}
