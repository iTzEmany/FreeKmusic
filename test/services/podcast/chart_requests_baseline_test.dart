// Flipped by F-1868 (fase 266)
// What opening the Podcast section costs: the genres and «Nel mondo» (one request for each of the ten countries);
// then nothing while the copy on disk is fresh.
import 'package:codecore/services/online/catalog/catalog_cache.dart';
import 'package:codecore/services/online/net/http_client.dart';
import 'package:codecore/services/podcast/apple_podcasts.dart';
import 'package:codecore/services/podcast/podcast_world_chart.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_test/flutter_test.dart';

import '../../support/temp_dir.dart';

class _Web implements WebClient {
  final urls = <String>[];

  @override
  Future<Object?> getJson(String url, {Map<String, String>? query, CancelToken? cancel, bool strict = false}) async {
    urls.add(url);
    return url.endsWith('/ws/genres')
        ? {'26': {'subgenres': {'1301': {'id': '1301', 'name': 'Arts'}}}}
        : {
            'feed': {
              'entry': {
                'id': {'attributes': {'im:id': '1'}},
                'im:name': {'label': 'Show'},
              },
            },
          };
  }

  @override
  Future<List<int>?> getBytes(String url, {int maxBytes = 5 * 1024 * 1024, CancelToken? cancel}) async => null;
}

void main() {
  test('first opening: ten charts and one genres request; second opening: none', () async {
    final web = _Web();
    var clock = DateTime.utc(2026, 12, 26, 12);
    final apple = ApplePodcasts(web: web, limiter: RateLimiter(minGap: Duration.zero), now: () => clock);
    final cache = CatalogCache(file: tempFileFn('catalog.json'), now: () => clock);
    addTearDown(cache.dispose);
    final world = PodcastWorldChart(apple: apple, cache: cache, now: () => clock);
    int chart() => web.urls.where((u) => u.contains('/toppodcasts/')).length;
    int genres() => web.urls.where((u) => u.endsWith('/ws/genres')).length;
    Future<void> open() async {
      await apple.genres();
      await world.load().drain<void>();
    }

    await open();
    expect((chart(), genres()), (10, 1));
    clock = clock.add(const Duration(hours: 3));
    await open();
    expect((chart(), genres()), (10, 1));
  });
}
