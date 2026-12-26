import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/radio/radio_station.dart';
import '../services/radio/radio_catalog.dart';
import 'cache_for.dart';
import 'radio_providers.dart';

/// A genre page: [countryCode] is `radioOnlyCountryProvider` (null: every country).
typedef RadioGenreKey = ({String tag, String? countryCode});

/// The pages of a genre loaded so far.
class GenreStations {
  const GenreStations(this.stations, {this.loadingMore = false, this.moreError, this.finished = false});

  /// Without repeats (same station id), in the server's order.
  final List<RadioStation> stations;
  final bool loadingMore, finished;

  /// Why the next page failed; the loaded ones stay.
  final Object? moreError;
}

class RadioGenreNotifier extends AsyncNotifier<GenreStations> {
  RadioGenreNotifier(this.key);

  final RadioGenreKey key;
  int _offset = 0;

  @override
  Future<GenreStations> build() async {
    ref.cacheFor(kFamilyCache);
    _offset = 0;
    return _next(const []);
  }

  /// The next page, also to retry a failed one; nothing while a page is loading or after the last.
  Future<void> loadMore() async {
    final now = state.value;
    if (now == null || state.isLoading || state.hasError || now.loadingMore || now.finished) return;
    final ref = this.ref; // unmounted once the provider is rebuilt or disposed
    state = AsyncData(GenreStations(now.stations, loadingMore: true));
    try {
      final next = await _next(now.stations);
      if (ref.mounted) state = AsyncData(next);
    } on Object catch (e, st) {
      AppLog.w('radio: next page of ${key.tag} failed', e, st);
      if (ref.mounted) state = AsyncData(GenreStations(now.stations, moreError: e));
    }
  }

  Future<GenreStations> _next(List<RadioStation> loaded) async {
    final ref = this.ref;
    final catalog = await ref.read(radioCatalogProvider.future);
    final page = await catalog.byGenre(key.tag, countryCode: key.countryCode, offset: _offset);
    if (ref.mounted) _offset += kRadioPageSize;
    final ids = {for (final s in loaded) s.id};
    return GenreStations(
      [...loaded, for (final s in page.stations) if (ids.add(s.id)) s],
      finished: page.last,
    );
  }
}

/// A genre's stations, a page at a time: watch it for [GenreStations] (first page loading or failed
/// as AsyncValue, retried with `ref.invalidate`), call `notifier.loadMore()` near the end of the list.
final radioGenreProvider = AsyncNotifierProvider.autoDispose
    .family<RadioGenreNotifier, GenreStations, RadioGenreKey>(RadioGenreNotifier.new, retry: (_, _) => null);
