import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/history_queries.dart';
import 'package:codecore/data/repositories/stats_queries.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/rules/rule_parser.dart';
import 'package:drift/drift.dart' show ApplyInterceptor, QueryExecutor, QueryInterceptor, Value, Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// 20 000 tracks and 100 000 listens over a year (docs fase 20.10): the recap
/// and the search with operators stay interactive. The recap is guarded by the
/// work it does (statements, rows, query plans), the rest by time budgets, with
/// a ×2 margin on a shared CI runner.
const _tracks = 20000;
const _plays = 100000;

Future<int> _ms(Future<Object?> Function() f) async {
  final sw = Stopwatch()..start();
  await f();
  return sw.elapsedMilliseconds;
}

/// Records each select: its SQL, its arguments and how many rows it returned.
class _Reads extends QueryInterceptor {
  final log = <({String sql, List<Object?> args, int rows})>[];

  @override
  Future<List<Map<String, Object?>>> runSelect(QueryExecutor executor, String statement, List<Object?> args) async {
    final rows = await executor.runSelect(statement, args);
    log.add((sql: statement, args: args, rows: rows.length));
    return rows;
  }
}

void main() {
  final reads = _Reads();
  // ×2 by default: the suite runs these next to a hundred other test files, so
  // the clock includes the neighbours. CODECORE_PERF_MARGIN=1 for a quiet run.
  final margin = int.tryParse(Platform.environment['CODECORE_PERF_MARGIN'] ?? '') ?? 2;
  late AppDatabase db;
  late TrackRepository repo;
  final year = DateTime.now().year;

  setUpAll(() async {
    db = AppDatabase(NativeDatabase.memory().interceptWith(reads));
    repo = TrackRepository(db);
    final genres = ['Rock', 'Jazz', 'Pop', 'Electronic', 'Classical', 'Folk'];
    await db.batch((b) {
      b.insertAll(db.tracks, [
        for (var i = 0; i < _tracks; i++)
          TracksCompanion.insert(
            path: '/m/${i % 500}/song $i.${i % 4 == 0 ? 'flac' : 'mp3'}',
            title: i % 17 == 0 ? 'Song $i (live)' : 'Song $i',
            artist: Value('Artist ${i % 500}'),
            album: Value('Album ${i % 2000}'),
            albumKey: 'artist ${i % 500}|album ${i % 2000}',
            genre: Value(genres[i % genres.length]),
            year: Value(1960 + i % 65),
            durationMs: Value(120000 + (i % 400) * 1000),
            format: i % 4 == 0 ? 'flac' : 'mp3',
            sizeBytes: 1000,
            mtimeMs: i,
            addedAt: DateTime.now().millisecondsSinceEpoch - (i % 900) * 86400000,
            playCount: Value(i % 13),
            isFavorite: Value(i % 11 == 0),
          ),
      ]);
    });
    final first = DateTime(year).millisecondsSinceEpoch;
    final span = DateTime(year + 1).millisecondsSinceEpoch - first;
    for (var start = 0; start < _plays; start += 5000) {
      await db.batch((b) {
        b.insertAll(db.plays, [
          for (var i = start; i < start + 5000; i++)
            PlaysCompanion.insert(
              trackId: 1 + (i * 7919) % _tracks,
              playedAt: first + (i * 315361 + (i * i % 7919) * 1000) % span,
              msPlayed: Value(60000 + (i % 240) * 1000),
            ),
        ]);
      });
    }
  });
  tearDownAll(() => db.close());

  // No clock here: a loaded runner made the old millisecond budgets fail. What
  // made the recap slow is checked instead: a statement per item, the listens
  // read one by one into Dart, or a walk of `plays` without an index.
  test('the yearly recap and the monthly one do bounded, indexed work', () async {
    final stats = StatsQueries(db);
    for (final (period, index) in [(StatsPeriod.year(year), 'plays_track'), (StatsPeriod.month(year, 6), 'plays_at')]) {
      reads.log.clear();
      final r = await stats.period(period);
      final log = [...reads.log];
      if (period.isYear) {
        expect(r.plays, _plays);
        expect(r.msPerBucket, hasLength(12));
        expect(r.msPerBucket.every((m) => m > 0), isTrue, reason: 'listens in every month');
      }
      expect(log.length, lessThanOrEqualTo(12), reason: 'statements, $index');
      for (final q in log) {
        expect(q.rows, lessThan(_plays ~/ 2), reason: 'rows returned by ${q.sql}');
        final plan = [
          for (final row in await db.customSelect('EXPLAIN QUERY PLAN ${q.sql}', variables: [for (final a in q.args) Variable(a)]).get())
            row.read<String>('detail'),
        ];
        // `p` is the alias of `plays`: each of its steps must name an index.
        final steps = plan.where((d) => RegExp(r'^(SCAN|SEARCH) (p|plays)\b').hasMatch(d));
        if (RegExp(r'\b(FROM|JOIN) plays\b').hasMatch(q.sql)) expect(steps, isNotEmpty, reason: 'alias of plays not recognised: ${q.sql}\n$plan');
        expect(steps.where((d) => !d.contains('INDEX')), isEmpty, reason: '${q.sql}\n$plan');
        // The rankings group the listens by track before joining the tracks; the
        // rest reads only the range of the period.
        if (q.sql.contains(') a JOIN tracks')) {
          expect(steps.single, contains(index), reason: '$plan');
        } else {
          expect(steps, everyElement(allOf(startsWith('SEARCH'), contains('plays_at'))), reason: '${q.sql}\n$plan');
        }
      }
      expect(log.where((q) => q.sql.contains(') a JOIN tracks')), hasLength(2), reason: 'ranking and comparison grouped first');
    }
  });

  test('searching with operators stays under budget', () async {
    // Selective searches (a few hundred matches at most): the budget of the
    // document. Broad ones return thousands of rows, which cost what listing
    // that many tracks costs (see performance_50k_test.dart), so they get more.
    final selective = {
      'artist+years+negation': 'artista:"artist 7" anno:1990..1999 -live',
      'free text + flag': 'song 19 preferiti',
      'numbers': 'durata>5m aggiunto<30g ascolti>3 formato:flac artista:"artist 1"',
    };
    final broad = {
      'or': 'genere:rock OR genere:jazz',
      'only a negation': '-live',
    };
    final times = <String, int>{};
    for (final e in {...selective, ...broad}.entries) {
      final rules = parseRules(e.value).expr;
      times[e.key] = await _ms(() => repo.watchByRules(rules).first);
    }
    final count = await _ms(() => repo.countByRules(parseRules('genere:rock').expr));
    // ignore: avoid_print
    print('perf rules ms: $times count=$count');
    for (final k in selective.keys) {
      expect(times[k], lessThan(80 * margin), reason: k);
    }
    for (final k in broad.keys) {
      expect(times[k], lessThan(600 * margin), reason: k);
    }
    expect(count, lessThan(80 * margin));
  });

  test('the history page and the most played stay under budget', () async {
    final page = await _ms(() => HistoryQueries(db).page());
    final more = await _ms(() => HistoryQueries(db).page(before: historyCursorBefore(DateTime(year, 6))));
    // ignore: avoid_print
    print('perf history ms: page=$page more=$more');
    expect(page, lessThan(80 * margin));
    expect(more, lessThan(80 * margin));
  });
}
