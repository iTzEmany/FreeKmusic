import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

int _ms(int y, int m, int d) => DateTime(y, m, d, 12).millisecondsSinceEpoch;

void main() {
  late AppDatabase db;
  late PlayHistoryRepository history;
  var n = 0;

  Future<int> track({int kind = 0}) async => db
      .into(db.tracks)
      .insert(
        TracksCompanion.insert(
          path: '/m/${n++}.mp3',
          title: 'S$n',
          albumKey: 'k',
          format: 'mp3',
          sizeBytes: 1,
          mtimeMs: 1,
          addedAt: 1,
          kind: Value(kind),
        ),
      );

  /// [count] new music tracks, each played once at [at].
  Future<List<int>> listen(int count, int at) async {
    final ids = <int>[];
    for (var i = 0; i < count; i++) {
      final id = await track();
      ids.add(id);
      await history.start(id, at);
    }
    return ids;
  }

  setUp(() {
    n = 0;
    db = AppDatabase(NativeDatabase.memory());
    history = PlayHistoryRepository(db);
  });
  tearDown(() => db.close());

  test('two years, two groups, newest year first', () async {
    await listen(5, _ms(2025, 11, 28));
    await listen(6, _ms(2024, 12, 1));
    final g = await history.yearAgo(DateTime(2026, 12, 1));
    expect(g.map((e) => e.yearsAgo), [1, 2]);
    expect(g.map((e) => e.tracks.length), [5, 6]);
  });

  test('fewer than 5 tracks: no group; most played first', () async {
    await listen(4, _ms(2025, 12, 2));
    expect(await history.yearAgo(DateTime(2026, 12, 2)), isEmpty);
    final ids = await listen(5, _ms(2025, 12, 3));
    await history.start(ids[3], _ms(2025, 12, 4));
    await history.start(ids[3], _ms(2025, 12, 4));
    final g = await history.yearAgo(DateTime(2026, 12, 2));
    expect(g.single.tracks.first.id, ids[3]);
  });

  test('streaming tracks do not count; outside the window neither', () async {
    await listen(4, _ms(2025, 12, 2));
    await history.start(await track(kind: 2), _ms(2025, 12, 2));
    await listen(1, _ms(2025, 12, 10)); // day + 8: out
    expect(await history.yearAgo(DateTime(2026, 12, 2)), isEmpty);
  });

  test('window is [day - 3, day + 4)', () async {
    await listen(5, _ms(2025, 11, 29)); // day - 3: in
    expect((await history.yearAgo(DateTime(2026, 12, 2))).length, 1);
    await db.delete(db.plays).go();
    await listen(5, _ms(2025, 12, 6)); // day + 4: out
    expect(await history.yearAgo(DateTime(2026, 12, 2)), isEmpty);
  });

  test('year end and 29 February', () async {
    await listen(5, _ms(2024, 12, 31)); // 1 Jan 2026 - 1 year, - 3 days
    expect((await history.yearAgo(DateTime(2026, 1, 2))).length, 1);
    await db.delete(db.plays).go();
    // 2028-02-29 in a leap year; 2027 has no 29 Feb: the window is normalised.
    await listen(5, _ms(2027, 3, 2));
    expect((await history.yearAgo(DateTime(2028, 2, 29))).length, 1);
  });
}
