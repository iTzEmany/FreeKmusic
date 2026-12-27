import '../../data/repositories/track_kinds.dart';
import 'dart:math';

import '../../core/import_row.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/genre_pick_repository.dart' show ShownGenre;
import '../../data/library/track_matcher.dart';
import '../online/ytdlp/download_index.dart';
import '../../core/online/yt_types.dart';
import '../audio/online_entries.dart' show OnlineEntries;
import 'seed_index.dart';
import 'suggestion_pool.dart' show RadioSeed;

/// Finds the YouTube Music id of library songs, to start a radio from them.
class SeedResolver {
  SeedResolver({
    required this.downloads,
    required this.index,
    required this.searchSongs,
  });

  final DownloadIndex downloads;
  final SeedIndex index;

  /// YouTube Music «songs» search (`YoutubeService.searchSongs`). Errors
  /// (network, rate limit) propagate and are not remembered.
  final Future<List<YtResult>> Function(String query) searchSongs;

  /// The id of [track] on YouTube Music, or null: (1) the download that made
  /// the file, no network; (2) the index of earlier searches; (3) a search,
  /// accepted only when the match is sure. With [searchOnly] step 1 is skipped
  /// (a download may have come from a video clip, whose radio has no songs).
  Future<String?> resolve(Track track, {bool searchOnly = false}) async {
    if (!searchOnly) {
      final downloaded = downloads.idForPath(track.path);
      if (downloaded != null) return downloaded;
    }
    final key = SeedIndex.keyOf(track.title, track.artist);
    final known = await index.get(key);
    if (known != null) {
      return known.found ? known.id : null;
    }
    final artist = track.artist ?? '';
    final results = await searchSongs('$artist ${track.title}'.trim());
    final row = ImportRow(
      index: 0,
      title: track.title,
      artists: artist.isEmpty ? const [] : [artist],
      album: track.album,
      durationMs: track.durationMs > 0 ? track.durationMs : null,
    );
    final decision = decide(row, results);
    final id = decision.kind == MatchKind.sure ? decision.best!.result.id : '';
    await index.put(key, id);
    return id.isEmpty ? null : id;
  }
}

/// Up to [count] songs of [source] to start radios from, at random. When at
/// least 40 % of the songs share one style, or else one genre, only those are
/// used (the playlist is «a rock one»); otherwise all of them. [genres] are the
/// computed ones (phase 273); a song without one counts by its tag. Missing
/// files and non-music rows never serve.
List<Track> chooseSeeds(List<Track> source, {Random? random, int count = 3, Map<int, ShownGenre> genres = const {}}) {
  final usable = [
    for (final t in source)
      if (!t.missing && isLibraryTrack(t)) t,
  ];
  if (usable.isEmpty) return const [];
  List<Track>? shared(String Function(Track) of) {
    final counts = <String, int>{};
    for (final t in usable) {
      final g = of(t);
      if (g.isNotEmpty) counts[g] = (counts[g] ?? 0) + 1;
    }
    if (counts.isEmpty) return null;
    final top = counts.entries.reduce((a, b) => b.value > a.value ? b : a);
    return top.value < usable.length * 0.4 ? null : [for (final t in usable) if (of(t) == top.key) t];
  }

  final pool = shared((t) => genres[t.id]?.style ?? '') ??
      shared((t) => genres[t.id]?.genre ?? t.genre?.trim().toLowerCase() ?? '') ??
      usable;
  return ([...pool]..shuffle(random)).take(count).toList();
}

/// The online songs of a source list (an album, a playlist page), by queue id.
List<YtResult> sourceOnline(List<int> source, OnlineEntries online) => [
  for (final id in source)
    // A Shuffle+ suggestion in the queue is not a song of the list.
    if (QueueId(id).isOnline && online[QueueId(id)]?.suggested != true) ?online[QueueId(id)]?.result,
];

/// Up to 3 radio seeds from the library songs ([chooseSeeds]) and the [online]
/// ones of one list, mixed at random.
List<RadioSeed> chooseMixedSeeds(
  List<Track> source,
  List<YtResult> online, {
  Random? random,
  Map<int, ShownGenre> genres = const {},
}) {
  final seeds = [for (final t in chooseSeeds(source, random: random, genres: genres)) RadioSeed(t)];
  if (online.isEmpty) return seeds;
  final some = ({for (final r in online) r.id: r}.values.toList()..shuffle(random)).take(3);
  return ([...seeds, for (final r in some) RadioSeed.online(r.id, r.title)]..shuffle(random)).take(3).toList();
}
