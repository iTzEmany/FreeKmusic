import 'dart:io';

import 'package:codecore/core/daylist/daylist_filters.dart';
import 'package:flutter_test/flutter_test.dart';

SongSound _s({double? bpm, int? level, int? year, bool? sung, List<String> langs = const []}) =>
    (bpm: bpm, level: level, year: year, sung: sung, langs: langs);

bool _passes(DaylistFilters f, SongSound s) {
  final m = f.match(s);
  return !m.out && m.missing.isEmpty;
}

void main() {
  const full = DaylistFilters(
    bpmMin: 90,
    bpmMax: 120,
    levels: {0, 2},
    decades: {1970, 2010},
    sung: true,
    langs: {'it', 'en'},
    includeUnknown: {DaylistFilter.tempo, DaylistFilter.era},
  );
  const json = {
    'bpmMin': 90,
    'bpmMax': 120,
    'levels': [0, 2],
    'decades': [1970, 2010],
    'voice': 'sung',
    'langs': ['en', 'it'],
    'includeUnknown': ['era', 'tempo'],
  };

  test('round trip, the empty one writes nothing', () {
    expect(full.toJson(), json);
    expect(DaylistFilters.fromJson(json), full);
    expect(DaylistFilters.fromJson(json).hashCode, full.hashCode);
    expect(const DaylistFilters().toJson(), isEmpty);
  });

  test('a bad field alone is empty, the others stay', () {
    for (final key in json.keys) {
      final back = DaylistFilters.fromJson({...json, key: 'junk'}).toJson();
      expect(back, {...json}..remove(key), reason: key);
    }
    expect(DaylistFilters.fromJson('junk'), const DaylistFilters());
    expect(DaylistFilters.fromJson(null), const DaylistFilters());
  });

  test('all filters must pass, one choice inside a filter is enough', () {
    const f = DaylistFilters(decades: {1970, 1980}, langs: {'it'});
    expect(_passes(f, _s(year: 1989, langs: ['it'])), isTrue);
    expect(_passes(f, _s(year: 1989, langs: ['en'])), isFalse);
    expect(_passes(f, _s(year: 1990, langs: ['it'])), isFalse);
  });

  test('tempo compares the rounded BPM, bounds included, a null bound is no limit', () {
    const fast = DaylistFilters(bpmMin: 120), slow = DaylistFilters(bpmMax: 90);
    expect(_passes(fast, _s(bpm: 210)), isTrue);
    expect(_passes(fast, _s(bpm: 119.6)), isTrue);
    expect(_passes(fast, _s(bpm: 119.4)), isFalse);
    expect(_passes(slow, _s(bpm: 59)), isTrue);
    expect(_passes(slow, _s(bpm: 90.4)), isTrue);
    expect(_passes(slow, _s(bpm: 90.5)), isFalse);
  });

  test('intensity, voice and a song in two languages', () {
    expect(_passes(const DaylistFilters(levels: {0, 2}), _s(level: 2)), isTrue);
    expect(_passes(const DaylistFilters(levels: {0, 2}), _s(level: 1)), isFalse);
    expect(_passes(const DaylistFilters(sung: false), _s(sung: false)), isTrue);
    expect(_passes(const DaylistFilters(sung: false), _s(sung: true)), isFalse);
    final both = _s(langs: ['it', 'en']);
    expect(_passes(const DaylistFilters(langs: {'it'}), both), isTrue);
    expect(_passes(const DaylistFilters(langs: {'en'}), both), isTrue);
    expect(_passes(const DaylistFilters(langs: {'es'}), both), isFalse);
  });

  test('decades may have a gap', () {
    const f = DaylistFilters(decades: {1970, 2010});
    expect([1974, 1988, 2015].map((y) => _passes(f, _s(year: y))), [true, false, true]);
  });

  test('a missing value keeps the song out unless included; out and missing is out', () {
    const f = DaylistFilters(bpmMax: 90, sung: true);
    final known = f.match(_s(sung: true));
    expect(known.out, isFalse);
    expect(known.missing, {DaylistFilter.tempo});
    expect(_passes(f.copyWith(includeUnknown: {DaylistFilter.tempo}), _s(sung: true)), isTrue);
    final m = f.match(_s(sung: false));
    expect(m.out, isTrue);
    expect(m.missing, {DaylistFilter.tempo});
    // An off filter asks for nothing.
    expect(_passes(const DaylistFilters(), _s()), isTrue);
  });

  test('without switches one filter and its «include» off', () {
    for (final f in DaylistFilter.values) {
      final w = full.without(f);
      expect(w.active, full.active.difference({f}), reason: f.name);
      expect(w.includeUnknown, full.includeUnknown.difference({f}), reason: f.name);
    }
  });

  // R-403
  test('no mood string is left in the translations', () {
    for (final lang in ['it', 'en', 'de', 'es', 'fr', 'pt']) {
      expect(File('lib/l10n/app_$lang.arb').readAsStringSync(), isNot(contains('daylistMood')), reason: lang);
    }
  });

  test('crossed tempo bounds are no bounds', () {
    expect(DaylistFilters.fromJson({'bpmMin': 150, 'bpmMax': 90, 'levels': [1]}), const DaylistFilters(levels: {1}));
  });

  test('a year of 0 or less is no year; a tempo bound outside the slider is no bound', () {
    const era = DaylistFilters(decades: {1970}, includeUnknown: {DaylistFilter.era});
    for (final y in [0, -1]) {
      final m = era.match((bpm: null, level: null, year: y, sung: null, langs: const []));
      expect(m.out, isFalse, reason: '$y');
      expect(m.missing, isEmpty, reason: '$y');
    }
    final f = DaylistFilters.fromJson({'bpmMin': -5, 'bpmMax': 9999});
    expect(f.active, isEmpty);
    final edge = DaylistFilters.fromJson({'bpmMin': 60, 'bpmMax': 200});
    expect((edge.bpmMin, edge.bpmMax), (60, 200));
  });
}
