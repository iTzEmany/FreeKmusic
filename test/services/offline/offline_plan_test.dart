import 'package:codecore/services/offline/offline_plan.dart';
import 'package:flutter_test/flutter_test.dart';

const mb = 1 << 20;
OfflineCandidate c(String id, int source, {int size = 50}) =>
    OfflineCandidate(streamKey: 'youtube:$id', estBytes: size * mb, source: source);

OfflinePlan plan({
  List<OfflineCandidate> fav = const [],
  List<OfflineCandidate> day = const [],
  List<OfflineCandidate> rec = const [],
  List<OfflineCandidate> pl = const [],
  Map<String, int> present = const {},
  Set<String> inLibrary = const {},
  int cap = 1000,
  int free = 100000,
}) => planOffline(
  favorites: fav,
  daylist: day,
  recent: rec,
  playlists: pl,
  present: present,
  inLibrary: inLibrary,
  capBytes: cap * mb,
  freeBytes: free * mb,
);

List<String> keys(OfflinePlan p) => [for (final c in p.toFetch) c.streamKey];

void main() {
  test('a song that is a library download is never kept nor fetched in the area: one file only (F-1013)', () {
    final p = plan(
      fav: [c('aaaaaaaaaaa', 0), c('bbbbbbbbbbb', 0)],
      pl: [c('aaaaaaaaaaa', 3)],
      present: {'youtube:aaaaaaaaaaa': 50 * mb},
      inLibrary: {'youtube:aaaaaaaaaaa'},
    );
    expect(keys(p), ['youtube:bbbbbbbbbbb']);
    expect(p.keep, isNot(contains('youtube:aaaaaaaaaaa')), reason: 'the reconcile then drops the area copy');
  });

  test('union without duplicates, first list wins, only tracks without a file', () {
    final p = plan(
      fav: [c('aaaaaaaaaaa', 0)],
      day: [c('aaaaaaaaaaa', 1), c('bbbbbbbbbbb', 1)],
      rec: [c('ccccccccccc', 2)],
      pl: [c('bbbbbbbbbbb', 3), c('ddddddddddd', 3)],
      present: {'youtube:ccccccccccc': 50 * mb},
    );
    expect(keys(p), ['youtube:aaaaaaaaaaa', 'youtube:bbbbbbbbbbb', 'youtube:ddddddddddd']);
    expect(p.toFetch.first.source, 0);
    expect(p.keep, contains('youtube:ccccccccccc'));
  });

  test('a playlist marked enters, unmarked leaves (its key is not kept)', () {
    final on = plan(pl: [c('ddddddddddd', 3)]);
    expect(on.keep, {'youtube:ddddddddddd'});
    expect(plan().keep, isEmpty);
  });

  test('cap 100 MB with 150 MB of lists: favourites first, then the rest up to the cap', () {
    final p = plan(fav: [c('aaaaaaaaaaa', 0)], day: [c('bbbbbbbbbbb', 1)], pl: [c('ddddddddddd', 3)], cap: 100);
    expect(keys(p), ['youtube:aaaaaaaaaaa', 'youtube:bbbbbbbbbbb']);
    expect(p.keep, isNot(contains('youtube:ddddddddddd')));
  });

  test('present files count against the cap; over it they are not kept', () {
    final p = plan(
      fav: [c('aaaaaaaaaaa', 0), c('bbbbbbbbbbb', 0)],
      present: {'youtube:aaaaaaaaaaa': 50 * mb, 'youtube:bbbbbbbbbbb': 50 * mb},
      cap: 60,
    );
    expect(p.keep, {'youtube:aaaaaaaaaaa'});
    expect(p.toFetch, isEmpty);
  });

  test('free space under the margin: nothing to fetch, present files stay', () {
    final p = plan(
      fav: [c('aaaaaaaaaaa', 0), c('bbbbbbbbbbb', 0)],
      present: {'youtube:aaaaaaaaaaa': 50 * mb},
      free: 520,
    );
    expect(p.toFetch, isEmpty); // 20 MB of room is not enough for 50 MB
    expect(p.keep, {'youtube:aaaaaaaaaaa'});
  });

  test('present files count with their real bytes, not the estimate', () {
    final p = plan(
      fav: [c('aaaaaaaaaaa', 0), c('bbbbbbbbbbb', 0)],
      present: {'youtube:aaaaaaaaaaa': 70 * mb},
      cap: 100,
    );
    expect(p.keep, {'youtube:aaaaaaaaaaa'}); // 70 + 50 > 100
    expect(p.toFetch, isEmpty);
  });

  test('greedy: a later smaller candidate still fits after one that does not', () {
    final q = plan(fav: [c('aaaaaaaaaaa', 0, size: 80)], rec: [c('bbbbbbbbbbb', 2, size: 10)], cap: 85);
    expect(q.keep, {'youtube:aaaaaaaaaaa'});
    final r = plan(fav: [c('aaaaaaaaaaa', 0, size: 90)], rec: [c('bbbbbbbbbbb', 2, size: 10)], cap: 85);
    expect(keys(r), ['youtube:bbbbbbbbbbb']);
  });

  test('a present file over the cap by its real bytes is dropped although its estimate fits', () {
    final q = plan(fav: [c('aaaaaaaaaaa', 0, size: 10)], present: {'youtube:aaaaaaaaaaa': 120 * mb}, cap: 100);
    expect(q.keep, isEmpty);
    expect(q.toFetch, isEmpty);
  });
}
