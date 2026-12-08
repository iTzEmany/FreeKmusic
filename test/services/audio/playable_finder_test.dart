import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/audio/karaoke_link.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/audio/playable_finder.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_stream_preparer.dart';
import '../../support/temp_dir.dart';

void main() {
  late AppDatabase db;
  late TrackRepository repo;
  late PlayQueue queue;
  late List<String?> failures;
  late FakeStreamPreparer preparer;
  late PlayableFinder finder;
  late List<int> ids;
  var offline = false;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackRepository(db);
    for (final n in ['a', 'b', 'c']) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/$n.mp3', title: n, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1));
    }
    ids = (await db.select(db.tracks).get()).map((t) => t.id).toList();
    queue = PlayQueue()..setItems(ids);
    failures = [];
    offline = false;
    preparer = FakeStreamPreparer(repo, tempDir('finder'))..isOnline = () async => !offline;
    finder = PlayableFinder(
      queue: queue,
      tracks: repo,
      current: () => null,
      online: () => null,
      preparer: () => preparer,
      libraryIdOf: () => null,
      libraryIdsOf: () => null,
      karaoke: KaraokeLink(),
      karaokeSource: () => null,
      videoGate: () => null,
      loadToken: () => 0,
      isQuiet: (_) => false,
      playWhenReady: () => true,
      stayStill: (_) {},
      goIdle: () async {},
      loadCurrent: ({required play}) async {},
      queueChanged: () {},
      onFailure: failures.add,
    );
  });
  tearDown(() => db.close());

  test('plainNextFile: a library track plays from its own file', () async {
    final f = await finder.plainNextFile(ids[1]);
    expect(f?.path, '/m/b.mp3');
    expect(await finder.plainNextFile(99999), isNull);
  });

  test('availableIndex walks both ways and stops at the ends without repeat', () async {
    expect(await finder.availableIndex(back: false), 1);
    expect(await finder.availableIndex(back: true), isNull);
    queue.repeat = PlayRepeat.all;
    expect(await finder.availableIndex(back: true), 2);
  });

  test('offlineSkipTarget: null online, the index offline', () async {
    expect(await finder.offlineSkipTarget(back: false), isNull);
    offline = true;
    expect(await finder.offlineSkipTarget(back: false), 1);
    expect(failures, isEmpty);
  });

  test('playableAmong: library rows play, unknown ids and radio do not; one rows read', () async {
    var rowReads = 0;
    final ok = await playableAmong(
      [...ids, 99999, 1 << 40],
      online: null,
      rowsOf: (c) {
        rowReads++;
        return repo.getByIds(c);
      },
      downloadedIds: (rs) async => [for (final _ in rs) null],
      hasFile: (_, _) async => false,
    );
    expect(ok, ids.toSet());
    expect(rowReads, 1);
  });
}
