// Characterization of the cost of an offline skip with nothing playable
// (F-101): `_availableIndex` walks the whole queue and `_plainNextFile` reads
// the DB once per entry, so one skip used to cost about n reads.
// DOCUMENTED FLIP F-101 (phase 202, task 202.5): the walk now asks one batched
// predicate (`playableAmong`) per chunk of `PlayableFinder.walkChunk` entries,
// so the skip over 10 000 entries costs about n/200 reads (the old assertion
// was reads >= n/2). The threshold for 10 000 entries is written below: <= 100.

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/stream_key.dart' show streamPathOf;
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';
import '../../support/fake_stream_preparer.dart';
import '../../support/temp_dir.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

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
  Future<Map<String, int>> idsForPaths(List<String> paths) {
    reads++; // one batched read
    return super.idsForPaths(paths);
  }
}

class _CountingStreams extends StreamRowRepository {
  _CountingStreams(super.db, this.onRead);
  final void Function() onRead;
  @override
  Future<Track?> streamRow(String key) {
    onRead();
    return super.streamRow(key);
  }
}

void main() {
  test('F-101: an offline skip over 10 000 unplayable entries reads the DB in batches', () async {
    const n = 10000;
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final dir = tempDir('skip_offline');
    final repo = _CountingTracks(db);
    final streams = _CountingStreams(db, () => repo.reads++);
    final online = OnlineEntries();
    final preparer = FakeStreamPreparer(streams, dir)..isOnline = () async => false;
    final backend = FakeBackend();
    final failures = <PlaybackFailure>[];
    final h = CodecoreAudioHandler(backend, PlayQueue(), repo, streamRows: streams, trackWrites: TrackWriteRepository(db),
        onError: failures.add, online: online, preparer: preparer);
    addTearDown(h.dispose);
    // The «already downloaded?» lookup of every entry is one DB read (as in main).
    h.libraryIdOf = (r) async => (await streams.streamRow(r.indexKey))?.id;
    // The same lookup for a whole walk: one batched read (as main wires it).
    h.libraryIdsOf = (rs) async {
      final paths = [for (final r in rs) streamPathOf(r.indexKey)];
      final ids = await repo.idsForPaths(paths);
      return [for (final p in paths) ids[p]];
    };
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
    // ignore: avoid_print
    print('offline skip over $n: reads=${repo.reads} time=${sw.elapsedMilliseconds}ms');
    expect(repo.reads, lessThanOrEqualTo(100)); // was about n (10 000)
    expect(sw.elapsed, lessThan(const Duration(seconds: 60)));
  }, timeout: const Timeout(Duration(minutes: 3)));
}
