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

  test('an excluded track is out of the groups (D-1047)', () async {
    final ids = await listen(5, _ms(2025, 12, 2));
    expect(await history.yearAgo(DateTime(2026, 12, 2)), hasLength(1));
    await (db.update(db.tracks)..where((t) => t.id.equals(ids.first)))
        .write(const TracksCompanion(excludeFromStats: Value(true)));
    expect(await history.yearAgo(DateTime(2026, 12, 2)), isEmpty);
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

  int at(DateTime d) => d.millisecondsSinceEpoch;

  /// 5 tracks, one play each at [d]; true when yearAgo(now) shows them.
  Future<bool> shows(DateTime d, DateTime now) async {
    await db.delete(db.plays).go();
    await listen(5, at(d));
    return (await history.yearAgo(now)).isNotEmpty;
  }

  test('the edges are exact: start inclusive, end exclusive, to the millisecond', () async {
    final now = DateTime(2026, 12, 2);
    expect(await shows(DateTime(2025, 11, 29), now), isTrue, reason: 'day - 3 00:00:00.000');
    expect(await shows(DateTime(2025, 11, 28, 23, 59, 59, 999), now), isFalse);
    expect(await shows(DateTime(2025, 12, 5, 23, 59, 59, 999), now), isTrue, reason: 'last ms of day + 3');
    expect(await shows(DateTime(2025, 12, 6), now), isFalse, reason: 'day + 4 00:00:00.000 is out');
  });

  test('29 February: in a year without it the window is Feb 26 to Mar 4', () async {
    final now = DateTime(2028, 2, 29);
    expect(await shows(DateTime(2027, 2, 26), now), isTrue);
    expect(await shows(DateTime(2027, 2, 25, 23, 59), now), isFalse);
    expect(await shows(DateTime(2027, 3, 4, 23, 59), now), isTrue);
    expect(await shows(DateTime(2027, 3, 5), now), isFalse);
  });

  test('around a daylight-saving change the window still spans whole local days', () async {
    final now = DateTime(2026, 3, 30); // Europe/Rome springs forward on 29 March
    expect(await shows(DateTime(2025, 3, 27), now), isTrue);
    expect(await shows(DateTime(2025, 3, 26, 23, 59), now), isFalse);
    expect(await shows(DateTime(2025, 4, 2, 23, 59), now), isTrue);
    expect(await shows(DateTime(2025, 4, 3), now), isFalse);
  });

  test('the first listens in early January are found when today is at the end of December', () async {
    await listen(5, at(DateTime(2025, 1, 2, 12)));
    final g = await history.yearAgo(DateTime(2026, 12, 30));
    expect(g.single.yearsAgo, 2);
    expect(g.single.tracks, hasLength(5));
  });

  test('listens of this year are never a group; a first listen this year gives nothing and does not throw', () async {
    await listen(5, at(DateTime(2026, 12, 1, 12)));
    expect(await history.yearAgo(DateTime(2026, 12, 2)), isEmpty);
  });

  test('hidden and missing tracks do not count', () async {
    final ids = await listen(5, _ms(2025, 12, 2));
    await (db.update(db.tracks)..where((t) => t.id.equals(ids[0]))).write(const TracksCompanion(ignored: Value(true)));
    expect(await history.yearAgo(DateTime(2026, 12, 2)), isEmpty);
    await (db.update(db.tracks)..where((t) => t.id.equals(ids[0]))).write(const TracksCompanion(ignored: Value(false), missing: Value(true)));
    expect(await history.yearAgo(DateTime(2026, 12, 2)), isEmpty);
  });

  test('equal plays: the older track id first', () async {
    final ids = await listen(5, _ms(2025, 12, 2));
    final g = await history.yearAgo(DateTime(2026, 12, 2));
    expect([for (final t in g.single.tracks) t.id], ids);
  });
}
