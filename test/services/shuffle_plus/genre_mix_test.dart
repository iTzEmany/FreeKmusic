import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../support/suggestion_gate_fake.dart';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/online/catalog/ytm_radio_parser.dart';
import 'package:codecore/services/shuffle_plus/genre_mix.dart';
import 'package:codecore/services/shuffle_plus/radio_gate.dart';
import 'package:codecore/services/shuffle_plus/seed_index.dart';
import 'package:codecore/services/shuffle_plus/seed_resolver.dart';
import 'package:codecore/services/shuffle_plus/suggestion_log.dart';
import 'package:codecore/services/shuffle_plus/suggestion_pool.dart' show SuggestionCandidate;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import '../../support/temp_dir.dart';
import '../../support/wait_until.dart';

Track track(int id) => Track(hiddenByFolder: false, excludeFromStats: false, saved: false, 
  coverSource: 0,
  id: id,
  path: '/m/$id.mp3',
  title: 'Song $id',
  artist: 'Band $id',
  genre: 'Rock',
  albumKey: 'k',
  durationMs: 200000,
  format: 'mp3',
  sizeBytes: 1,
  mtimeMs: 1,
  hasCover: false,
  isFavorite: false,
  enrichStatus: 0,
  userEdited: false,
  missing: false,
  ignored: false,
  kind: 0,
  addedAt: 1,
  playCount: 0,
);

YtResult song(String id, String artist) => YtResult(
  id: id,
  title: 'Title $id',
  channel: artist,
  duration: const Duration(seconds: 200),
  artists: [artist],
  album: 'Album',
);

/// A radio page: the seed, then ten songs by ten different artists.
RadioPage page(String seed) => RadioPage([
  RadioItem(song(seed, 'Seed'), RadioKind.song, isSeed: true),
  for (var i = 0; i < 10; i++)
    RadioItem(song('$seed-r$i', 'Artist $seed $i'), RadioKind.song),
]);

/// A gate that counts the radio requests announced to it.
class _CountingGate extends RadioGate {
  _CountingGate(DateTime Function() now) : super(now: now);

  int count = 0;

  @override
  void asked() {
    count++;
    super.asked();
  }
}

void main() {
  late Directory dir;
  late SeedResolver resolver;
  late SuggestionLog log;
  late List<String> asked;
  late List<String?> continuations;
  var searches = 0;
  GenreMixOff? off;
  var radioFails = false;
  var rateLimited = false;
  var cancelled = false;
  var allInLibrary = false;
  RadioPage Function(String id, String? continuation)? pages;
  var inLibrary = <String>{};
  List<YtResult> Function(String query)? search;
  // A clock that jumps 2 minutes at every reading: the gap never holds a test back.
  var tick = DateTime(2026, 11, 4);
  late RadioGate gate;

  setUp(() async {
    dir = tempDir('genre_mix');
    // One file write + load: 40 awaited add() calls were 80 atomic file writes per test (slow under load).
    final indexFile = File(p.join(dir.path, 'downloads.json'));
    indexFile.writeAsStringSync(jsonEncode({for (var i = 1; i <= 40; i++) downloadIndexKey(MediaSource.youtube, 'dl$i'): '/m/$i.mp3'}));
    final downloads = DownloadIndex(indexFile);
    await downloads.load();
    searches = 0;
    resolver = SeedResolver(
      downloads: downloads,
      index: SeedIndex(file: () async => File(p.join(dir.path, 'seeds.json'))),
      searchSongs: (q) async {
        searches++;
        return search?.call(q) ?? const [];
      },
    );
    log = SuggestionLog(
      file: () async => File(p.join(dir.path, 'suggestions.json')),
      writeDelay: const Duration(days: 1),
    );
    asked = [];
    continuations = [];
    off = null;
    radioFails = false;
    rateLimited = false;
    cancelled = false;
    allInLibrary = false;
    pages = null;
    inLibrary = {};
    search = null;
    gate = RadioGate(now: () => tick = tick.add(const Duration(minutes: 2)));
  });

  Future<List<GenreMixState>> run(int tracks, {int from = 1, bool Function(SuggestionCandidate c)? accept}) => genreMix(
    tracks: [for (var i = from; i < from + tracks; i++) track(i)],
    offReason: () async => off,
    resolver: resolver,
    radioPage: (id, {continuation}) async {
      asked.add(id);
      continuations.add(continuation);
      if (rateLimited) throw const YtException(YtErrorKind.rateLimited);
      if (radioFails) throw const YtException(YtErrorKind.network);
      return pages?.call(id, continuation) ?? page(id);
    },
    log: log,
    filter: testGate(),
    gate: gate,
    loadInLibrary: () async =>
        (r) => allInLibrary || inLibrary.contains(r.id),
    cancelled: () => cancelled,
    accept: accept,
  ).toList();

  test('one slot for every 2 library songs: 3 incoming first, then each one as it is found', () async {
    final states = await run(6);
    expect(states.first.incoming, 3);
    expect(states.first.suggested, isEmpty);
    expect([for (final s in states) s.suggested.length], [0, 1, 2, 3, 3]);
    expect([for (final s in states) s.incoming], [3, 2, 1, 0, 0]);
    expect(states.last.suggested.map((s) => s.result.id).toSet(), hasLength(3));
  });

  test('accept refuses rows before they count; without it nothing changes', () async {
    final states = await run(6, accept: (c) => RegExp(r'r[0-4]$').hasMatch(c.result.id));
    expect(states.last.suggested, hasLength(3));
    expect(states.last.suggested.every((s) => RegExp(r'r[0-4]$').hasMatch(s.result.id)), isTrue);
    final none = await run(6, accept: (_) => false);
    expect(none.last.suggested, isEmpty);
  });

  test('seeds are songs of the genre, found without a search', () async {
    await run(6);
    expect(asked, isNotEmpty);
    expect(asked.every((id) => RegExp(r'^dl[1-6]$').hasMatch(id)), isTrue);
    expect(searches, 0);
  });

  test('at most genreMixMax suggestions however long the genre', () async {
    final states = await run(40);
    expect(states.first.incoming, 9);
    expect(states.last.suggested, hasLength(9));
  });

  test('songs already in the library are not suggested', () async {
    inLibrary = {
      for (final id in ['dl1', 'dl2', 'dl3', 'dl4', 'dl5', 'dl6'])
        for (var i = 0; i < 10; i++) '$id-r$i',
    };
    final states = await run(6);
    expect(
      states.last.suggested.where((s) => inLibrary.contains(s.result.id)),
      isEmpty,
    );
  });

  test(
    'a metered network, a Jam or no tool: the reason and no request',
    () async {
      for (final reason in GenreMixOff.values) {
        off = reason;
        final states = await run(6);
        expect(states, hasLength(1));
        expect(states.single.off, reason);
        expect(states.single.suggested, isEmpty);
        expect(states.single.incoming, 0);
      }
      expect(asked, isEmpty);
    },
  );

  test('nobody watching: no request until someone does, then it goes on', () async {
    Completer<void>? away = Completer<void>();
    final states = <GenreMixState>[];
    final done = genreMix(
      tracks: [for (var i = 1; i <= 6; i++) track(i)],
      offReason: () async => null,
      resolver: resolver,
      radioPage: (id, {continuation}) async {
        asked.add(id);
        return page(id);
      },
      log: log,
      filter: testGate(),
      gate: gate,
      loadInLibrary: () async => (r) => false,
      unwatched: () => away?.future,
    ).forEach(states.add);
    await waitUntil(() => states.isNotEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 50)); // negative wait
    expect(asked, isEmpty);
    expect(states, hasLength(1));
    away.complete();
    away = null;
    await done;
    expect(asked, isNotEmpty);
    expect(states.last.suggested, hasLength(3));
  });

  test('a radio that fails ends with nothing incoming and a stop reason', () async {
    radioFails = true;
    final states = await run(6);
    expect(states.last.incoming, 0);
    expect(states.last.suggested, isEmpty);
    expect(states.last.off, GenreMixOff.offline, reason: 'failed, not «nothing found»');
  });

  test('an offReason that throws ends in a stop state, not in silence', () async {
    final states = await genreMix(
      tracks: [for (var i = 1; i <= 6; i++) track(i)],
      offReason: () async => throw StateError('probe'),
      resolver: resolver,
      radioPage: (id, {continuation}) async => page(id),
      log: log,
      filter: testGate(),
      gate: gate,
      loadInLibrary: () async => (r) => false,
    ).toList();
    expect(states.single.off, GenreMixOff.offline);
  });

  test('fewer than 2 library songs: no slot at all', () async {
    final only = (await run(1)).single;
    expect((only.incoming, only.suggested.length, only.off), (0, 0, null));
  });

  test('a rate limit keeps what was found and says why', () async {
    rateLimited = true;
    final states = await run(6);
    expect(states.last.off, GenreMixOff.rateLimited);
    expect(states.last.incoming, 0);
    expect(asked, hasLength(1), reason: 'no request after the 429');
  });

  test('a suggestion keeps the title of the song it came from', () async {
    final states = await run(6);
    final last = states.last;
    expect(
      last.suggested.every(
        (s) => RegExp(r'^Song [1-6]$').hasMatch(s.seedTitle),
      ),
      isTrue,
    );
  });

  test('a 429 trips the shared gate', () async {
    rateLimited = true;
    final now = DateTime(2026, 11, 4);
    gate = RadioGate(now: () => now);
    await run(6);
    expect(gate.rateLimited, isTrue);
    expect(gate.pausedUntil, now.add(RadioGate.pause));
  });

  test('the first page does not wait for the gap (Shuffle+ asked 10 s ago); later pages do', () async {
    var now = DateTime(2026, 11, 4);
    gate = RadioGate(now: () => now)..asked();
    now = now.add(const Duration(seconds: 10));
    pages = (id, c) => RadioPage([
      RadioItem(song(id, 'Seed'), RadioKind.song, isSeed: true),
      RadioItem(song('$id-r0', 'Artist $id'), RadioKind.song),
    ]);
    final states = await run(6);
    expect(asked, hasLength(1));
    expect(states.last.suggested, hasLength(1));
  });

  test('a seed whose id is a video clip: the first page asks again with the song found by search', () async {
    // The download gives the seed id (dlN, a clip); the search finds the song (fixN).
    search = (q) {
      final n = RegExp(r'Song (\d+)').firstMatch(q)!.group(1)!;
      return [
        YtResult(
          id: 'fix$n',
          title: 'Song $n',
          channel: 'Band $n',
          duration: const Duration(seconds: 200),
          artists: ['Band $n'],
          album: 'Album',
        ),
      ];
    };
    pages = (id, c) => id.startsWith('fix')
        ? page(id)
        : RadioPage([
            RadioItem(song('$id-r0', 'Artist $id'), RadioKind.song),
          ]); // no seed song: a clip
    final now = DateTime(2026, 11, 4);
    final counting = _CountingGate(() => now);
    gate = counting;
    await run(6);
    expect(asked.map((id) => id.startsWith('fix')), [
      false,
      true,
    ], reason: 'the clip, then the song, in one go');
    expect(counting.count, 2, reason: 'the second request is announced too');
    expect(counting.lastRadio, now);
  });

  test('a clip as the second seed of a mix: the gap holds, no second request for it', () async {
    var now = DateTime(2026, 11, 4);
    gate = RadioGate(now: () => now);
    search = (q) {
      final n = RegExp(r'Song (\d+)')
          .firstMatch(q)!
          .group(1)!; // found if a retry were made
      return [
        YtResult(
          id: 'fix$n',
          title: 'Song $n',
          channel: 'Band $n',
          duration: const Duration(seconds: 200),
          artists: ['Band $n'],
          album: 'Album',
        ),
      ];
    };
    var calls = 0;
    pages = (id, c) {
      if (calls++ == 0) {
        now = now.add(
          const Duration(minutes: 2),
        ); // the gap has passed for the second seed
        return RadioPage([
          RadioItem(song(id, 'Seed'), RadioKind.song, isSeed: true),
          RadioItem(song('$id-r0', 'Artist $id'), RadioKind.song),
        ]);
      }
      return RadioPage([
        RadioItem(song('$id-r0', 'Artist $id'), RadioKind.song),
      ]); // a clip
    };
    await run(6);
    expect(asked, hasLength(2), reason: 'two seeds, one request each');
    expect(asked.any((id) => id.startsWith('fix')), isFalse);
  });

  test(
    'a closed gate: no search for a seed whose page could not be asked',
    () async {
      final now = DateTime(2026, 11, 4);
      gate = RadioGate(now: () => now)..trip();
      await run(6, from: 100);
      expect(searches, 0);
      expect(asked, isEmpty);
    },
  );

  test('the 429 pause holds the first page too: no request', () async {
    final now = DateTime(2026, 11, 4);
    gate = RadioGate(now: () => now)..trip();
    final states = await run(6);
    expect(asked, isEmpty);
    expect(states.last.suggested, isEmpty);
    expect(states.last.incoming, 0);
  });

  test('with the real gap one radio page is asked, not a burst', () async {
    final now = DateTime(2026, 11, 4);
    gate = RadioGate(now: () => now);
    pages = (id, c) => RadioPage([
      RadioItem(song(id, 'Seed'), RadioKind.song, isSeed: true),
      RadioItem(song('$id-r0', 'Artist $id'), RadioKind.song),
    ]);
    await run(6);
    expect(asked, hasLength(1));
  });

  test('cancelled (page left): no request at all', () async {
    cancelled = true;
    final states = await run(6);
    expect(asked, isEmpty);
    expect(states.last.incoming, 0);
  });

  test('a radio of songs already in the library or repeated: stops at the request budget', () async {
    allInLibrary = true;
    pages = (id, c) => RadioPage([
      RadioItem(song(id, 'Seed'), RadioKind.song, isSeed: true),
      RadioItem(song('$id-${c ?? 'first'}', 'Artist'), RadioKind.song),
    ], continuation: 'next');
    final states = await run(40);
    // The budget counts a seed's id lookup too (4 units): 3 pages here, ids known.
    expect(asked.length + searches, 3);
    expect(states.last.suggested, isEmpty);
    expect(states.last.incoming, 0);
  });

  test(
    'a radio page of 2 songs with a continuation: the second page is followed',
    () async {
      pages = (id, c) => RadioPage([
        RadioItem(song(id, 'Seed'), RadioKind.song, isSeed: true),
        for (var i = 0; i < 2; i++)
          RadioItem(
            song('$id-${c ?? 'p1'}-$i', 'Artist $id ${c ?? 'p1'} $i'),
            RadioKind.song,
          ),
      ], continuation: c == null ? 'next' : null);
      final states = await run(6);
      expect(continuations, contains('next'));
      expect(asked.first, asked[1], reason: 'the same radio, next page');
      expect(states.last.suggested, hasLength(3));
      expect(
        states.last.suggested.any((s) => s.result.id.contains('-next-')),
        isTrue,
      );
    },
  );

  group('interleave', () {
    MixSuggestion sug(String id) => (result: song(id, 'A'), seedTitle: 's$id');

    test(
      'one slot after every 2 songs: suggestions first, then placeholders',
      () {
        final rows = interleave([
          1,
          2,
          3,
          4,
          5,
        ], GenreMixState(suggested: [sug('a')], incoming: 1));
        expect([for (final r in rows) r.track], [1, 2, null, 3, 4, null, 5]);
        expect(rows[2].suggestion?.result.id, 'a');
        expect(rows[5].suggestion, isNull); // the placeholder
      },
    );

    test('no more slots than suggested plus incoming', () {
      final rows = interleave([
        1,
        2,
        3,
        4,
      ], GenreMixState(suggested: [sug('a')]));
      expect([for (final r in rows) r.track], [1, 2, null, 3, 4]);
    });

    test('nothing to mix: the tracks as they are', () {
      expect(
        [
          for (final r in interleave([1, 2, 3], GenreMixState.none)) r.track,
        ],
        [1, 2, 3],
      );
    });
  });
}
