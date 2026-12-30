// Characterization of what a daylist of a graded library keeps (task 230.3).
import 'dart:math';

import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/services/daylist/daylist_builder.dart';
import 'package:codecore/services/online/catalog/ytm_radio_parser.dart';
import 'package:codecore/services/shuffle_plus/suggestion_pool.dart';
import 'package:flutter_test/flutter_test.dart';

import 'daylist_builder_test.dart' show cand, track;

final _night = DateTime(2026, 11, 9, 22, 30); // slot 5: avoids metal, punk
const _genres = ['lo-fi', 'jazz', 'soul'];

// Tracks 1..90 pass the slot; 200..209 are metal (avoided).
final _lib = [
  for (var i = 1; i <= 90; i++) track(i, _genres[i % 3]),
  for (var i = 200; i < 210; i++) track(i, 'metal'),
];

DaylistSuggest _fake() => (seeds, want, accept, inQueue) async* {
  var n = 0;
  for (var i = 0; i < 100 && n < want; i++) {
    final c = SuggestionCandidate(
      cand('s$i', 'New $i').result,
      seeds[i % seeds.length].title,
      RadioKind.song,
    );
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
    now: () => now ?? _night,
    random: Random(seed),
    library: lib.cast(),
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
}
