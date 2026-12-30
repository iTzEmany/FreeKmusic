// How the own songs of a daylist are drawn (R-419…R-422, R-424).
import 'dart:math';

import 'package:codecore/core/daylist/daylist_filters.dart';
import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/daylist/daylist_builder.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'daylist_builder_test.dart' show cand, night, slot, track;

/// The night slot with these preferred genres and share of suggestions.
DaylistConfig _config({Set<String> prefer = const {}, int share = 0, DaylistFilters? filters}) {
  final d = DaylistConfig.defaults();
  return d.withSlot(
    slot,
    d.slots[slot].copyWith(prefer: prefer, avoid: {}, sharePercent: share, filters: filters),
  );
}

Future<DaylistResult> _build(
  List<Track> library, {
  int seed = 1,
  List<Set<int>> recent = const [],
  DaylistConfig? config,
  DaylistSuggest? suggest,
}) => DaylistBuilder().build(
  DaylistInputs(
    config: config ?? _config(),
    now: () => night,
    random: Random(seed),
    library: library,
    recent: recent,
    suggest: suggest,
  ),
);

List<int> _ids(DaylistResult r) => [for (final i in r.items) if (i.track != null) i.track!.id];

String _artist(DaylistItem i) => i.track?.artist ?? i.suggestion!.result.artists.first;

/// [n] songs of [genre] from id [from], each artist with [perArtist] songs.
List<Track> _songs(int n, {String genre = 'jazz', int from = 1, int perArtist = 1}) => [
  for (var i = from; i < from + n; i++) track(i, genre, artist: 'Band ${(i - from) ~/ perArtist} $genre'),
];

void _expectVaried(DaylistResult r, {int max = 2}) {
  final count = <String, int>{};
  String? last;
  for (final i in r.items) {
    final a = _artist(i);
    expect(a, isNot(last), reason: 'two of $a in a row');
    last = a;
    count[a] = (count[a] ?? 0) + 1;
  }
  expect(count.values.reduce((a, b) => a > b ? a : b), lessThanOrEqualTo(max));
}

void main() {
  test('R-419: plays and hearts count for nothing', () {
    final lib = _songs(200);
    lib[0] = lib[0].copyWith(playCount: 500, isFavorite: true, lastPlayedAt: const Value(1));
    var favourite = 0, total = 0;
    for (var seed = 0; seed < 1000; seed++) {
      final plan = DaylistBuilder.plan(config: _config(), now: night, random: Random(seed), library: lib);
      // The same order the 50 places are taken from (one artist each).
      final first = plan.candidates.take(DaylistBuilder.size);
      favourite += first.any((t) => t.id == 1) ? 1 : 0;
      total += first.length;
    }
    final mean = total / lib.length;
    expect(favourite, inInclusiveRange(mean * 0.8, mean * 1.2));
  });

  test('R-420: 2 per artist, never adjacent, on 20, 60, 300 and 2500 songs', () async {
    for (final n in [20, 60, 300, 2500]) {
      for (var seed = 1; seed <= 5; seed++) {
        final r = await _build(_songs(n, perArtist: 2), seed: seed);
        expect(r.items.length, min(n, 50), reason: '$n');
        _expectVaried(r);
      }
      // Big artists: still 2 each when there are enough of them.
      if (n >= 300) _expectVaried(await _build(_songs(n, perArtist: 10)));
    }
  });

  test('R-420: more than 2 only to reach 50, and still never adjacent', () async {
    for (var seed = 1; seed <= 20; seed++) {
      final r = await _build(_songs(60, perArtist: 20), seed: seed);
      expect(r.items.length, 50);
      _expectVaried(r, max: 17);
    }
    // One artist has almost half of everything.
    final lopsided = [..._songs(24, perArtist: 24), ..._songs(26, genre: 'soul', from: 100)];
    for (var seed = 1; seed <= 20; seed++) {
      _expectVaried(await _build(lopsided, seed: seed), max: 24);
    }
  });

  test('R-420: suggested songs count for their artist and stay apart', () async {
    final lib = _songs(100, perArtist: 4);
    for (var seed = 1; seed <= 10; seed++) {
      final r = await _build(
        lib,
        seed: seed,
        config: _config(share: 40),
        suggest: (s, w, accept, q) async* {
          // Five songs each of the same artists as the library.
          for (var i = 0; i < 100; i++) {
            final c = cand('s$i', 'Band ${i ~/ 5} jazz');
            if (accept(c)) yield c;
          }
        },
      );
      expect(r.items.length, 50);
      _expectVaried(r);
    }
  });

  test('R-421: songs of the last 5 daylists only when there is nothing else', () async {
    final lib = _songs(300);
    final recent = [for (var n = 0; n < 5; n++) {for (var i = n * 50 + 1; i <= n * 50 + 50; i++) i}];
    final r = await _build(lib, recent: recent);
    expect(_ids(r).where((id) => id <= 250).length, 0);
    expect(_ids(r).length, 50);
  });

  test('R-421: then the ones out for longest first', () async {
    // 60 songs: 10 never used, then 5 daylists of 10; set 4 is the oldest.
    final recent = [for (var n = 0; n < 5; n++) {for (var i = n * 10 + 1; i <= n * 10 + 10; i++) i}];
    for (var seed = 1; seed <= 10; seed++) {
      final ids = _ids(await _build(_songs(60), recent: recent, seed: seed)).toSet();
      expect(ids.length, 50);
      expect(ids.containsAll([for (var i = 11; i <= 60; i++) i]), isTrue);
    }
    // 20 and 300 songs, all already used.
    final few = await _build(_songs(20), recent: [{for (var i = 1; i <= 20; i++) i}]);
    expect(few.items.length, 20);
    final all = await _build(
      _songs(300),
      recent: [for (var n = 0; n < 5; n++) {for (var i = n * 60 + 1; i <= n * 60 + 60; i++) i}],
    );
    expect(_ids(all).every((id) => id > 240), isTrue);
  });

  test('R-420: repeats too keep 2 per artist while others are left', () async {
    // 40 never used; of the used ones, 30 are one artist's and 30 are all different.
    final lib = [..._songs(40), ..._songs(30, genre: 'soul', from: 100, perArtist: 30), ..._songs(30, genre: 'folk', from: 200)];
    final used = {for (final t in lib.skip(40)) t.id};
    for (var seed = 1; seed <= 10; seed++) {
      final r = await _build(lib, seed: seed, recent: [used]);
      expect(r.items.length, 50);
      _expectVaried(r);
    }
  });

  test('genre-less songs have their part; preferred genres, not shown ones, are the parts', () async {
    final mixed = [..._songs(300), ..._songs(300, genre: '', from: 1000)];
    final ids = _ids(await _build(mixed));
    expect(ids.where((i) => i >= 1000).length, 25);
    // «rock;pop» songs count for rock only when pop is not preferred.
    final two = [..._songs(300, genre: 'rock;pop'), ..._songs(300, from: 1000)];
    final got = _ids(await _build(two, config: _config(prefer: {'rock', 'jazz'})));
    expect(got.where((i) => i >= 1000).length, 25);
  });

  group('R-422: genres in equal parts', () {
    // 30 % of suggestions leave 35 places; 34 asks for 32 %.
    DaylistConfig config() => _config(prefer: {'rock', 'jazz'}, share: 32);
    DaylistSuggest sixteen() => (s, w, accept, q) async* {
      for (var i = 0; i < w; i++) {
        final c = cand('s$i', 'New $i');
        yield c;
      }
    };
    Future<(int, int)> parts(int jazz, {List<Set<int>> recent = const []}) async {
      final lib = [..._songs(1000, genre: 'rock'), ..._songs(jazz, from: 2000)];
      final r = await _build(lib, config: config(), suggest: sixteen(), recent: recent);
      final ids = _ids(r);
      return (ids.where((i) => i < 2000).length, ids.where((i) => i >= 2000).length);
    }

    test('both have enough: 17 and 17', () async => expect(await parts(40), (17, 17)));
    test('a small genre gives its places away', () async => expect(await parts(5), (29, 5)));
    test('a genre used recently gives its places away', () async {
      expect(await parts(40, recent: [{for (var i = 2000; i < 2040; i++) i}]), (34, 0));
    });

    test('no genre chosen: the ones present; a song with two fills one place', () async {
      final lib = [
        ..._songs(300, genre: 'rock'),
        ..._songs(100, genre: 'soul', from: 1000),
        ..._songs(100, genre: 'jazz;folk', from: 2000),
      ];
      for (var seed = 1; seed <= 5; seed++) {
        final ids = _ids(await _build(lib, seed: seed));
        expect(ids.toSet().length, 50);
        final rock = ids.where((i) => i < 1000).length;
        final soul = ids.where((i) => i >= 1000 && i < 2000).length;
        final both = ids.length - rock - soul;
        // Four genres, 12 or 13 places each; jazz and folk are the same songs.
        expect(rock, inInclusiveRange(12, 13));
        expect(soul, inInclusiveRange(12, 13));
        expect(both, inInclusiveRange(24, 26));
      }
    });
  });

  test('R-424: the same inputs and seed give the same daylist; a new song barely moves it', () async {
    for (final n in [20, 60, 300, 2500]) {
      final lib = _songs(n);
      final a = _ids(await _build(lib, seed: 7));
      expect(_ids(await _build([...lib].reversed.toList(), seed: 7)), a);
      final b = _ids(await _build([...lib, track(9999, 'jazz')], seed: 7));
      expect(a.toSet().difference(b.toSet()).length, lessThanOrEqualTo(1), reason: '$n');
    }
  });

  group('suitable', () {
    SongSound sound({double? bpm, int? year}) => (bpm: bpm, level: null, year: year, sung: null, langs: const []);

    test('genres, then filters, then one per title and artist; no hidden or missing songs', () {
      final lib = [
        track(1, 'jazz'),
        track(2, 'jazz'),
        track(3, 'jazz'),
        track(4, 'metal'),
        track(5, 'jazz').copyWith(missing: true),
        track(6, 'jazz').copyWith(hiddenByFolder: true),
        track(7, 'jazz', artist: 'Band 3').copyWith(title: 'Song 3'),
        track(8, 'jazz', artist: 'Band 1').copyWith(title: 'Song 1'),
      ];
      final s = _config(prefer: {'jazz'}, filters: const DaylistFilters(bpmMax: 90)).slots[slot];
      // 8 is a copy of 1 that passes while 1 does not.
      final got = DaylistBuilder.suitable(
        slot: s,
        library: lib,
        sounds: {
          1: sound(bpm: 140),
          3: sound(bpm: 80),
          4: sound(bpm: 80),
          5: sound(bpm: 80),
          6: sound(bpm: 80),
          7: sound(bpm: 80),
          8: sound(bpm: 80),
        },
      );
      expect([for (final t in got) t.id], [3, 8]);
    });

    test('a missing value keeps the song out unless includeUnknown', () {
      final lib = _songs(3);
      final sounds = {1: sound(year: 1975), 2: sound(year: 1999)};
      List<int> ids(Set<DaylistFilter> include) => [
        for (final t in DaylistBuilder.suitable(
          slot: _config(filters: DaylistFilters(decades: {1970}, includeUnknown: include)).slots[slot],
          library: lib,
          sounds: sounds,
        ))
          t.id,
      ];
      expect(ids({}), [1]);
      expect(ids({DaylistFilter.era}), [1, 3]);
    });

    test('under 15 suitable songs no daylist and no suggestions asked', () async {
      var asked = false;
      final r = await _build(
        _songs(14),
        config: _config(share: 70),
        suggest: (s, w, a, q) {
          asked = true;
          return const Stream.empty();
        },
      );
      expect(r.tooFew, isTrue);
      expect(asked, isFalse);
    });
  });
}
