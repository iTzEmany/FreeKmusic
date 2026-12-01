/// A streamed track some list wants kept offline. [source]: 0 favourite, 1 daylist, 2 recent, 3 playlist.
class OfflineCandidate {
  const OfflineCandidate({required this.streamKey, required this.estBytes, required this.source});

  final String streamKey;
  final int estBytes, source;
}

class OfflinePlan {
  const OfflinePlan({required this.toFetch, required this.keep});

  /// Missing files to download, in priority order.
  final List<OfflineCandidate> toFetch;

  /// Every key whose Offline file stays; anything else in the area goes (`OfflineStore.reconcile`).
  final Set<String> keep;
}

/// Pure (R-329…R-333). Lists are walked favourites → daylist → recent → playlists, a key once (first list wins).
/// [present] = keys that already have their file (kept, and they count against [capBytes] with their estimate);
/// a missing one is fetched while it fits both under the cap and under [freeBytes] − [marginBytes] (D-84).
OfflinePlan planOffline({
  required List<OfflineCandidate> favorites,
  required List<OfflineCandidate> daylist,
  required List<OfflineCandidate> recent,
  required List<OfflineCandidate> playlists,
  required Set<String> present,
  required int capBytes,
  required int freeBytes,
  int marginBytes = 500 << 20,
}) {
  final seen = <String>{}, keep = <String>{};
  final fetch = <OfflineCandidate>[];
  var used = 0, newBytes = 0;
  final room = freeBytes - marginBytes;
  for (final c in [...favorites, ...daylist, ...recent, ...playlists]) {
    if (!seen.add(c.streamKey)) continue;
    if (used + c.estBytes > capBytes) continue; // greedy: a smaller one further down may still fit
    if (present.contains(c.streamKey)) {
      used += c.estBytes;
      keep.add(c.streamKey);
    } else if (newBytes + c.estBytes <= room) {
      used += c.estBytes;
      newBytes += c.estBytes;
      keep.add(c.streamKey);
      fetch.add(c);
    }
  }
  return OfflinePlan(toFetch: fetch, keep: keep);
}
