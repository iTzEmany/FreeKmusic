import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart' show Track;
import '../data/repositories/history_queries.dart';
import '../data/repositories/play_history_repository.dart';
import '../core/clock.dart';
import '../data/repositories/stats_queries.dart';
import 'cache_for.dart';
import 'database_providers.dart';
import 'history_blocks.dart' show historyQueriesProvider;
export 'history_blocks.dart';
import 'library_providers.dart';

/// Listens and time of each day of a month, for the calendar and the day headers; follows the history.
final historyMonthProvider = StreamProvider.autoDispose.family<Map<DateTime, DayTotal>, ({int y, int m})>((ref, k) {
  ref.cacheFor(kFamilyCache);
  final queries = ref.watch(historyQueriesProvider);
  return ref.watch(statsQueriesProvider).watchRecomputed(() => queries.bucketsOf(DateTime(k.y, k.m)));
});

/// Listens of the 12 months of a year («Vai a un mese»).
final historyYearProvider = StreamProvider.autoDispose.family<List<int>, int>((ref, year) {
  ref.cacheFor(kFamilyCache);
  final queries = ref.watch(historyQueriesProvider);
  return ref.watch(statsQueriesProvider).watchRecomputed(() => queries.monthsOf(year));
});

/// The oldest listen (no month before it); null with an empty history.
final historyFirstProvider = StreamProvider.autoDispose<DateTime?>((ref) {
  final queries = ref.watch(historyQueriesProvider);
  return ref.watch(statsQueriesProvider).watchRecomputed(queries.first);
});

final statsQueriesProvider = Provider<StatsQueries>(
  (ref) => StatsQueries(ref.watch(databaseProvider)),
);

/// The stats of a month or a year; the key says which (year, month, isYear).
final periodStatsProvider = StreamProvider.autoDispose
    .family<PeriodStats, ({bool year, int y, int m})>((ref, k) {
      final p = k.year ? StatsPeriod.year(k.y) : StatsPeriod.month(k.y, k.m);
      ref.watch(todayProvider); // the compared stretch follows the day
      return ref.watch(statsQueriesProvider).watchPeriod(p);
    });

/// How many listens this month so far (the Home card needs ten).
final monthPlaysProvider = StreamProvider.autoDispose<int>((ref) {
  final now = ref.watch(todayProvider);
  return ref
      .watch(statsQueriesProvider)
      .watchPlaysIn(StatsPeriod.month(now.year, now.month));
});

/// «Un anno fa oggi», keyed by the local date so it renews at midnight.
final yearAgoProvider = FutureProvider.autoDispose
    .family<List<YearAgoGroup>, DateTime>((ref, day) {
      ref.watch(albumsProvider); // redone when tracks come, go missing or are hidden
      return ref.watch(playHistoryRepositoryProvider).yearAgo(day);
    });

/// Today's local date; renews at the next local midnight, and on resume when
/// a suspended app did not run the timer.
final todayProvider = Provider.autoDispose<DateTime>((ref) {
  DateTime date() {
    final n = DateTime.fromMillisecondsSinceEpoch(nowMs());
    return DateTime(n.year, n.month, n.day);
  }

  final today = date();
  final timer = Timer(
    DateTime(today.year, today.month, today.day + 1).difference(DateTime.fromMillisecondsSinceEpoch(nowMs())),
    ref.invalidateSelf,
  );
  final life = AppLifecycleListener(
    onResume: () {
      if (date() != today) ref.invalidateSelf();
    },
  );
  ref.onDispose(timer.cancel);
  ref.onDispose(life.dispose);
  return today;
});

/// Tracks left out of the statistics (D-1047), for the list at the bottom of Statistiche.
final excludedFromStatsProvider = StreamProvider.autoDispose<List<Track>>(
  (ref) => ref.watch(trackRepositoryProvider).watchExcludedFromStats(),
);
