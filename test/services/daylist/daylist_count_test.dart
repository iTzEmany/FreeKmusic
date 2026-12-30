import 'dart:math';

import 'package:codecore/core/daylist/daylist_filters.dart';
import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/daylist/daylist_builder.dart';
import 'package:codecore/services/daylist/daylist_count.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'daylist_builder_test.dart' show track;

var _next = 0;

CountSong _song({
  double? bpm,
  int? level,
  int? year,
  bool? sung,
  List<String> langs = const [],
  List<String> genres = const ['rock'],
  String? key,
}) {
  final id = _next++;
  return (
    id: id,
    key: key ?? 'k$id',
    taste: genres,
    tags: genres,
    pick: null,
    sound: (bpm: bpm, level: level, year: year, sung: sung, langs: langs),
  );
}

DaylistSlot _slot({DaylistFilters filters = const DaylistFilters(), Set<String> prefer = const {}, Set<String> avoid = const {}}) =>
    DaylistSlot(startHour: 0, enabled: true, sharePercent: 0, prefer: prefer, avoid: avoid, filters: filters);

DaylistCountResult _count(List<CountSong> songs, DaylistFilters f) => countSuitable(songs, _slot(filters: f));

const _slow = DaylistFilters(bpmMax: 90);

void main() {
  test('R-411: songs without BPM stay out, and come back with «include»', () {
    final songs = [
      for (var i = 0; i < 10; i++) _song(bpm: 80),
      for (var i = 0; i < 4; i++) _song(),
      _song(bpm: 150),
    ];
    final r = _count(songs, _slow).count;
    expect((r.suitable, r.missing[DaylistFilter.tempo], r.without[DaylistFilter.tempo]), (10, 4, 15));
    final inc = _count(songs, _slow.copyWith(includeUnknown: {DaylistFilter.tempo})).count;
    expect((inc.suitable, inc.missing[DaylistFilter.tempo]), (14, 0));
  });

  test('R-405, R-408, R-409, R-410 through the count', () {
    final songs = [
      _song(bpm: 90.4, year: 1974, sung: false, langs: ['it', 'en']),
      _song(bpm: 90.6, year: 1988, sung: true, langs: ['es']),
      _song(bpm: 70, year: 2015, sung: true, langs: ['en']),
    ];
    List<int> ids(DaylistFilters f) => [for (final s in _count(songs, f).songs) songs.indexOf(s)];
    expect(ids(_slow), [0, 2]);
    expect(ids(const DaylistFilters(decades: {1970, 2010})), [0, 2]);
    expect(ids(const DaylistFilters(sung: false)), [0]);
    expect(ids(const DaylistFilters(langs: {'it'})), [0]);
    expect(ids(const DaylistFilters(langs: {'en'})), [0, 2]);
    expect(countDecades(songs), [1970, 1980, 2010]);
    expect(countLangs(songs), ['en', 'es', 'it']);
  });

  test('genres: preferred and avoided, as in the draw', () {
    final songs = [_song(genres: ['rock']), _song(genres: ['pop', 'rock']), _song(genres: ['jazz']), _song(genres: [])];
    expect(countSuitable(songs, _slot()).count.suitable, 4);
    expect(countSuitable(songs, _slot(prefer: {'Rock'})).count.suitable, 2);
    expect(countSuitable(songs, _slot(prefer: {'Rock'}, avoid: {'Pop'})).count.suitable, 1);
  });

  test('R-413: 6 suitable, 84 without the era', () {
    final songs = [
      for (var i = 0; i < 6; i++) _song(bpm: 80, year: 1975),
      for (var i = 0; i < 78; i++) _song(bpm: 80, year: 1990),
      for (var i = 0; i < 16; i++) _song(bpm: 130, year: 1990),
    ];
    final r = _count(songs, _slow.copyWith(decades: {1970})).count;
    expect((r.suitable, r.without[DaylistFilter.era], r.without[DaylistFilter.tempo]), (6, 84, 6));
  });

  test('two missing data count in both; a known wrong value is not «missing»; copies count once', () {
    final f = _slow.copyWith(decades: {1970});
    final r = _count([
      _song(),
      _song(year: 1990),
      _song(bpm: 80, year: 1975, key: 'a'),
      _song(bpm: 80, year: 1975, key: 'a'),
      _song(year: 1975, key: 'a'),
      _song(year: 1975, key: 'b'),
      _song(year: 1975, key: 'b'),
    ], f);
    expect(r.count.suitable, 1);
    expect(r.songs, hasLength(1));
    expect(r.count.missing[DaylistFilter.tempo], 2); // the first song and «b»
    expect(r.count.missing[DaylistFilter.era], 1);
    expect(r.count.without[DaylistFilter.tempo], 2);
  });

  test('the number is the builder\'s suitable set, on 200 random filter sets', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final rnd = Random(11);
    T pick<T>(List<T> of) => of[rnd.nextInt(of.length)];
    Set<T> some<T>(List<T> of) => {
      for (final v in of)
        if (rnd.nextInt(4) == 0) v,
    };
    await db.batch(
      (b) => b.insertAll(db.tracks, [
        for (var i = 0; i < 200; i++)
          TracksCompanion.insert(
            path: '/m/$i.mp3',
            title: 't${rnd.nextInt(150)}',
            albumKey: 'k',
            format: 'mp3',
            sizeBytes: 1,
            mtimeMs: 1,
            addedAt: 1,
            genre: Value(pick([null, 'Rock', 'Pop', 'Rock; Jazz'])),
          ),
      ]),
    );
    final tracks = await TrackRepository(db).musicLight();
    final genresOf = {for (final t in tracks) if (t.id % 5 == 0) t.id: ['Soul', 'Pop']};
    final sounds = <int, SongSound>{
      for (final t in tracks)
        if (t.id % 7 != 0)
          t.id: (
            bpm: pick([null, 60, 90, 120, 180]),
            level: pick([null, 0, 1, 2]),
            year: pick([null, 1974, 1988]),
            sung: pick([null, true, false]),
            langs: pick([<String>[], ['it'], ['it', 'en']]),
          ),
    };
    final rows = countSongs(tracks: tracks, genresOf: genresOf, picks: const {}, sounds: sounds);
    for (var i = 0; i < 200; i++) {
      final slot = _slot(
        prefer: some(['Rock', 'Soul']),
        avoid: some(['Jazz']),
        filters: DaylistFilters(
          bpmMax: pick([null, 120]),
          levels: some([0, 1, 2]),
          decades: some([1970, 1980]),
          sung: pick([null, null, true]),
          langs: some(['it', 'en']),
          includeUnknown: some(DaylistFilter.values),
        ),
      );
      final drawn = DaylistBuilder.suitable(
        slot: slot,
        library: tracks,
        sounds: sounds,
        genresOf: genresOf,
      );
      final r = countSuitable(rows, slot);
      expect([for (final s in r.songs) s.id], [for (final t in drawn) t.id], reason: 'set $i');
      expect(r.count.suitable, drawn.length);
    }
  });

  test('one pass equals a naive recount on 200 random filter sets', () {
    final rnd = Random(7);
    T pick<T>(List<T> of) => of[rnd.nextInt(of.length)];
    Set<T> some<T>(List<T> of) => {
      for (final v in of)
        if (rnd.nextInt(4) == 0) v,
    };
    final songs = [
      for (var i = 0; i < 300; i++)
        _song(
          bpm: pick([null, 60, 90, 90.5, 120, 180]),
          level: pick([null, 0, 1, 2]),
          year: pick([null, 1974, 1988, 2015]),
          sung: pick([null, true, false]),
          langs: pick([<String>[], ['it'], ['en'], ['it', 'en']]),
          genres: pick([['rock'], ['pop'], <String>[]]),
          key: 'k${rnd.nextInt(200)}',
        ),
    ];
    for (var i = 0; i < 200; i++) {
      final slot = _slot(
        prefer: some(['rock', 'pop']),
        avoid: some(['pop']),
        filters: DaylistFilters(
          bpmMin: pick([null, null, 90]),
          bpmMax: pick([null, null, 120]),
          levels: some([0, 1, 2]),
          decades: some([1970, 1980, 2010]),
          sung: pick([null, null, true, false]),
          langs: some(['it', 'en']),
          includeUnknown: some(DaylistFilter.values),
        ),
      );
      Set<String> naive(DaylistFilters f) => {
        for (final s in songs)
          if (!s.taste.any(slot.avoid.contains) &&
              (slot.prefer.isEmpty || s.taste.any(slot.prefer.contains)) &&
              !f.match(s.sound).out &&
              f.match(s.sound).missing.isEmpty)
            s.key,
      };
      final r = countSuitable(songs, slot);
      final all = naive(slot.filters);
      expect(r.count.suitable, all.length, reason: 'set $i');
      expect({for (final s in r.songs) s.key}, all);
      for (final f in DaylistFilter.values) {
        expect(r.count.without[f], naive(slot.filters.without(f)).length, reason: 'set $i without ${f.name}');
      }
    }
  });

  test('«included»: the suitable songs with no value, in only thanks to «include», once per key', () {
    final songs = [
      for (var i = 0; i < 10; i++) _song(bpm: 80, level: 0),
      for (var i = 0; i < 4; i++) _song(),
      _song(key: 'twin', level: 0),
      _song(key: 'twin', level: 0),
      // A copy with the value keeps this key in without «include».
      _song(key: 'full', level: 0),
      _song(key: 'full', bpm: 80, level: 0),
    ];
    const both = DaylistFilters(bpmMax: 90, levels: {0});
    final one = _count(songs, both.copyWith(includeUnknown: {DaylistFilter.tempo})).count;
    // The four lack the level too: still out.
    expect((one.suitable, one.included[DaylistFilter.tempo], one.included[DaylistFilter.intensity]), (12, 1, 0));
    final all = _count(songs, both.copyWith(includeUnknown: {DaylistFilter.tempo, DaylistFilter.intensity})).count;
    expect((all.suitable, all.included[DaylistFilter.tempo], all.included[DaylistFilter.intensity]), (16, 5, 4));
    expect(_count(songs, both).count.included.values.every((n) => n == 0), isTrue);
  });

  test('a computed genre counts as in the draw', () {
    final tracks = [for (var i = 1; i <= 3; i++) track(i, 'Raw')];
    const picks = {1: (genre: 'jazz', style: null, genreName: null, styleName: null)};
    final slot = _slot(prefer: {'jazz'});
    final rows = countSongs(tracks: tracks, genresOf: const {}, picks: picks, sounds: const {});
    expect(countSuitable(rows, slot).count.suitable, 1);
    expect(DaylistBuilder.suitable(slot: slot, library: tracks, picks: picks).map((t) => t.id), [1]);
  });
}
