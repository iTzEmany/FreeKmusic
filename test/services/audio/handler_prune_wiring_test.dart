import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

YtResult result(String id) => YtResult(id: id, title: 'T$id', channel: 'C', duration: const Duration(minutes: 3));

void main() {
  test('through the real handler wiring the registry keeps what is queued and drops the old unreferenced', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/a.mp3', title: 'a', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, durationMs: const Value(100000)));
    final lib = (await db.select(db.tracks).get()).single.id;
    var clock = DateTime(2026, 1, 1);
    final online = OnlineEntries(now: () => clock, maxEntries: 3, maxAge: const Duration(hours: 1), grace: const Duration(minutes: 1));
    final handler = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {}, online: online);
    addTearDown(handler.dispose);

    final queued = online.register(result('queued'));
    final stray = online.register(result('stray'));
    await handler.playQueue([QueueId(lib)], 0);
    handler.addToQueue(queued);
    clock = clock.add(const Duration(hours: 2));
    online.register(result('new'));

    expect(online[queued], isNotNull, reason: 'the queued entry is protected');
    expect(online[stray], isNull, reason: 'the old unreferenced entry is dropped');
  });
}
