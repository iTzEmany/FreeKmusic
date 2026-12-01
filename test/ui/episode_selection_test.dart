import 'package:codecore/providers/episode_selection_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const a = EpisodeId(1), b = EpisodeId(2), c = EpisodeId(3), d = EpisodeId(4);
  test('toggle keeps the order of the picks and empties to inactive', () {
    final s = EpisodeSelection.empty.toggle(c).toggle(a);
    expect(s.ids.toList(), [c, a]);
    expect(s.toggle(c).toggle(a).active, isFalse);
  });
  test('range follows the shown list from the anchor, either way', () {
    final s = EpisodeSelection.empty.toggle(b).selectRange([a, b, c, d], d);
    expect(s.ids, {b, c, d});
    expect(EpisodeSelection.empty.toggle(c).selectRange([a, b, c, d], a).ids, {
      c,
      b,
      a,
    });
  });
  test('what a filter hides leaves the selection', () {
    final s = EpisodeSelection.empty.selectAll([a, b, c]).retainWhere({b});
    expect(s.ids, {b});
    expect(s.retainWhere({d}).active, isFalse);
  });
}
