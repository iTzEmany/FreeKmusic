import 'dart:io';
import 'dart:math';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/online/download_index.dart';
import 'package:codecore/services/online/youtube_service.dart';
import 'package:codecore/services/shuffle_plus/seed_index.dart';
import 'package:codecore/services/shuffle_plus/seed_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

Track track(int id, String title,
        {String artist = 'Pink Floyd', String? genre, int ms = 335000, bool missing = false}) =>
    Track(hiddenByFolder: false, saved: false, coverSource: 0, 
      id: id,
      path: '/m/$id.mp3',
      title: title,
      artist: artist,
      genre: genre,
      albumKey: 'k',
      durationMs: ms,
      format: 'mp3',
      sizeBytes: 1,
      mtimeMs: 1,
      hasCover: false,
      isFavorite: false,
      enrichStatus: 0,
      userEdited: false,
      missing: missing,
      ignored: false,
      kind: 0,
      addedAt: 1,
      playCount: 0,
    );

YtResult song(String id, String title, String artist, int seconds) => YtResult(
      id: id,
      title: title,
      channel: artist,
      duration: Duration(seconds: seconds),
      artists: [artist],
      album: 'Album',
    );

void main() {
  late Directory dir;
  late DownloadIndex downloads;
  late DateTime now;
  late SeedIndex index;
  late List<String> queries;
  late List<YtResult> answer;

  SeedResolver make() => SeedResolver(
        downloads: downloads,
        index: index,
        searchSongs: (q) async {
          queries.add(q);
          return answer;
        },
      );

  setUp(() {
    dir = Directory.systemTemp.createTempSync('seed_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    downloads = DownloadIndex(File(p.join(dir.path, 'downloads.json')));
    now = DateTime.utc(2026, 1, 1);
    index = SeedIndex(
      file: () async => File(p.join(dir.path, 'seed_ids.json')),
      now: () => now,
      writeDelay: Duration.zero,
    );
    addTearDown(() => index.dispose());
    queries = [];
    answer = [song('o7MlC_Qrmmc', 'Mother', 'Pink Floyd', 335)];
  });

  test('a downloaded song gives its id with no search', () async {
    await downloads.add('dlId', '/m/1.mp3');
    expect(await make().resolve(track(1, 'Mother')), 'dlId');
    expect(queries, isEmpty);
  });

  test('a searched song is asked once: the second time comes from the index', () async {
    final r = make();
    expect(await r.resolve(track(1, 'Mother')), 'o7MlC_Qrmmc');
    expect(await r.resolve(track(2, 'Mother (2011 Remaster)')), 'o7MlC_Qrmmc');
    expect(queries, ['Pink Floyd Mother']);
    await index.flush();
    final reread = SeedIndex(file: () async => File(p.join(dir.path, 'seed_ids.json')));
    expect((await reread.get(SeedIndex.keyOf('Mother', 'Pink Floyd')))?.id, 'o7MlC_Qrmmc');
  });

  test('clearing the index forgets every id, in memory and on disk', () async {
    await index.put('k', 'abc');
    await index.clear();
    expect(await index.get('k'), isNull);
    final reread = SeedIndex(file: () async => File(p.join(dir.path, 'seed_ids.json')));
    expect(await reread.get('k'), isNull);
  });

  test('«not found» is remembered and tried again after 30 days', () async {
    answer = const [];
    final r = make();
    expect(await r.resolve(track(1, 'Mother')), isNull);
    expect(await r.resolve(track(1, 'Mother')), isNull);
    expect(queries, hasLength(1));
    now = now.add(const Duration(days: 29));
    await r.resolve(track(1, 'Mother'));
    expect(queries, hasLength(1));
    now = now.add(const Duration(days: 2));
    answer = [song('x1', 'Mother', 'Pink Floyd', 335)];
    expect(await r.resolve(track(1, 'Mother')), 'x1');
    expect(queries, hasLength(2));
  });

  test('a candidate that needs review is not used', () async {
    // Right title and artist, but 20 s off: a score between review and sure.
    answer = [song('maybe', 'Mother', 'Pink Floyd', 355)];
    expect(await make().resolve(track(1, 'Mother')), isNull);
  });

  test('searchOnly skips the download id', () async {
    await downloads.add('clipId', '/m/1.mp3');
    expect(await make().resolve(track(1, 'Mother'), searchOnly: true), 'o7MlC_Qrmmc');
  });

  group('chooseSeeds', () {
    test('a prevailing genre (40 % or more) restricts the seeds to it', () {
      final source = [
        for (var i = 1; i <= 5; i++) track(i, 'Rock $i', genre: 'Rock'),
        for (var i = 6; i <= 10; i++) track(i, 'Other $i', genre: 'Jazz $i'),
      ];
      for (var seed = 0; seed < 10; seed++) {
        final seeds = chooseSeeds(source, random: Random(seed));
        expect(seeds, hasLength(3));
        expect(seeds.every((t) => t.genre == 'Rock'), isTrue);
      }
    });

    test('mixed genres use every song; missing files never serve', () {
      final source = [
        for (var i = 1; i <= 8; i++) track(i, 'T$i', genre: 'G$i'),
        track(9, 'Gone', missing: true),
      ];
      final seen = <int>{};
      for (var seed = 0; seed < 40; seed++) {
        seen.addAll(chooseSeeds(source, random: Random(seed)).map((t) => t.id));
      }
      expect(seen, containsAll([1, 2, 3, 4, 5, 6, 7, 8]));
      expect(seen, isNot(contains(9)));
    });

    test('fewer songs than the count: all of them; none: nothing', () {
      expect(chooseSeeds([track(1, 'A'), track(2, 'B')]), hasLength(2));
      final shadow = track(3, 'S').copyWith(kind: 2);
      expect(chooseSeeds([shadow]), isEmpty);
      expect(chooseSeeds([shadow.copyWith(saved: true)]), hasLength(1));
      expect(chooseSeeds(const []), isEmpty);
    });
  });

  group('chooseMixedSeeds and sourceOnline', () {
    YtResult v(String id) => song(id, 'T$id', 'A', 200);

    test('no online songs: the library seeds; all-online: up to 3; fewer than 3: all of them', () {
      expect(chooseMixedSeeds([track(1, 'A'), track(2, 'B')], const []).map((s) => s.source?.id), unorderedEquals([1, 2]));
      final all = chooseMixedSeeds(const [], [for (var i = 0; i < 6; i++) v('v$i')]);
      expect(all, hasLength(3));
      expect(all.every((s) => s.source == null), isTrue);
      expect(chooseMixedSeeds(const [], [v('a'), v('b')]), hasLength(2));
      expect(chooseMixedSeeds(const [], const []), isEmpty);
    });

    test('mixed: library and online seeds both appear, 3 at most', () {
      final lib = [for (var i = 1; i <= 5; i++) track(i, 'T$i', genre: 'G$i')];
      final seen = <bool>{};
      for (var s = 0; s < 40; s++) {
        final seeds = chooseMixedSeeds(lib, [for (var i = 0; i < 5; i++) v('v$i')], random: Random(s));
        expect(seeds, hasLength(3));
        seen.addAll(seeds.map((x) => x.source != null));
      }
      expect(seen, {true, false});
    });

    test('the same video listed twice gives one seed', () {
      for (var s = 0; s < 20; s++) {
        final seeds = chooseMixedSeeds(const [], [v('x'), v('x'), v('x')], random: Random(s));
        expect(seeds, hasLength(1));
      }
    });

    test('sourceOnline leaves out Shuffle+ suggestions', () {
      final online = OnlineEntries();
      final own = online.register(v('own'));
      final sug = online.register(v('sug'), seedTitle: 'S', suggested: true);
      expect(sourceOnline([own, sug, 7], online).map((r) => r.id), ['own']);
    });
  });
}
