import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/artist_key.dart';
import '../data/repositories/library_queries.dart' show ArtistSummary;
import '../data/repositories/stats_queries.dart' show ListenedArtist;
import 'clock_provider.dart';
import 'history_providers.dart' show statsQueriesProvider;
import 'library_providers.dart' show artistsProvider;
import 'nav_providers.dart';

/// «I tuoi artisti più ascoltati» of Search: the last 90 days, local data only.
/// Read once per visit to the tab, not at each listen.
final searchTopArtistsProvider = FutureProvider.autoDispose<List<ListenedArtist>>((ref) async {
  ref.watch(navIndexProvider.select((i) => i == NavTab.search.index));
  final from = ref.read(clockProvider)().subtract(const Duration(days: 90));
  try {
    return await ref.read(statsQueriesProvider).topArtistsSince(from);
  } on Object catch (e, st) {
    AppLog.w('search: top artists not read', e, st);
    return const [];
  }
});

/// The library artist behind each [ListenedArtist.key] (primary artist, no
/// accents), for its pictures: the artist alone wins over a «feat.» credit.
final libraryArtistByListenKeyProvider = Provider.autoDispose<Map<String, ArtistSummary>>((ref) {
  final byKey = <String, ArtistSummary>{};
  for (final a in ref.watch(artistsProvider).value ?? const <ArtistSummary>[]) {
    final name = a.name ?? '';
    final key = artistKey(name);
    if (extractPrimaryArtist(name) == name.trim()) {
      byKey[key] = a;
    } else {
      byKey.putIfAbsent(key, () => a);
    }
  }
  return byKey;
});
