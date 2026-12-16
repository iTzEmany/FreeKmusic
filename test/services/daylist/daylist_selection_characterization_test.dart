// Characterization of how the daylist picks today's own songs (task 230.3).
// Green on the current code; phase 231 (F-1515/F-1516, D-1060) changes it.
import 'dart:math';

import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/core/daylist/mood_table.dart';
import 'package:codecore/services/daylist/daylist_builder.dart';
import 'package:flutter_test/flutter_test.dart';

import 'daylist_builder_test.dart' show cand, track;

final _night = DateTime(2026, 11, 9, 22, 30); // slot 5: avoids metal, punk
const _genres = ['lo-fi', 'jazz', 'soul'];

// Tracks 1..90 pass the slot; track i has 91-i plays at night (graded, no
// ties). 200..209 are metal (avoided) with the most plays of all.
final _lib = [
  for (var i = 1; i <= 90; i++) track(i, _genres[i % 3]),
  for (var i = 200; i < 210; i++) track(i, 'metal'),
];
final _plays = [
  for (var i = 1; i <= 90; i++)
    for (var k = 0; k < 91 - i; k++)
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

Future<DaylistResult> _build(
  List<dynamic> lib, {
  int seed = 7,
  DateTime? now,
  bool suggest = true,
}) => DaylistBuilder().build(
  DaylistInputs(
    config: DaylistConfig.defaults(),
    moods: MoodTable.defaults(),
    now: () => now ?? _night,
    random: Random(seed),
    library: lib.cast(),
    plays: _plays,
    suggest: suggest ? _fake() : null,
  ),
);

List<int> _ownIds(DaylistResult r) => [
  for (final i in r.items)
    if (i.track != null) i.track!.id,
];

void main() {
  test('invariants: 50 entries, 15 suggested, no duplicates, no avoided genre', () async {
    final r = await _build(_lib);
    expect(r.items.length, 50);
    expect(r.items.where((i) => i.suggestion != null).length, 15);
    final ids = [
      for (final i in r.items) i.track?.id.toString() ?? i.suggestion!.result.id,
    ];
    expect(ids.toSet().length, 50);
    expect(_ownIds(r).where((id) => id >= 200), isEmpty);
  });

  test('minimum 15: 14 songs make no daylist, 15 do', () async {
    final few = await _build(_lib.take(14).toList(), suggest: false);
    expect(few.tooFew, isTrue);
    expect(few.items, isEmpty);
    final ok = await _build(_lib.take(15).toList(), suggest: false);
    expect(ok.tooFew, isFalse);
    expect(ok.items.length, 15);
  });

  // ribaltato da F-1515/F-1516 nella fase 231 (flips in phase 231): today no variety is applied.
  test('today the own part is exactly the top-N and the seeds the first 5', () async {
    final seen = <List<int>>[];
    final base = _fake();
    final r = await DaylistBuilder().build(
      DaylistInputs(
        config: DaylistConfig.defaults(),
        moods: MoodTable.defaults(),
        now: () => _night,
        random: Random(7),
        library: _lib,
        plays: _plays,
        suggest: (s, w, a, q) {
          seen.add([for (final t in s) t.id]);
          return base(s, w, a, q);
        },
      ),
    );
    expect(seen.single, [1, 2, 3, 4, 5]);
    // 35 own songs (50 - 15 suggested): the 35 most played, in rank order.
    expect(_ownIds(r), [for (var i = 1; i <= 35; i++) i]);
  });

  test('two consecutive daylists almost coincide (baseline overlap)', () async {
    final a = _ownIds(await _build(_lib, seed: 7));
    final b = _ownIds(
      await _build(_lib, seed: 8, now: _night.add(const Duration(days: 1))),
    );
    final overlap = a.toSet().intersection(b.toSet()).length / a.length;
    // Phase 231 (D-1060) must bring this to at most 0.30.
    expect(overlap, 1.0);
  });
}
