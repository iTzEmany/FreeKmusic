// Characterization of the cost of an offline skip with nothing playable
// (F-101): `_availableIndex` walks the whole queue and `_plainNextFile` reads
// the DB once per entry, so one skip costs about n reads. Today the count is
// pinned loosely (>= n/2, <= 3n) and the time with a very wide threshold.
// CHAR-DEFECT F-101: flips on purpose in phase 202 (task 202.5, one batched read).
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/online/youtube_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';
import '../../support/fake_stream_preparer.dart';

/// Counts the DB reads the handler asks of the repository.
class _CountingTracks extends TrackRepository {
  _CountingTracks(super.db);
  int reads = 0;
  @override
  Future<Track?> getById(int id) {
    reads++;
    return super.getById(id);
  }

  @override
  Future<Track?> streamRow(String key) {
    reads++;
    return super.streamRow(key);
  }
}

void main() {
  test('CHAR-DEFECT F-101: an offline skip over 10 000 unplayable entries reads the DB per entry', () async {
    // CHAR-DEFECT F-101: flips on purpose in phase 202 (task 202.5)
    const n = 10000;
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final dir = Directory.systemTemp.createTempSync('skip_offline');
    addTearDown(() => dir.deleteSync(recursive: true));
    final repo = _CountingTracks(db);
    final online = OnlineEntries();
    final preparer = FakeStreamPreparer(repo, dir)..isOnline = () async => false;
    final backend = FakeBackend();
    final failures = <PlaybackFailure>[];
    final h = CodecoreAudioHandler(backend, PlayQueue(), repo,
        onError: failures.add, online: online, preparer: preparer);
    addTearDown(h.dispose);
    // The «already downloaded?» lookup of every entry is one DB read (as in main).
    h.libraryIdOf = (r) async => (await repo.streamRow(r.indexKey))?.id;
    // Online entries with nothing in the cache: none of them can play offline.
    final queue = [
      for (var i = 0; i < n; i++)
        online.register(YtResult(
            id: 'v$i', title: 'S$i', channel: 'C', artists: const ['A'], album: 'B',
            duration: const Duration(minutes: 3))),
    ];
    await h.restore(queue, 0, Duration.zero);
    repo.reads = 0;
    failures.clear();
    final sw = Stopwatch()..start();
    await h.skipToNext();
    sw.stop();
    // Nothing can play: one network failure is told, the queue stays put.
    expect(failures.map((f) => f.reason), [PlaybackFailureReason.networkUnavailable]);
    // Today: the walk is awaited entry by entry; record it loosely.
    // ignore: avoid_print
    print('offline skip over $n: reads=${repo.reads} time=${sw.elapsedMilliseconds}ms');
    expect(repo.reads, greaterThanOrEqualTo(n ~/ 2)); // about one read per entry
    expect(repo.reads, lessThanOrEqualTo(3 * n));
    expect(sw.elapsed, lessThan(const Duration(seconds: 60)));
  }, timeout: const Timeout(Duration(minutes: 3)));
}
