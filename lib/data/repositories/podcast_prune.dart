import 'package:drift/drift.dart';

import '../db/app_database.dart';

/// An episode that left the feed is dropped once it was published more than this long ago.
const kPodcastPruneDays = 90;

/// Longest stored description, in UTF-16 units (~4 KB of text); only new writes are capped.
const kEpisodeDescriptionMax = 4000;

/// [s] cut to [kEpisodeDescriptionMax] without splitting a surrogate pair.
String? capDescription(String? s) {
  if (s == null || s.length <= kEpisodeDescriptionMax) return s;
  var end = kEpisodeDescriptionMax;
  if (s.codeUnitAt(end - 1) & 0xFC00 == 0xD800) end--; // a lone high surrogate
  return s.substring(0, end);
}

/// Deletes the episodes of [podcastId] that are absent from [feedGuids], were published more than
/// [kPodcastPruneDays] before [nowMs], were never played and have no library row.
/// shortcut: no "last seen in feed" column (no schema change), so the feed's current items and
/// the publish date stand in; an episode without a date is kept. A library row (`track_id`) exists
/// once an episode was downloaded, streamed, queued, put in a playlist or hearted: all kept.
Future<int> pruneGoneEpisodes(
  AppDatabase db,
  int podcastId,
  Set<String> feedGuids,
  int nowMs,
) {
  if (feedGuids.isEmpty) return Future.value(0); // an empty feed is more likely a glitch
  final cutoff = nowMs - kPodcastPruneDays * Duration.millisecondsPerDay;
  return (db.delete(db.podcastEpisodes)..where(
        (e) =>
            e.podcastId.equals(podcastId) &
            e.guid.isNotIn(feedGuids) &
            e.trackId.isNull() &
            e.played.equals(false) &
            e.playedAt.isNull() &
            e.publishedAt.isSmallerThanValue(cutoff),
      ))
      .go();
}
