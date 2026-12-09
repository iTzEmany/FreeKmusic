import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/providers/queue_tracks.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_ytm.dart';

void main() {
  late AppDatabase db;
  late TrackRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackRepository(db);
  });
  tearDown(() => db.close());

  Future<int> track(String title) => db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/$title.mp3',
        title: title,
        albumKey: 'k',
        format: 'mp3',
        sizeBytes: 1,
        mtimeMs: 1,
        addedAt: 1,
      ));

  test('queueTracks keeps the queue order, mixes library and online ids and skips what resolves to nothing', () async {
    final a = await track('a');
    final b = await track('b');
    final online = OnlineEntries();
    final o = online.register(ytmSong('x', 'Online'));
    final ids = [QueueId(b), o, QueueId(9999), QueueId(a), const QueueId(-777)];
    final tracks = await queueTracks(ids, repo, online);
    expect([for (final t in tracks) t.title], ['b', 'Online', 'a']);
  });

  test('queueTracks without an online registry drops the online ids', () async {
    final a = await track('a');
    final tracks = await queueTracks([QueueId(a), const QueueId(-1)], repo, null);
    expect([for (final t in tracks) t.title], ['a']);
  });
}
