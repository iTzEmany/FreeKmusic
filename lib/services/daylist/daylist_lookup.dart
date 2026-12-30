/// BPM and year of a suggested song, asked to Deezer (R-423).
library;

import '../online/catalog/deezer_client.dart';
import '../online/catalog/deezer_match.dart';
import 'daylist_models.dart';

/// Errors (network, 429) reach the caller.
DaylistLookup daylistDeezerLookup(DeezerClient client) => (c) async {
  final r = c.result;
  final want = DeezerWant(
    title: r.title,
    artist: r.artists.firstOrNull ?? r.channel,
    durationMs: r.duration?.inMilliseconds,
  );
  final hit = pickDeezerTrack(want, await client.searchTracks(deezerQuery(want)));
  if (hit == null) return null;
  final d = await client.trackDetails(hit.id);
  if (d == null) return null;
  // Deezer writes «0000-00-00» for a date it does not have.
  final year = int.tryParse(d.digitalReleaseDate?.split('-').first ?? '') ?? 0;
  return (bpm: d.bpm, year: year > 0 ? year : null);
};
