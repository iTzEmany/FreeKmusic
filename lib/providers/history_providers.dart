import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart' show Track;
import '../data/repositories/play_history_repository.dart';
import '../core/clock.dart';
import '../data/repositories/stats_queries.dart';
import 'database_providers.dart';
import 'library_providers.dart';

/// The newest [limit] listens with their tracks (argument: how many).
final historyProvider =
    StreamProvider.autoDispose.family<List<HistoryEntry>, int>(
      (ref, limit) =>
          ref.watch(playHistoryRepositoryProvider).watchHistory(limit: limit),
    );

final statsQueriesProvider = Provider<StatsQueries>(
  (ref) => StatsQueries(ref.watch(databaseProvider)),
);

/// The stats of a month or a year; the key says which (year, month, isYear).
final periodStatsProvider = StreamProvider.autoDispose
    .family<PeriodStats, ({bool year, int y, int m})>((ref, k) {
      final p = k.year ? StatsPeriod.year(k.y) : StatsPeriod.month(k.y, k.m);
      return ref.watch(statsQueriesProvider).watchPeriod(p);
    });

/// How many listens this month so far (the Home card needs ten).
final monthPlaysProvider = StreamProvider.autoDispose<int>((ref) {
  final now = DateTime.fromMillisecondsSinceEpoch(nowMs());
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

/// Today's local date (the key of [yearAgoProvider]).
DateTime yearAgoToday() {
  final n = DateTime.fromMillisecondsSinceEpoch(nowMs());
  return DateTime(n.year, n.month, n.day);
}

/// Tracks left out of the statistics (D-1047), for the list at the bottom of Statistiche.
final excludedFromStatsProvider = StreamProvider.autoDispose<List<Track>>(
  (ref) => ref.watch(trackRepositoryProvider).watchExcludedFromStats(),
);
