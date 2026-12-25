/// The values the statistics are made of; read through `stats_queries.dart`.
library;

/// Under this many listens only time and tracks are worth showing.
const kStatsMinPlays = 10;

/// A month or a year, in local time: [start] inclusive, [end] exclusive.
class StatsPeriod {
  const StatsPeriod._(this.start, this.end, this.isYear);

  factory StatsPeriod.month(int year, int month) =>
      StatsPeriod._(DateTime(year, month), DateTime(year, month + 1), false);

  factory StatsPeriod.year(int year) =>
      StatsPeriod._(DateTime(year), DateTime(year + 1), true);

  /// The month or the year [now] falls in.
  factory StatsPeriod.containing(DateTime now, {required bool year}) => year
      ? StatsPeriod.year(now.year)
      : StatsPeriod.month(now.year, now.month);

  final DateTime start, end;
  final bool isYear;

  int get startMs => start.millisecondsSinceEpoch;
  int get endMs => end.millisecondsSinceEpoch;

  StatsPeriod get previous => isYear
      ? StatsPeriod.year(start.year - 1)
      : StatsPeriod.month(start.year, start.month - 1);

  StatsPeriod get next => isYear
      ? StatsPeriod.year(start.year + 1)
      : StatsPeriod.month(start.year, start.month + 1);

  /// The stretch of [previous] this period is compared with ([end] exclusive):
  /// while this one is running at [now], the same number of days (month) or of
  /// months (year), cut at the end of a shorter one; else all of it.
  ({DateTime start, DateTime end}) comparisonRange(DateTime now) {
    final prev = previous;
    var until = prev.end;
    if (!now.isBefore(start) && now.isBefore(end)) {
      final cut = isYear
          ? DateTime(prev.start.year, now.month + 1)
          : DateTime(prev.start.year, prev.start.month, now.day + 1);
      if (cut.isBefore(until)) until = cut;
    }
    return (start: prev.start, end: until);
  }

  /// Days of a month or months of a year: where each bar of the chart starts
  /// (local midnights, so a day is 23 or 25 hours long when the clock moves).
  List<DateTime> get bucketStarts => isYear
      ? [for (var m = 1; m <= 12; m++) DateTime(start.year, m)]
      : [
          for (
            var d = 1;
            DateTime(start.year, start.month, d).isBefore(end);
            d++
          )
            DateTime(start.year, start.month, d),
        ];
}

/// A track, artist or album in a ranking.
class RankedItem {
  const RankedItem({
    required this.key,
    required this.name,
    required this.plays,
    required this.playedMs,
    this.artist,
    this.coverKey,
    this.distinctTracks,
    this.available = true,
  });

  /// Track id, artist key or album key.
  final String key;
  final String? name;
  final int plays, playedMs;
  final String? artist;
  final String? coverKey;

  /// Different tracks listened to (artists and albums; null for a track).
  final int? distinctTracks;

  /// False for a track that is no longer in the library (missing or hidden).
  final bool available;
}

class PeriodStats {
  const PeriodStats({
    required this.period,
    required this.plays,
    required this.playedMs,
    required this.distinctTracks,
    required this.topTracks,
    required this.topArtists,
    required this.topAlbums,
    required this.msPerBucket,
    required this.perHour,
    this.comparison,
    this.favouriteHour,
    this.firstTitle,
    this.firstAt,
    this.firstId,
  });

  final StatsPeriod period;
  final int plays, playedMs, distinctTracks;
  final List<RankedItem> topTracks, topArtists, topAlbums;

  /// Milliseconds played in each day (month) or month (year) of the period.
  final List<int> msPerBucket;

  /// Listens in each local hour (24 entries).
  final List<int> perHour;

  /// The time played in [StatsPeriod.comparisonRange]; null when there was no
  /// listen there (nothing to compare with) or in this period.
  final ({DateTime start, DateTime end, int playedMs})? comparison;

  /// The day (month view) or month (year view) with the most time, the first
  /// one on a tie; null when no time was played.
  ({DateTime start, int ms})? get longestBucket {
    var best = 0;
    for (var i = 1; i < msPerBucket.length; i++) {
      if (msPerBucket[i] > msPerBucket[best]) best = i;
    }
    return msPerBucket.isEmpty || msPerBucket[best] == 0
        ? null
        : (start: period.bucketStarts[best], ms: msPerBucket[best]);
  }

  /// Local hour (0–23) with the most listens.
  final int? favouriteHour;

  /// The first listen of the period.
  final String? firstTitle;
  final DateTime? firstAt;

  /// The first track's id, null when it can no longer be played.
  final int? firstId;

  bool get isEmpty => plays == 0;
}
