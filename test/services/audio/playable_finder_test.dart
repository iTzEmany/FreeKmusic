import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/audio/karaoke_link.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/audio/playable_finder.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_stream_preparer.dart';
import '../../support/temp_dir.dart';

/// A repository that runs [onRead] at the start of every batched read.
class _HookRepo extends TrackRepository {
  _HookRepo(super.db);
  void Function()? onRead;
  @override
  Future<List<Track>> getByIds(List<int> ids) {
    onRead?.call();
    return super.getByIds(ids);
  }
}

/// An entries registry whose synthetic tracks can be hidden.
class _Entries extends OnlineEntries {
  bool hidden = false;
  @override
  Track? trackOf(QueueId id) => hidden ? null : super.trackOf(id);
}

void main() {
  late AppDatabase db;
  late _HookRepo repo;
  late PlayQueue queue;
  late List<String?> failures;
  late FakeStreamPreparer preparer;
  late PlayableFinder finder;
  late List<int> ids;
  var offline = false;

  PlayableFinder build({OnlineEntries? entries, Future<int?> Function(YtResult)? libraryIdOf, Future<List<int?>> Function(List<YtResult>)? libraryIdsOf}) {
    return PlayableFinder(
      queue: queue,
      tracks: repo,
      current: () => null,
      online: () => entries,
      preparer: () => preparer,
      libraryIdOf: () => libraryIdOf,
      libraryIdsOf: () => libraryIdsOf,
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
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = _HookRepo(db);
    for (final n in ['a', 'b', 'c']) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/$n.mp3', title: n, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1));
    }
    ids = (await db.select(db.tracks).get()).map((t) => t.id).toList();
    queue = PlayQueue()..setItems(ids);
    failures = [];
    offline = false;
    preparer = FakeStreamPreparer(StreamRowRepository(db), tempDir('finder'))..isOnline = () async => !offline;
    finder = build();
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

  /// A queue of [n] entries where only the ones at [playable] exist as library rows.
  Future<void> sparseQueue(int n, Set<int> playable) async {
    final real = [
      for (final i in playable) await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/s/$i.mp3', title: 's$i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1))
    ];
    var r = 0;
    queue.setItems([for (var i = 0; i < n; i++) playable.contains(i) ? real[r++] : 100000 + i]);
  }

  test('the walk finds a playable entry at every position of a chunk boundary, both ways', () async {
    for (final at in [199, 200, 201, 202]) {
      await sparseQueue(450, {at});
      expect(await finder.availableIndex(back: false), at, reason: 'forward, entry $at');
      await db.delete(db.tracks).go();
    }
    for (final k in [199, 200, 201, 202]) {
      await sparseQueue(450, {450 - k});
      queue.repeat = PlayRepeat.all;
      expect(await finder.availableIndex(back: true), 450 - k, reason: 'back, $k steps');
      queue.repeat = PlayRepeat.off;
      await db.delete(db.tracks).go();
    }
  });

  test('forward from the last entry with repeat off finds nothing; repeat one and all wrap', () async {
    queue.jumpTo(2);
    expect(await finder.availableIndex(back: false), isNull);
    queue.repeat = PlayRepeat.one;
    expect(await finder.availableIndex(back: false), 0);
    queue.repeat = PlayRepeat.all;
    expect(await finder.availableIndex(back: false), 0);
  });

  test('the walk never answers the current entry', () async {
    queue.setItems([ids[0], 99999]);
    queue.repeat = PlayRepeat.all;
    expect(await finder.availableIndex(back: false), isNull);
    expect(await finder.availableIndex(back: true), isNull);
  });

  test('a queue that changes during the scan gives no stale index', () async {
    repo.onRead = () {
      repo.onRead = null;
      queue.setItems([ids[0], 99998, 99999]);
    };
    expect(await finder.availableIndex(back: false), isNull);
  });

  test('jumpToAvailable does not jump or reload for a queue that changed meanwhile', () async {
    var loads = 0;
    final f = PlayableFinder(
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
      loadCurrent: ({required play}) async => loads++,
      queueChanged: () {},
      onFailure: failures.add,
    );
    repo.onRead = () {
      repo.onRead = null;
      queue.setItems([ids[0], 99998, 99999]);
    };
    expect(await f.jumpToAvailable(back: false, play: true, token: 0), isFalse);
    expect(loads, 0);
  });

  test('a download lookup that throws for one entry does not hide the others', () async {
    final out = await libraryIdsOfBatch(
      [for (final i in ['a', 'b', 'c']) YtResult(id: i, title: i, channel: 'C', duration: null)],
      pathOf: (r) async => r.id == 'b' ? throw StateError('index unreadable') : '/m/${r.id}.mp3',
      idsForPaths: (ps) async => {for (final p in ps) p: 7},
    );
    expect(out, [7, null, 7]);
  });

  test('without the batch lookup each entry asks the single one', () async {
    final entries = OnlineEntries();
    final a = entries.register(const YtResult(id: 'aaaaaaaaaaa', title: 'A', channel: 'C', duration: null));
    final b = entries.register(const YtResult(id: 'bbbbbbbbbbb', title: 'B', channel: 'C', duration: null));
    queue.setItems([ids[0], b.value, a.value]);
    final f = build(entries: entries, libraryIdOf: (r) async => r.id == 'aaaaaaaaaaa' ? ids[1] : null);
    expect(await f.availableIndex(back: false), 2);
  });

  group('playableAmong online entries', () {
    late _Entries entries;
    late int dl, cached, none;
    setUp(() {
      entries = _Entries();
      dl = entries.register(const YtResult(id: 'dl', title: 'D', channel: 'C', duration: null)).value;
      cached = entries.register(const YtResult(id: 'cached', title: 'C', channel: 'C', duration: null)).value;
      none = entries.register(const YtResult(id: 'none', title: 'N', channel: 'C', duration: null)).value;
    });

    Future<Set<int>> ask() => playableAmong(
          [dl, cached, none],
          online: entries,
          rowsOf: repo.getByIds,
          downloadedIds: (rs) async => [for (final r in rs) r.id == 'dl' ? 7 : null],
          hasFile: (key, _) async => key.endsWith('cached'),
        );

    test('a download or a cached file plays, a missing one does not', () async {
      expect(await ask(), {dl, cached});
    });

    test('an entry whose synthetic track is gone is not playable, even with a cached file', () async {
      entries.hidden = true;
      expect(await ask(), {dl});
    });
  });

  test('playableAmong: a streamed library row plays when its key has a file', () async {
    final tid = await StreamRowRepository(db).ensureStreamRow(const YtResult(id: 'ccccccccccc', title: 'C', channel: 'C', duration: null));
    Future<Set<int>> ask(bool has) => playableAmong([tid], online: null, rowsOf: repo.getByIds, downloadedIds: (rs) async => [], hasFile: (_, _) async => has);
    expect(await ask(true), {tid});
    expect(await ask(false), isEmpty);
  });
}
