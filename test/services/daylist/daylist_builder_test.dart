import 'dart:math';

import 'package:codecore/data/db/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:codecore/services/daylist/daylist_builder.dart';
import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/core/daylist/mood_table.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/online/catalog/ytm_radio_parser.dart';
import 'package:codecore/services/shuffle_plus/suggestion_pool.dart';
import 'package:flutter_test/flutter_test.dart';

Track track(int id, String genre, {String? artist, int plays = 0}) => Track(hiddenByFolder: false, excludeFromStats: false, saved: false, 
  coverSource: 0,
  id: id,
  path: '/m/$id.mp3',
  title: 'Song $id',
  artist: artist ?? 'Band $id',
  genre: genre,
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
  playCount: plays,
);

SuggestionCandidate cand(String id, String artist, {String? title}) =>
    SuggestionCandidate(
      YtResult(
        id: id,
        title: title ?? 'T$id',
        channel: artist,
        artists: [artist],
        duration: const Duration(seconds: 200),
      ),
      'seed',
      RadioKind.song,
    );

// Tarda sera (22-24): prefers lo-fi, jazz, soul; avoids metal, punk; 30%.
final night = DateTime(2026, 11, 9, 22, 30);
const slot = 5;

DaylistInputs inputs(
  List<Track> lib, {
  List<DaylistPlay> plays = const [],
  DaylistSuggest? suggest,
  DaylistConfig? config,
  DateTime? at,
  Map<int, List<String>>? genresOf,
  Iterable<String> Function(SuggestionCandidate)? genresOfSuggestion,
  int seed = 1,
  List<Set<int>> recent = const [],
}) => DaylistInputs(
  recent: recent,
  genresOf: genresOf,
  config: config ?? DaylistConfig.defaults(),
  moods: MoodTable.defaults(),
  now: () => at ?? night,
  random: Random(seed),
  library: lib,
  plays: plays,
  suggest: suggest,
  genresOfSuggestion: genresOfSuggestion,
);

List<DaylistPlay> playsOf(Iterable<int> ids, {int hour = 23}) => [
  for (final i in ids) (trackId: i, playedAt: DateTime(2026, 11, 1, hour)),
];

void main() {
  final builder = DaylistBuilder();
  const genres = ['lo-fi', 'jazz', 'soul', 'ambient'];
  final lib = [for (var i = 1; i <= 120; i++) track(i, genres[i % 4])];

  // A suggest closure that makes ids s1.. and records what it was given.
  List<List<Track>> seedsSeen = [];
  DaylistSuggest fake({int available = 100}) =>
      (seeds, want, accept, inQueue) async* {
        seedsSeen.add(seeds);
        var n = 0;
        for (var i = 0; i < available && n < want; i++) {
          final c = cand('s$i', seeds[i % seeds.length].artist!);
          if (inQueue(c.result.id) || !accept(c)) continue;
          n++;
          yield c;
        }
      };
  setUp(() => seedsSeen = []);

  test('50 songs, the slot quota of suggestions, no repeats, name with up to 3 genres', () async {
    final r = await builder.build(
      inputs(
        lib,
        plays: playsOf(List.generate(60, (i) => i + 1)),
        suggest: fake(),
      ),
    );
    expect(r.slotIndex, slot);
    expect(r.items.length, 50);
    expect(r.items.where((i) => i.suggestion != null).length, 15);
    final ids = [
      for (final i in r.items)
        i.track?.id.toString() ?? i.suggestion!.result.id,
    ];
    expect(ids.toSet().length, 50);
    expect(r.genres.length, inInclusiveRange(1, 3));
    expect(r.tooFew, isFalse);
    expect(r.isShort, isFalse);
  });

  test('seeds are the songs most played in the slot hours, not those of other hours', () async {
    final plays = [
      ...playsOf([7, 7, 7, 3, 3], hour: 23),
      ...playsOf([11, 11, 11, 11, 11, 11], hour: 10), // another slot
    ];
    await builder.build(inputs(lib, plays: plays, suggest: fake()));
    final seeds = [for (final s in seedsSeen.first) s.id];
    expect(seeds.toSet(), {7, 3});
    expect(seeds, isNot(contains(11)));
  });

  test('avoided genres and genres without taste match are out, also from suggestions', () async {
    final mixed = [
      ...lib,
      for (var i = 200; i < 230; i++) track(i, 'metal'),
      for (var i = 300; i < 310; i++) track(i, 'zouk'),
    ];
    final plays = playsOf([...List.generate(60, (i) => i + 1), 200, 201, 300]);
    final r = await builder.build(
      inputs(
        mixed,
        plays: plays,
        suggest: fake(),
        // the radio says every second suggestion is metal
        genresOfSuggestion: (c) =>
            c.result.id.hashCode.isEven ? ['Metal'] : ['jazz'],
      ),
    );
    for (final i in r.items) {
      if (i.track != null) {
        expect(['metal', 'zouk'], isNot(contains(i.track!.genre)));
      }
      if (i.suggestion != null) {
        expect(i.suggestion!.result.id.hashCode.isEven, isFalse);
      }
    }
    expect(r.items.length, 50);
  });

  test(
    'without genresOfSuggestion the genres come from the artist in the library',
    () async {
      final l = [
        ...lib,
        track(500, 'metal', artist: 'Loud'),
        track(501, 'zouk', artist: 'Odd'),
        track(502, 'metal; jazz', artist: 'Mixed'),
      ];
      final offered = [
        cand('m1', 'Loud'),
        cand('z1', 'Odd'),
        cand('u1', 'Stranger'),
        cand('x1', 'Mixed'),
        cand('j1', 'Band 1'),
      ];
      final got = <String>[];
      final r = await builder.build(
        inputs(
          l,
          plays: playsOf([1, 2, 3]),
          suggest: (s, w, accept, q) async* {
            for (final c in offered) {
              if (accept(c)) {
                got.add(c.result.id);
                yield c;
              }
            }
          },
        ),
      );
      expect(got, ['x1', 'j1']); // metal-only: no; zouk has no taste match: no; unknown artist: no; metal+jazz: yes
      expect(r.items.where((i) => i.suggestion != null).length, 2);
    },
  );

  test('unknown artists pass only when the slot has no taste', () async {
    final c = DaylistConfig.defaults();
    final open = c.withSlot(
      slot,
      c.slots[slot].copyWith(prefer: {}, avoid: {}, moods: {}),
    );
    final r = await builder.build(
      inputs(
        lib,
        plays: playsOf([1]),
        config: open,
        suggest: (s, w, accept, q) async* {
          final c = cand('u1', 'Stranger');
          if (accept(c)) yield c;
        },
      ),
    );
    expect(r.items.where((i) => i.suggestion != null).length, 1);
  });

  test('a suggestion equal to a song of the library is refused, own repeats are dropped', () async {
    final twin = track(
      600,
      'jazz',
      artist: 'Band 5',
    ).copyWith(title: 'song 5!');
    final withTwin = [...lib, twin];
    final r = await builder.build(
      inputs(
        withTwin,
        plays: playsOf([5, 600]),
        suggest: (s, w, accept, q) async* {
          final dupe = cand('d1', 'Band 5', title: 'Song 5');
          expect(accept(dupe), isFalse);
          final ok = cand('o1', 'Band 5', title: 'Another');
          if (accept(ok)) yield ok;
        },
      ),
    );
    final keys = [
      for (final i in r.items)
        if (i.track != null)
          '${i.track!.title.toLowerCase().replaceAll('!', '')}|${i.track!.artist}',
    ];
    expect(keys.toSet().length, keys.length);
    expect(r.items.where((i) => i.suggestion != null).length, 1);
  });

  test(
    'a switched off slot builds nothing and asks for no suggestions',
    () async {
      var asked = false;
      final c = DaylistConfig.defaults();
      final r = await builder.build(
        inputs(
          lib,
          config: c.withSlot(slot, c.slots[slot].copyWith(enabled: false)),
          suggest: (s, w, a, q) {
            asked = true;
            return const Stream.empty();
          },
        ),
      );
      expect(r.off, isTrue);
      expect(r.items, isEmpty);
      expect(asked, isFalse);
    },
  );

  test('a quota of 25% of 50 is 13 suggestions', () async {
    final folk = [for (var i = 1; i <= 80; i++) track(i, 'folk')];
    final r = await builder.build(
      inputs(
        folk,
        plays: playsOf([1, 2, 3], hour: 6),
        at: DateTime(2026, 11, 9, 6),
        suggest: fake(),
      ),
    );
    expect(r.slotIndex, 0);
    expect(r.items.where((i) => i.suggestion != null).length, 13);
  });

  test('genres per track from the input win over the tag', () async {
    final l = [for (var i = 1; i <= 20; i++) track(i, 'metal')];
    final r = await builder.build(
      inputs(
        l,
        plays: playsOf([1]),
        genresOf: {
          for (var i = 1; i <= 20; i++) i: ['Jazz'],
        },
      ),
    );
    expect(r.items.length, 20);
  });

  test(
    'at least 3 different genres among the own songs when the library has them',
    () async {
      final skew = [
        for (var i = 1; i <= 60; i++) track(i, 'jazz'),
        track(100, 'lo-fi'),
        track(101, 'soul'),
      ];
      final twice =
          playsOf(List.generate(60, (i) => i + 1)) +
          playsOf(List.generate(60, (i) => i + 1));
      final r = await builder.build(
        inputs(
          skew,
          plays: [
            ...twice,
            ...playsOf([100, 101]),
          ],
        ),
      );
      final g = {for (final i in r.items) i.track!.genre};
      expect(g, containsAll(['jazz', 'lo-fi', 'soul']));
    },
  );

  test('genres missing from the candidates are completed from the other songs of the slot', () async {
    final skew = [
      for (var i = 1; i <= 60; i++) track(i, 'jazz'),
      track(100, 'lo-fi', plays: 3),
      track(101, 'soul', plays: 2),
    ];
    final r = await builder.build(
      inputs(skew, plays: playsOf(List.generate(60, (i) => i + 1))),
    );
    expect({
      for (final i in r.items) i.track!.genre,
    }, containsAll(['jazz', 'lo-fi', 'soul']));
  });

  test('a slot without history uses its taste and the most played songs overall as seeds', () async {
    final l = [
      for (var i = 1; i <= 40; i++) track(i, genres[i % 3], plays: i),
      track(99, 'metal', plays: 9999),
    ];
    final r = await builder.build(inputs(l, suggest: fake()));
    expect(r.items.length, 50); // 35 own + 15 suggested
    expect(seedsSeen.first.every((t) => t.id > 20), isTrue); // the 20 most played
    expect([for (final i in r.items) i.track?.id], isNot(contains(99)));
  });

  test('suggestions that fail leave the daylist with own songs only', () async {
    final r = await builder.build(
      inputs(
        lib,
        plays: playsOf([1, 2, 3]),
        suggest: (a, b, c, d) => Stream.error(Exception('offline')),
      ),
    );
    expect(r.items.length, 50);
    expect(r.items.every((i) => i.track != null), isTrue);
  });

  test('fewer than 50 shortens the list, fewer than 15 creates none', () async {
    final few = [for (var i = 1; i <= 20; i++) track(i, 'jazz')];
    var r = await builder.build(inputs(few, plays: playsOf([1, 2])));
    expect(r.items.length, 20);
    expect(r.isShort, isTrue);
    expect(r.tooFew, isFalse);
    r = await builder.build(
      inputs(few.take(14).toList(), plays: playsOf([1, 2])),
    );
    expect(r.tooFew, isTrue);
    expect(r.items, isEmpty);
  });

  test(
    'a new artist takes the genres of its seed: it passes in a slot with taste',
    () async {
      final got = <String>[];
      // track 1 (jazz) is the seed; «Song 1» is its title
      await builder.build(
        inputs(
          lib,
          plays: playsOf([1]),
          suggest: (s, w, accept, q) async* {
            for (final c in [
              SuggestionCandidate(
                cand('n1', 'Newcomer').result,
                'Song 1',
                RadioKind.song,
              ),
              SuggestionCandidate(
                cand('n2', 'Newcomer 2').result,
                'Nobody',
                RadioKind.song,
              ), // unknown seed: no genres
            ]) {
              if (accept(c)) {
                got.add(c.result.id);
                yield c;
              }
            }
          },
        ),
      );
      expect(got, ['n1']);
    },
  );

  test('15 identical suggestions with different ids make one row', () async {
    final r = await builder.build(
      inputs(
        lib,
        plays: playsOf([1]),
        suggest: (s, w, accept, q) async* {
          for (var i = 0; i < 15; i++) {
            final c = cand('dup$i', 'Band 1', title: 'Same Song');
            if (accept(c)) yield c;
          }
        },
      ),
    );
    expect(r.items.where((i) => i.suggestion != null).length, 1);
  });

  test(
    'a suggestion with only avoided genres is out even in a slot without taste',
    () async {
      final c = DaylistConfig.defaults();
      final open = c.withSlot(
        slot,
        c.slots[slot].copyWith(prefer: {}, avoid: {'metal'}, moods: {}),
      );
      var accepted = true;
      await builder.build(
        inputs(
          lib,
          plays: playsOf([1]),
          config: open,
          suggest: (s, w, accept, q) async* {
            accepted = accept(cand('m', 'Whoever'));
          },
          genresOfSuggestion: (_) => ['Metal'],
        ),
      );
      expect(accepted, isFalse);
    },
  );

  test('no seeds: suggestions are not asked', () async {
    var asked = false;
    await builder.build(
      inputs(
        [for (var i = 1; i <= 20; i++) track(i, 'metal')],
        suggest: (s, w, a, q) {
          asked = true;
          return const Stream.empty();
        },
      ),
    );
    expect(asked, isFalse);
  });

  test(
    'more suggestions than wanted are cut, a repeated id is dropped',
    () async {
      final r = await builder.build(
        inputs(
          lib,
          plays: playsOf([1]),
          suggest: (s, w, accept, q) async* {
            yield cand('same', 'Band 1', title: 'One');
            yield cand('same', 'Band 1', title: 'Two');
            for (var i = 0; i < 40; i++) {
              yield cand('x$i', 'Band 1', title: 'Title $i');
            }
          },
        ),
      );
      final ids = [
        for (final i in r.items)
          if (i.suggestion != null) i.suggestion!.result.id,
      ];
      expect(ids.length, 15);
      expect(ids.where((i) => i == 'same').length, 1);
    },
  );

  test('exactly 15 songs make a daylist, 14 do not', () async {
    final l = [for (var i = 1; i <= 15; i++) track(i, 'jazz')];
    expect(
      (await builder.build(inputs(l, plays: playsOf([1])))).tooFew,
      isFalse,
    );
    expect(
      (await builder.build(inputs(l.take(14).toList(), plays: playsOf([1]))))
          .tooFew,
      isTrue,
    );
  });

  test('a song with a preferred and an avoided genre is out; a played song is not listed twice', () async {
    final l = [
      for (var i = 1; i <= 20; i++) track(i, 'jazz'),
      track(99, 'jazz;punk'),
    ];
    final r = await builder.build(inputs(l, plays: playsOf([1, 2, 99])));
    final ids = [for (final i in r.items) i.track!.id];
    expect(ids, isNot(contains(99)));
    expect(ids.toSet().length, ids.length);
    expect(ids.length, 20);
  });

  group('variety (phase 231)', () {
    final played = playsOf([for (var i = 1; i <= 100; i++) ...List.filled(i, i)]);
    List<int> own(DaylistResult r) => [for (final i in r.items) if (i.track != null) i.track!.id];
    Future<DaylistResult> run(int seed, {List<Track>? tracks, List<DaylistPlay>? plays, DaylistSuggest? suggest, List<Set<int>> recent = const []}) =>
        builder.build(inputs(tracks ?? lib, plays: plays ?? played, suggest: suggest, seed: seed, recent: recent));

    test('the same seed gives the same daylist, different seeds differ', () async {
      expect(own(await run(3, suggest: fake())), own(await run(3, suggest: fake())));
      expect(own(await run(3, suggest: fake())), isNot(own(await run(4, suggest: fake()))));
    });

    test('invariants hold with a seed drawn: 50, quota, no duplicates, no avoided genre', () async {
      final mixed = [...lib, for (var i = 200; i < 230; i++) track(i, 'metal')];
      final r = await run(9, tracks: mixed, plays: [...played, ...playsOf([200, 201, 202])], suggest: fake());
      expect(r.items.length, 50);
      expect(r.items.where((i) => i.suggestion != null).length, 15);
      expect(own(r).toSet().length, own(r).length);
      expect(own(r).where((id) => id >= 200), isEmpty);
    });

    test('seeds come from the first 20, vary with the seed, fewer than 20 use what there is', () async {
      final sets = <Set<int>>{};
      for (var s = 0; s < 10; s++) {
        seedsSeen.clear();
        await run(s, suggest: fake());
        final ids = {for (final t in seedsSeen.first) t.id};
        expect(ids.length, 5);
        expect(ids.every((id) => id > 80), isTrue); // 81..100 are the 20 most played
        sets.add(ids);
      }
      expect(sets.length, greaterThanOrEqualTo(2));
      seedsSeen.clear();
      await run(1, plays: playsOf([1, 2, 3]), suggest: fake());
      expect({for (final t in seedsSeen.first) t.id}, {1, 2, 3});
    });

    // Songs 1..90 are played in the slot; 91..100 were played once, never in
    // the slot, and are idle for 100 days (or not, when [idle] is false).
    final ago = DateTime(2026, 11, 9).subtract(const Duration(days: 100)).millisecondsSinceEpoch;
    final recentMs = DateTime(2026, 11, 8).millisecondsSinceEpoch;
    List<Track> withIdle({required bool idle}) => [
      for (final t in lib)
        t.id <= 90 ? t : t.copyWith(playCount: 1, lastPlayedAt: Value(idle ? ago : recentMs)),
    ];
    final slotPlays = playsOf([for (var i = 1; i <= 90; i++) ...List.filled(20, i)]);
    int idleIn(DaylistResult r) => own(r).where((id) => id > 90).length;

    test('rediscovery: about 15% idle songs when there are some, fewer without', () async {
      final r = await run(5, tracks: withIdle(idle: true), plays: slotPlays, suggest: fake());
      expect(idleIn(r), inInclusiveRange(4, 6)); // 15% of 35
      final none = await run(5, tracks: withIdle(idle: false), plays: slotPlays, suggest: fake());
      expect(idleIn(none), lessThan(idleIn(r)));
    });

    test('rediscovery keeps its share when the suggestions fail and the own part is 50', () async {
      final r = await run(5, tracks: withIdle(idle: true), plays: slotPlays);
      expect(own(r).length, 50);
      expect(idleIn(r), inInclusiveRange(6, 9)); // 15% of 50
    });

    test('songs of the last daylists come back less often', () async {
      final last = {for (var i = 51; i <= 100; i++) i};
      var back = 0, fresh = 0;
      for (var s = 0; s < 5; s++) {
        final plain = own(await run(s));
        final pen = own(await run(s, recent: [last]));
        back += pen.where(last.contains).length;
        fresh += plain.where(last.contains).length;
      }
      expect(back, lessThan(fresh));
    });

    test('a title|artist of an idle copy and a library copy is listed once, for every seed', () async {
      final twin = [
        for (var i = 1; i <= 40; i++)
          track(i, 'jazz', artist: 'A$i').copyWith(playCount: 5, lastPlayedAt: Value(recentMs)),
        track(100, 'jazz', artist: 'A1').copyWith(title: 'Song 1', playCount: 5, lastPlayedAt: Value(ago)),
      ];
      for (var seed = 1; seed <= 30; seed++) {
        final r = await builder.build(inputs(twin, seed: seed));
        final keys = [for (final id in own(r)) twin.firstWhere((t) => t.id == id)].map((t) => '${t.title}|${t.artist}');
        expect(keys.toSet().length, keys.length, reason: 'seed $seed');
      }
    });

    test('exactly 5 idle songs in the first 35 own songs (15%)', () async {
      for (var seed = 1; seed <= 5; seed++) {
        final r = await run(seed, tracks: withIdle(idle: true), plays: slotPlays);
        expect(own(r).take(35).where((id) => id > 90).length, 5, reason: 'seed $seed');
      }
    });

    test('never played, or played without a known last listen, is not a rediscovery', () async {
      final odd = [
        for (final t in lib)
          t.id <= 90 ? t : t.copyWith(playCount: t.id <= 95 ? 0 : 1, lastPlayedAt: Value(t.id <= 95 ? ago : null)),
      ];
      final r = await run(5, tracks: odd, plays: slotPlays);
      // 91..100 are not in the slot history and not rediscoveries: no better than any other song.
      expect(idleIn(r), lessThan(4));
    });

    test('the penalty grows with the age of the set: tiers for 3 to 5 sets, and more than 5', () async {
      Future<List<int>> counts(List<Set<int>> sets) async {
        final c = List.filled(sets.length + 1, 0);
        for (var seed = 1; seed <= 40; seed++) {
          final r = await run(seed, recent: sets);
          for (final id in own(r)) {
            final g = sets.indexWhere((s) => s.contains(id));
            c[g < 0 ? sets.length : g]++;
          }
        }
        return c;
      }
      Set<int> block(int n) => {for (var i = n * 10 + 1; i <= n * 10 + 10; i++) i};
      final five = await counts([for (var n = 0; n < 5; n++) block(n)]);
      expect(five[0], lessThan(five[1]));
      expect(five[1], lessThan(five[2]));
      expect(five[2], lessThan(five[4]));
      expect(five[4], lessThan(five[5]));
      final three = await counts([for (var n = 0; n < 3; n++) block(n)]);
      expect(three[0], lessThan(three[1]));
      expect(three[1], lessThan(three[2]));
      // a 6th and 7th set weigh as the oldest tier (clamped), not less than the newest
      final seven = await counts([for (var n = 0; n < 7; n++) block(n)]);
      expect(seven[0], lessThan(seven[6]));
      expect(seven[6], lessThan(seven[7]));
    });

    test('a play or a new song leaves the unsaved daylist nearly the same', () async {
      final lib2 = [...lib, track(500, 'jazz')];
      final plays2 = [...played, ...playsOf([50, 51, 52, 500])];
      final overlaps = <double>[];
      for (var seed = 1; seed <= 10; seed++) {
        List<int> top(List<Track> l, List<DaylistPlay> pl) => [
          for (final t in DaylistBuilder.plan(
            config: DaylistConfig.defaults(),
            moods: MoodTable.defaults(),
            now: night,
            random: Random(seed),
            library: l,
            plays: pl,
          ).candidates.take(35)) t.id,
        ];
        final a = top(lib, played), b = top(lib2, plays2);
        overlaps.add(a.toSet().intersection(b.toSet()).length / 35);
      }
      expect(overlaps.reduce(min), greaterThanOrEqualTo(0.9)); // measured min 0.97 over 10 seeds
    });
  });
}
