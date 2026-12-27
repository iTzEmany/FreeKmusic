import 'dart:async';
import 'dart:io';

import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/services/online/catalog/catalog_cache.dart';
import 'package:codecore/services/online/net/http_client.dart';
import 'package:codecore/services/podcast/apple_podcasts.dart';
import 'package:codecore/services/podcast/podcast_world_chart.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_test/flutter_test.dart';

import '../../support/temp_dir.dart';

/// Per store: «both» on top of US and second in GB, then 25 shows of its own.
class _Web implements WebClient {
  final urls = <String>[];
  final down = <String>{};
  bool empty = false;
  bool hang = false;

  @override
  Future<Object?> getJson(String url, {Map<String, String>? query, CancelToken? cancel, bool strict = false}) async {
    urls.add(url);
    if (url.endsWith('/lookup')) {
      urls.add('lookup:${query?['country']}');
      return {'results': []};
    }
    if (hang) return Completer<Object?>().future;
    if (empty) return {'feed': <String, Object?>{}};
    final c = url.split('/')[3];
    if (down.contains(c)) throw const WebUnavailableException('down', 503);
    final ids = [for (var i = 1; i <= 25; i++) '$c$i'];
    if (c == 'us') ids[0] = 'both';
    if (c == 'gb') ids[1] = 'both';
    return {
      'feed': {
        'entry': [
          for (final id in ids)
            {
              'id': {'attributes': {'im:id': id}},
              'im:name': {'label': 'Show $id'},
            },
        ],
      },
    };
  }

  @override
  Future<List<int>?> getBytes(String url, {int maxBytes = 5 * 1024 * 1024, CancelToken? cancel}) async => null;
}

void main() {
  late _Web web;
  late DateTime clock;
  late Future<File> Function() file;

  setUp(() {
    web = _Web();
    clock = DateTime.utc(2026, 12, 26, 12);
    file = tempFileFn('catalog.json');
  });

  CatalogCache cache() {
    final c = CatalogCache(file: file, now: () => clock);
    addTearDown(c.dispose);
    return c;
  }

  /// A new one each time, as after an app restart: only the disk is shared.
  PodcastWorldChart service([CatalogCache? on]) => PodcastWorldChart(
        apple: ApplePodcasts(web: web, limiter: RateLimiter(minGap: Duration.zero), now: () => clock),
        cache: on ?? cache(),
        now: () => clock,
      );

  Future<List<WorldChart>> collect() async {
    final c = cache();
    final out = await service(c).load().toList();
    await c.flush();
    return out;
  }

  test('no copy: ten requests, one growing list per country; two listeners do not double them', () async {
    final c = cache();
    await c.count(); // read the file first: both listeners then find nothing and ask together
    final s = service(c);
    final both = await Future.wait([s.load().toList(), s.load().toList()]);
    expect(web.urls, hasLength(10));
    for (final out in both) {
      expect([for (final w in out) w.countries], [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
      expect([for (final w in out) w.done], [...List.filled(9, false), true]);
      expect([for (final w in out) w.entries.length], [25, 49, 74, 99, 124, 149, 174, 199, 224, 249]);
    }
  });

  test('a show in two countries appears once, with the points summed', () async {
    final last = (await collect()).last;
    expect(last.entries.first.appleId, 'both');
    expect(last.entries.where((e) => e.appleId == 'both'), hasLength(1));
    // Equal points (25): the same best position, so the name decides.
    expect(last.entries[1].appleId, 'au1');
  });

  test('a fresh copy asks nothing for six hours, then each country once', () async {
    await collect();
    web.urls.clear();
    clock = clock.add(const Duration(hours: 5, minutes: 59));
    final again = await collect();
    expect(web.urls, isEmpty);
    expect(again.single.countries, 10);
    expect(again.single.done, isTrue);
    expect(again.single.oldest, DateTime.utc(2026, 12, 26, 12).toLocal());
    clock = clock.add(const Duration(minutes: 2));
    await collect();
    expect(web.urls, hasLength(10));
  });

  test('countries that fail are skipped; with an old copy, that one is used', () async {
    web.down.addAll(['ca', 'fr', 'mx']);
    final first = await collect();
    expect(first.last.countries, 7);
    expect(first.last.done, isTrue);
    expect(first, hasLength(10));

    clock = clock.add(const Duration(hours: 7));
    web.down.addAll(['us', 'gb', 'au', 'de', 'es', 'it', 'br']);
    final offline = await collect();
    expect(offline.last.countries, 7);
    expect(offline.last.oldest, DateTime.utc(2026, 12, 26, 12).toLocal());
  });

  test('no country and no copy: one error for «Riprova»', () async {
    web.down.addAll([for (final c in kWorldChartCountries) c.toLowerCase()]);
    await expectLater(service().load(), emitsThrough(emitsError(isA<PodcastException>())));
    expect(web.urls, hasLength(10));
  });

  test('paused then cancelled (section hidden): no new request starts, the answered one is kept', () async {
    final c = cache();
    final first = Completer<void>();
    late final StreamSubscription<WorldChart> sub;
    sub = service(c).load().listen((_) {
      sub.pause();
      first.complete();
    });
    await first.future;
    await pumpEventQueue();
    expect(web.urls, hasLength(1));
    await sub.cancel();
    await pumpEventQueue();
    expect(web.urls, hasLength(1));
    expect(await c.get(CatalogKind.podcastChart, 'US'), isNotNull);
  });

  test('a damaged copy is asked again; the lookup of a show read from disk asks its own store', () async {
    await collect();
    final c = cache();
    await c.put(CatalogKind.podcastChart, 'US', [
      {'appleId': 3},
      'nonsense',
    ]);
    web.urls.clear();
    final apple = ApplePodcasts(web: web, limiter: RateLimiter(minGap: Duration.zero), now: () => clock);
    await PodcastWorldChart(apple: apple, cache: c, now: () => clock).load().drain<void>();
    expect(web.urls, ['https://itunes.apple.com/us/rss/toppodcasts/limit=25/json']);
    web.urls.clear();
    await apple.lookup('br3');
    expect(web.urls.last, 'lookup:br');
  });

  test('an empty answer is asked again at the next load of the same service', () async {
    final s = service();
    web.empty = true;
    await expectLater(s.load(), emitsThrough(emitsError(isA<PodcastException>())));
    web
      ..empty = false
      ..urls.clear();
    final out = await s.load().toList();
    expect(web.urls, hasLength(10));
    expect(out.last.countries, 10);
  });

  test('a country that failed is asked again by the same service', () async {
    final s = service();
    web.down.add('us');
    await s.load().drain<void>();
    web
      ..down.clear()
      ..urls.clear();
    final out = await s.load().toList();
    expect(web.urls, hasLength(1));
    expect(out.last.countries, 10);
  });

  test('expired copies of the ten stores show while the network hangs', () async {
    final c = cache();
    await service(c).load().drain<void>();
    clock = clock.add(const Duration(hours: 7));
    web.hang = true;
    final out = <WorldChart>[];
    final sub = service(c).load().listen(out.add);
    addTearDown(() => unawaited(sub.cancel()));
    await pumpEventQueue(times: 200);
    expect((out.single.countries, out.single.done, out.single.entries.length), (0, false, 249));
  });
}
