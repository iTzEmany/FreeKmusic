// Flipped by (fase 266)
// What opening the Podcast section costs today: the Italian chart and the genres, once; then the in-memory copy.
import 'package:codecore/services/online/net/http_client.dart';
import 'package:codecore/services/podcast/apple_podcasts.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_test/flutter_test.dart';

class _Web implements WebClient {
  final urls = <String>[];

  @override
  Future<Object?> getJson(String url, {Map<String, String>? query, CancelToken? cancel, bool strict = false}) async {
    urls.add(url);
    return url.endsWith('/ws/genres')
        ? {'26': {'subgenres': {'1301': {'id': '1301', 'name': 'Arts'}}}}
        : {'feed': {'entry': []}};
  }

  @override
  Future<List<int>?> getBytes(String url, {int maxBytes = 5 * 1024 * 1024, CancelToken? cancel}) async => null;
}

void main() {
  test('first opening: one chart and one genres request; second opening: none, until the copy is 4 h old', () async {
    final web = _Web();
    var clock = DateTime.utc(2026, 12, 26, 12);
    final apple = ApplePodcasts(web: web, limiter: RateLimiter(minGap: Duration.zero), now: () => clock);
    int chart() => web.urls.where((u) => u.contains('/toppodcasts/')).length;
    int genres() => web.urls.where((u) => u.endsWith('/ws/genres')).length;
    Future<void> open() async {
      await apple.genres();
      await apple.chart();
    }

    await open();
    expect((chart(), genres()), (1, 1));
    await open();
    expect((chart(), genres()), (1, 1));
    clock = clock.add(const Duration(hours: 4));
    await open();
    expect((chart(), genres()), (2, 2));
  });
}
