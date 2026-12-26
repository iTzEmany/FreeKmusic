// Fase 265 (265.7): the Top 20 keeps 20 songs, the Top 100 gives 100 from Apple alone, one copy per country.
import 'dart:io';

import 'package:codecore/data/settings/app_settings.dart';
import 'package:codecore/providers/online_collection_providers.dart';
import 'package:codecore/providers/online_providers.dart' show appleRssClientProvider, deezerClientProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart' show catalogCacheProvider;
import 'package:codecore/services/online/catalog/apple_rss_client.dart';
import 'package:codecore/services/online/catalog/catalog_cache.dart';
import 'package:codecore/services/online/catalog/chart_genres.dart';
import 'package:codecore/services/online/catalog/deezer_client.dart';
import 'package:codecore/services/online/catalog/deezer_models.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/temp_dir.dart';

class _Deezer implements DeezerClient {
  int calls = 0;
  @override
  Future<List<DeezerTrack>> chart(int genreId, {int limit = 20, CancelToken? cancel}) async {
    calls++;
    return const [];
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Apple implements AppleRssClient {
  final asked = <String>[];
  @override
  Future<List<AppleSong>?> mostPlayed(String country, {Iterable<String> genreIds = const [], CancelToken? cancel}) async {
    asked.add(country);
    return [for (var i = 0; i < 120; i++) AppleSong(title: '$country $i', artist: 'Star', genreIds: const ['21'])];
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Settings extends SettingsNotifier {
  _Settings(this.country);
  final String country;
  @override
  AppSettings build() => AppSettings(chartCountry: country);
}

void main() {
  test('Top 20 has 20 songs, Top 100 has 100, cached by country, no Deezer', () async {
    final dir = tempDir();
    final cache = CatalogCache(file: () async => File('${dir.path}/c.json'), now: () => DateTime(2026, 11, 16, 9), writeDelay: Duration.zero);
    addTearDown(cache.dispose);
    final deezer = _Deezer(), apple = _Apple();

    Future<CollectionPage> read(ChartGenre g, String country) async {
      final c = ProviderContainer(overrides: [
        catalogCacheProvider.overrideWithValue(cache),
        deezerClientProvider.overrideWithValue(deezer),
        appleRssClientProvider.overrideWithValue(apple),
        settingsProvider.overrideWith(() => _Settings(country)),
      ]);
      addTearDown(c.dispose);
      final ref = OnlineCollectionRef.chart(g);
      c.listen(onlineCollectionProvider(ref), (_, _) {});
      return c.read(onlineCollectionProvider(ref).future);
    }

    expect((await read(top100Chart, 'IT')).collection.tracks, hasLength(100));
    expect((await read(top100Chart, 'IT')).collection.tracks, hasLength(100));
    expect(apple.asked, ['IT']);
    expect((await read(top100Chart, 'US')).chart!.country, 'US');
    expect(apple.asked, ['IT', 'US']);
    expect(deezer.calls, 0);
    expect(await cache.get(CatalogKind.chart, 'top100:IT'), isNotNull);

    final rock = chartGenres.firstWhere((g) => g.id == 'rock');
    expect((await read(rock, 'IT')).collection.tracks, hasLength(20));
  });
}
