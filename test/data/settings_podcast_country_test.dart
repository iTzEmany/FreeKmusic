import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/podcast_discover_providers.dart';
import 'package:codecore/providers/podcast_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/services/online/catalog/ytm_podcasts.dart';
import 'package:codecore/services/online/net/http_client.dart';
import 'package:codecore/services/podcast/apple_podcasts.dart';
import 'package:codecore/services/podcast/podcast_service.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Web implements WebClient {
  final asked = <(String, Map<String, String>?)>[];

  @override
  Future<Object?> getJson(String url, {Map<String, String>? query, CancelToken? cancel, bool strict = false}) async {
    asked.add((url, query));
    return url.contains('/search') ? {'results': []} : {
      'feed': {
        'entry': {'id': {'attributes': {'im:id': '1'}}, 'im:name': {'label': 'Show'}},
      },
    };
  }

  @override
  Future<List<int>?> getBytes(String url, {int maxBytes = 5 * 1024 * 1024, CancelToken? cancel}) async => null;
}

class _Ytm implements YtmPodcasts {
  @override
  Future<List<YtmShowHit>> searchShows(String query, {String hl = 'en', CancelToken? cancel}) async => const [];

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<SettingsStore> _store(Map<String, Object> prefs) {
  SharedPreferences.setMockInitialValues(prefs);
  return SettingsStore.open();
}

void main() {
  test('empty by default; a code is kept in capitals; anything else reads as «Nel mondo»', () async {
    Future<String> read(Map<String, Object> prefs) async => (await _store(prefs)).readSettings().podcastChartCountry;

    expect(await read({}), '');
    expect(await read({'podcastChartCountry': 'gb'}), 'GB');
    for (final bad in <Object>['Italia', '4', 'I1', 7, true]) {
      expect(await read({'podcastChartCountry': bad}), '', reason: '$bad');
    }
  });

  test('the chart asks the chosen store (50 shows), the search the store of the device', () async {
    final web = _Web();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    ProviderContainer container(SettingsStore store) {
      final c = ProviderContainer(overrides: [
        settingsStoreProvider.overrideWithValue(store),
        deviceCountryProvider.overrideWithValue('us'),
        ytmPodcastsProvider.overrideWithValue(_Ytm()),
        podcastServiceProvider.overrideWithValue(PodcastService(
          repo: PodcastRepository(db),
          fetch: (u) async => u,
          parse: (t) async => throw const FormatException('x'),
          web: web,
          apple: ApplePodcasts(web: web, limiter: RateLimiter(minGap: Duration.zero), now: () => DateTime.utc(2026)),
        )),
      ]);
      addTearDown(c.dispose);
      return c;
    }

    var c = container(await _store({}));
    expect(c.read(podcastCountryProvider), 'us', reason: '«Nel mondo»: the categories use the device country');
    await c.read(podcastSearchProvider((query: 'x', hl: 'en')).future);
    expect(web.asked.single.$2?['country'], 'us');

    web.asked.clear();
    c = container(await _store({'podcastChartCountry': 'GB'}));
    await c.read(podcastChartProvider(null).future);
    await c.read(podcastChartProvider('1303').future);
    expect([for (final (url, _) in web.asked) url], [
      'https://itunes.apple.com/gb/rss/toppodcasts/limit=50/json',
      'https://itunes.apple.com/gb/rss/toppodcasts/limit=50/genre=1303/json',
    ]);
  });
}
