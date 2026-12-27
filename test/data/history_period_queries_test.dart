// F-1682..F-1685, F-1766, F-1768, F-1800: the history by local period, in blocks. Fixed days, built with local
// `DateTime`, so they hold in any zone; with `TZ=Europe/Rome` they also cross the two clock changes of 2026.
import 'dart:async';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/history_queries.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_kinds.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/history_providers.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir.dart';

class _Reads extends QueryInterceptor {
  int queries = 0, rows = 0;
  bool fail = false;

  /// While set, the reads of the history wait for it.
  Completer<void>? gate;

  @override
  Future<List<Map<String, Object?>>> runSelect(QueryExecutor e, String sql, List<Object?> args) async {
    if (sql.contains('plays')) await gate?.future;
    if (fail && sql.contains('plays')) throw StateError('disk');
    final r = await super.runSelect(e, sql, args);
    if (sql.contains('plays')) {
      queries++;
      rows += r.length;
    }
    return r;
  }
}

int _ms(DateTime d) => d.millisecondsSinceEpoch;

void main() {
  late _Reads reads;
  late AppDatabase db;
  late HistoryQueries history;

  setUp(() async {
    reads = _Reads();
    db = track(AppDatabase(NativeDatabase.memory().interceptWith(reads)));
    history = HistoryQueries(db);
    await db.batch((b) => b.insertAll(db.tracks, [
          for (final (i, title) in const [(1, 'Alba'), (2, 'Città'), (3, 'Mare')])
            TracksCompanion.insert(
                id: Value(i), path: '/m/$i.mp3', title: title, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1),
        ]));
  });

  Future<void> listen(DateTime at, {int track = 1, int ms = 1000}) =>
      db.into(db.plays).insert(PlaysCompanion.insert(trackId: track, playedAt: _ms(at), msPlayed: Value(ms)));

  test('days and months are local calendar ones, at every edge', () async {
    final edges = [
      DateTime(2026, 1, 31, 23, 59, 59, 999),
      DateTime(2026, 2, 1),
      DateTime(2028, 2, 29, 12),
      DateTime(2026, 12, 31, 23, 59, 59, 999),
      DateTime(2027, 1, 1),
      // The nights of the clock change in Europe/Rome: a day of 23 hours and one of 25.
      DateTime(2026, 3, 29),
      DateTime(2026, 3, 29, 23, 59, 59, 999),
      DateTime(2026, 3, 30),
      DateTime(2026, 10, 25),
      DateTime(2026, 10, 25, 2, 30),
      DateTime(2026, 10, 25, 2, 30).add(const Duration(hours: 1)),
      DateTime(2026, 10, 25, 23, 59, 59, 999),
      DateTime(2026, 10, 26),
    ];
    for (final at in edges) {
      await listen(at);
    }
    final months = <(int, int)>{for (final d in edges) (d.year, d.month)};
    for (final (y, m) in months) {
      final expected = <DateTime, DayTotal>{};
      for (final d in edges.where((d) => d.year == y && d.month == m)) {
        final day = DateTime(d.year, d.month, d.day), n = (expected[day]?.plays ?? 0) + 1;
        expected[day] = (plays: n, ms: n * 1000);
      }
      expect(await history.bucketsOf(DateTime(y, m)), expected, reason: '$y-$m');
    }
    expect(await history.monthsOf(2026), [1, 1, 3, 0, 0, 0, 0, 0, 0, 5, 0, 1]);
    expect(await history.monthsOf(2027), [1, ...List.filled(11, 0)]);
    expect(await history.first(), DateTime(2026, 1, 31, 23, 59, 59, 999));
  });

  test('an episode is neither listed, counted nor searched', () async {
    await listen(DateTime(2026, 5, 2), track: 1);
    await listen(DateTime(2026, 5, 3), track: 2);
    await (db.update(db.tracks)..where((t) => t.id.equals(2))).write(const TracksCompanion(kind: Value(kEpisodeKind)));
    expect((await history.page()).map((e) => e.track.id), [1]);
    expect((await history.bucketsOf(DateTime(2026, 5))).keys, [DateTime(2026, 5, 2)]);
    expect((await history.listenedTracks()).map((t) => t.id), [1]);
  });

  test('only what the history lists is counted: no missing or hidden track', () async {
    await listen(DateTime(2026, 5, 2), track: 1);
    await listen(DateTime(2026, 5, 2), track: 2);
    await listen(DateTime(2026, 5, 2), track: 3);
    await (db.update(db.tracks)..where((t) => t.id.equals(2))).write(const TracksCompanion(missing: Value(true)));
    await (db.update(db.tracks)..where((t) => t.id.equals(3))).write(const TracksCompanion(ignored: Value(true)));
    expect((await history.bucketsOf(DateTime(2026, 5)))[DateTime(2026, 5, 2)], (plays: 1, ms: 1000));
    expect((await history.page()).map((e) => e.track.id), [1]);
  });

  test('50,000 listens: each block is one query of 200 rows, and the blocks hold each listen once', () async {
    // Three listens at each instant: blocks cut them in the middle.
    await db.batch((b) => b.insertAll(db.plays, [
          for (var i = 0; i < 50000; i++) PlaysCompanion.insert(trackId: 1 + i % 3, playedAt: 1000 * (i ~/ 3 + 1)),
        ]));
    reads
      ..queries = 0
      ..rows = 0;
    final seen = <int>{};
    HistoryCursor? cursor;
    var blocks = 0, last = 1 << 60;
    while (true) {
      final page = await history.page(before: cursor);
      expect(page.length, lessThanOrEqualTo(kHistoryBlock));
      if (page.isEmpty) break;
      blocks++;
      for (final e in page) {
        expect(e.play.playedAt, lessThanOrEqualTo(last));
        last = e.play.playedAt;
        seen.add(e.play.id);
      }
      cursor = historyCursorOf(page.last);
      if (page.length < kHistoryBlock) break;
    }
    expect((seen.length, blocks), (50000, 250));
    expect((reads.queries, reads.rows), (251, 50000), reason: '250 full blocks and the empty one that ends them');
  });

  test('a block walks plays_at and sorts nothing', () async {
    for (final sql in [historyPageSql(), historyPageSql(before: true), historyPageSql(before: true, trackIds: [1, 2])]) {
      final plan = await db.customSelect('EXPLAIN QUERY PLAN $sql LIMIT 200', variables: [
        if (sql.contains('?')) ...[Variable.withInt(5000), Variable.withInt(1)],
      ]).get();
      final text = plan.map((r) => r.read<String>('detail')).join(' | ');
      expect(text, contains('plays_at'));
      expect(text, isNot(contains('TEMP B-TREE')));
    }
  });

  group('the block notifier', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db), historyDebounceProvider.overrideWithValue(Duration.zero)],
        retry: (_, _) => null,
      );
      addTearDown(container.dispose);
    });

    /// The first state that satisfies [test]: no waiting on time.
    Future<HistoryBlocks> until(bool Function(HistoryBlocks) test) async {
      final done = Completer<HistoryBlocks>();
      final sub = container.listen(historyBlocksProvider, (_, next) {
        final v = next.value;
        if (v != null && test(v) && !done.isCompleted) done.complete(v);
      }, fireImmediately: true);
      final value = await done.future;
      sub.close();
      return value;
    }

    HistoryBlocksNotifier notifier() => container.read(historyBlocksProvider.notifier);

    Future<void> fill(int n) => db.batch((b) => b.insertAll(db.plays, [
          for (var i = 1; i <= n; i++) PlaysCompanion.insert(trackId: 1 + i % 2, playedAt: i * 1000),
        ]));

    setUp(() => container.listen(historyBlocksProvider, (_, _) {}));

    test('one block per loadMore, a new listen on top and an edited track, without reading the listens again', () async {
      await fill(450);
      await until((h) => h.entries.length == 200);
      await notifier().loadMore();
      expect((await until((h) => h.entries.length == 400)).atEnd, isFalse);

      reads.rows = 0;
      await listen(DateTime.fromMillisecondsSinceEpoch(999000), track: 3);
      final added = await until((h) => h.entries.length == 401);
      expect(added.entries.first.track.id, 3);
      expect(reads.rows, 402, reason: '401 ids and the one new listen');

      await (db.update(db.tracks)..where((t) => t.id.equals(3))).write(const TracksCompanion(title: Value('Onda')));
      await until((h) => h.entries.first.track.title == 'Onda');

      await notifier().loadMore();
      final all = await until((h) => h.atEnd);
      expect(all.entries.map((e) => e.play.id).toSet(), hasLength(451));
    });

    test('a removed listen leaves the list and comes back to its place', () async {
      await fill(5);
      final before = await until((h) => h.entries.length == 5);
      final row = before.entries[2].play;
      await (db.delete(db.plays)..where((p) => p.id.equals(row.id))).go();
      await until((h) => h.entries.length == 4);
      await db.into(db.plays).insert(row);
      final back = await until((h) => h.entries.length == 5);
      expect(back.entries.map((e) => e.play.id), before.entries.map((e) => e.play.id));
    });

    test('a failed block keeps the rows and is read again only on retry', () async {
      await fill(250);
      await until((h) => h.entries.length == 200);
      reads.fail = true;
      await notifier().loadMore();
      final failed = await until((h) => h.moreError != null);
      expect(failed.entries, hasLength(200));
      reads.fail = false;
      await notifier().loadMore();
      expect(container.read(historyBlocksProvider).value!.entries, hasLength(200));
      await notifier().loadMore(retry: true);
      expect((await until((h) => h.entries.length == 250)).moreError, isNull);
    });

    test('jumps start from the end of the day or month, and go back in time', () async {
      for (final at in [DateTime(2026, 2, 27), DateTime(2026, 2, 28, 23, 59, 59, 999), DateTime(2026, 3, 1), DateTime(2026, 4, 2)]) {
        await listen(at);
      }
      await until((h) => h.entries.length == 4);
      await notifier().jumpToMonth(2026, 2);
      expect((await until((h) => h.until != null)).entries.map((e) => e.at.month), [2, 2]);
      await notifier().jumpToDay(DateTime(2026, 3, 1));
      expect((await until((h) => h.entries.length == 3)).entries.first.at, DateTime(2026, 3, 1));
      await notifier().toNewest();
      await until((h) => h.until == null && h.entries.length == 4);
    });

    test('search ignores accents, reads the listens of the matching tracks, and only the last text answers', () async {
      await listen(DateTime(2026, 5, 1), track: 1);
      await listen(DateTime(2026, 5, 2), track: 2);
      await until((h) => h.entries.length == 2);
      notifier()
        ..search('alb')
        ..search('citta');
      final found = await until((h) => h.query.isNotEmpty);
      expect(found.query, 'citta');
      expect(found.entries.map((e) => e.track.title), ['Città']);
      notifier().search('');
      await until((h) => h.query.isEmpty && h.entries.length == 2);
    });

    test('a listen moved to another track (its download is in) shows that track', () async {
      await (db.update(db.tracks)..where((t) => t.id.equals(1)))
          .write(const TracksCompanion(kind: Value(kStreamKind), path: Value('stream:abc')));
      await listen(DateTime(2026, 5, 1), track: 1);
      await until((h) => h.entries.firstOrNull?.track.id == 1);
      await StreamRowRepository(db).mergeStreamRow('abc', 2);
      final moved = await until((h) => h.entries.firstOrNull?.track.id != 1);
      expect((moved.entries.single.track.id, moved.entries.single.play.trackId), (2, 2));
    });

    test('when all that is loaded is hidden, the older listens are read', () async {
      await db.batch((b) => b.insertAll(db.plays, [
            for (var i = 0; i < 201; i++) PlaysCompanion.insert(trackId: i == 0 ? 2 : 1, playedAt: (i + 1) * 1000),
          ]));
      await until((h) => h.entries.length == 200);
      await (db.update(db.tracks)..where((t) => t.id.equals(1))).write(const TracksCompanion(ignored: Value(true)));
      final left = await until((h) => h.entries.length != 200);
      expect((left.entries.single.track.id, left.atEnd), (2, true));
    });

    test('a failed jump stays an error, with a block asked and a listen made meanwhile', () async {
      await fill(450);
      await until((h) => h.entries.length == 200);
      reads.fail = true;
      final jump = notifier().jumpToDay(DateTime(1970));
      await notifier().loadMore();
      await jump;
      expect(container.read(historyBlocksProvider).hasError, isTrue);
      reads.fail = false;
      final change = db.tableUpdates().first;
      await listen(DateTime(2026, 5, 1));
      await change;
      await notifier().loadMore(); // the jobs queued so far
      expect(container.read(historyBlocksProvider).hasError, isTrue);
      await notifier().reload();
      expect(container.read(historyBlocksProvider).requireValue.until, DateTime(1970, 1, 2));
    });

    test('a refresh in the background that fails keeps the list, and the next one catches up', () async {
      await fill(5);
      await until((h) => h.entries.length == 5);
      reads.fail = true;
      final change = db.tableUpdates().first;
      await listen(DateTime(2026, 5, 1));
      await change;
      await notifier().loadMore();
      final kept = container.read(historyBlocksProvider);
      expect((kept.hasError, kept.requireValue.entries.length), (false, 5));
      reads.fail = false;
      await listen(DateTime(2026, 5, 2));
      await until((h) => h.entries.length == 7);
    });

    test('a jump over a queued refresh does not stop the list from following', () async {
      await fill(3);
      await until((h) => h.entries.length == 3);
      final gate = reads.gate = Completer<void>();
      final first = notifier().toNewest(); // holds the queue
      final change = db.tableUpdates().first;
      await listen(DateTime(2026, 5, 1));
      await change;
      final second = notifier().toNewest();
      gate.complete();
      reads.gate = null;
      await first;
      await second;
      await listen(DateTime(2026, 5, 2));
      await until((h) => h.entries.length == 5);
    });

    test('the month and year providers follow the history', () async {
      await listen(DateTime(2026, 5, 2));
      final month = historyMonthProvider((y: 2026, m: 5));
      container.listen(month, (_, _) {});
      expect(await container.read(month.future), {DateTime(2026, 5, 2): (plays: 1, ms: 1000)});
      expect((await container.listen(historyYearProvider(2026).future, (_, _) {}).read())[4], 1);
      expect(await container.listen(historyFirstProvider.future, (_, _) {}).read(), DateTime(2026, 5, 2));
    });
  });
}
