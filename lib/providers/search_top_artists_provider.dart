import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../data/repositories/stats_queries.dart' show ListenedArtist;
import 'clock_provider.dart';
import 'history_providers.dart' show statsQueriesProvider;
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
