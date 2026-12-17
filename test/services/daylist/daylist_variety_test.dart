// Variety of the daylist (phase 231, decision «Soglia di varietà»): two
// consecutive daylists share at most 30% of their own songs, for every seed.
import 'dart:math';

import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/core/daylist/mood_table.dart';
import 'package:codecore/services/daylist/daylist_builder.dart';
import 'package:flutter_test/flutter_test.dart';

import 'daylist_builder_test.dart' show cand, track;

final _night = DateTime(2026, 11, 9, 22, 30); // slot 5: avoids metal, punk
const _genres = ['lo-fi', 'jazz', 'soul'];
const _seeds = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
const _maxOverlap = 0.30;

// Same data as the characterization test: tracks 1..90 with 91-i plays at
// night (graded); 200..209 are metal (avoided).
final _lib = [
  for (var i = 1; i <= 90; i++) track(i, _genres[i % 3]),
  for (var i = 200; i < 210; i++) track(i, 'metal'),
];

List<DaylistPlay> _plays({Set<int> extra = const {}}) => [
  for (var i = 1; i <= 90; i++)
    for (var k = 0; k < 91 - i + (extra.contains(i) ? 1 : 0); k++)
      (trackId: i, playedAt: DateTime(2026, 11, 1, 23)),
  for (var i = 200; i < 210; i++)
    for (var k = 0; k < 200; k++)
      (trackId: i, playedAt: DateTime(2026, 11, 1, 23)),
];

DaylistSuggest _fake() => (seeds, want, accept, inQueue) async* {
  var n = 0;
  for (var i = 0; i < 100 && n < want; i++) {
    final c = cand('s$i', seeds[i % seeds.length].artist!);
    if (inQueue(c.result.id) || !accept(c)) continue;
    n++;
    yield c;
  }
};

Future<Set<int>> _daylist(
  int seed, {
  List<Set<int>> recent = const [],
  Set<int> listened = const {},
  bool suggest = true,
}) async {
  final r = await DaylistBuilder().build(
    DaylistInputs(
      config: DaylistConfig.defaults(),
      moods: MoodTable.defaults(),
      now: () => _night,
      random: Random(seed),
      library: _lib,
      plays: _plays(extra: listened),
      suggest: suggest ? _fake() : null,
      recent: recent,
    ),
  );
  return {
    for (final i in r.items)
      if (i.track != null) i.track!.id,
  };
}

double _overlap(Set<int> a, Set<int> b) => a.intersection(b).length / a.length;

void main() {
  test('consecutive daylists share at most 30%, for every seed', () async {
    for (final seed in _seeds) {
      final a = await _daylist(seed);
      final b = await _daylist(seed + 100, recent: [a]);
      expect(_overlap(a, b), lessThanOrEqualTo(_maxOverlap), reason: 'seed $seed');
    }
  });

  test('after listening to the first (+1 play each) the second stays under 30%', () async {
    for (final seed in _seeds) {
      final a = await _daylist(seed);
      final b = await _daylist(seed + 100, recent: [a], listened: a);
      expect(_overlap(a, b), lessThanOrEqualTo(_maxOverlap), reason: 'seed $seed');
    }
  });

  // Without suggestions the 90 songs fill all 50 places: 20% is the least possible (seen at 32-46% on a phone).
  for (final suggest in [true, false]) {
  test('a chain of 8 daylists with 5 kept sets: every step under 30%, ${suggest ? 'with' : 'without'} suggestions', () async {
    for (final seed in _seeds) {
      final recent = <Set<int>>[];
      var listened = <int>{};
      for (var step = 0; step < 8; step++) {
        final d = await _daylist(seed * 1000 + step, recent: recent, listened: listened, suggest: suggest);
        if (recent.isNotEmpty) {
          expect(
            _overlap(recent.first, d),
            lessThanOrEqualTo(_maxOverlap),
            reason: 'seed $seed step $step',
          );
        }
        recent.insert(0, d);
        if (recent.length > 5) recent.removeLast();
        listened = {...listened, ...d};
      }
    }
  });
  }

  test('over 10 seeds the union of own songs is at least twice one daylist', () async {
    final all = [for (final s in _seeds) await _daylist(s)];
    final union = {for (final d in all) ...d};
    expect(union.length, greaterThanOrEqualTo(2 * all.first.length));
  });
}
