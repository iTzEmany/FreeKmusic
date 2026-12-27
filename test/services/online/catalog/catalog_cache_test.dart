import 'dart:async';
import 'dart:io';

import 'package:codecore/services/online/catalog/catalog_cache.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../../support/temp_dir.dart';

void main() {
  late Directory dir;
  late File file;
  var clock = DateTime(2026, 10, 1);

  CatalogCache make({int max = 60}) {
    final c = CatalogCache(
        file: () async => file, max: max, now: () => clock, writeDelay: Duration.zero);
    addTearDown(c.dispose); // before the temp dir goes: a write still running keeps the file open
    return c;
  }

  setUp(() {
    dir = tempDir('cc_catalog_');
    file = File('${dir.path}/catalog_cache.json');
    clock = DateTime(2026, 10, 1);
  });

  test('a page is fresh for its kind\'s time, then expired but still there', () async {
    final c = make();
    await c.put(CatalogKind.artist, 'a', {'n': 1});
    await c.put(CatalogKind.album, 'b', {'n': 2});
    clock = clock.add(const Duration(days: 3));
    final artist = (await c.get(CatalogKind.artist, 'a'))!;
    expect(artist.expired, isTrue, reason: 'artists last 2 days');
    expect(artist.json, {'n': 1}, reason: 'the old copy is kept for offline use');
    expect((await c.get(CatalogKind.album, 'b'))!.expired, isFalse, reason: 'albums last 14 days');
    expect(await c.get(CatalogKind.album, 'a'), isNull, reason: 'the kind is part of the key');
  });

  test('a podcast chart is fresh at 5 h 59 min and expired at 6 h 01 min', () async {
    final c = make();
    await c.put(CatalogKind.podcastChart, 'IT', [1]);
    final stored = clock;
    clock = stored.add(const Duration(hours: 5, minutes: 59));
    expect((await c.get(CatalogKind.podcastChart, 'IT'))!.expired, isFalse);
    clock = stored.add(const Duration(hours: 6, minutes: 1));
    expect((await c.get(CatalogKind.podcastChart, 'IT'))!.expired, isTrue);
  });

  test('a chart is fresh at 23 h, expired at 25 h and still readable with its date', () async {
    final c = make();
    await c.put(CatalogKind.chart, 'pop:it', {'n': 1});
    final stored = clock;
    clock = stored.add(const Duration(hours: 23));
    expect((await c.get(CatalogKind.chart, 'pop:it'))!.expired, isFalse);
    clock = stored.add(const Duration(hours: 25));
    final e = (await c.get(CatalogKind.chart, 'pop:it'))!;
    expect(e.expired, isTrue);
    expect(e.json, {'n': 1});
    expect(e.storedAt, stored);
  });

  test('keepDate adds to a copy without renewing it', () async {
    final c = make();
    await c.put(CatalogKind.chart, 'pop:it', {'n': 1});
    final stored = clock;
    clock = stored.add(const Duration(hours: 5));
    await c.put(CatalogKind.chart, 'pop:it', {'n': 2}, keepDate: true);
    final e = (await c.get(CatalogKind.chart, 'pop:it'))!;
    expect(e.json, {'n': 2});
    expect(e.storedAt, stored);
  });

  test('beyond the limit the least recently used page goes', () async {
    final c = make(max: 2);
    for (final k in ['a', 'b']) {
      clock = clock.add(const Duration(minutes: 1));
      await c.put(CatalogKind.album, k, k);
    }
    clock = clock.add(const Duration(minutes: 1));
    await c.get(CatalogKind.album, 'a');
    clock = clock.add(const Duration(minutes: 1));
    await c.put(CatalogKind.album, 'c', 'c');
    expect(await c.get(CatalogKind.album, 'b'), isNull);
    expect(await c.get(CatalogKind.album, 'a'), isNotNull);
    expect(await c.get(CatalogKind.album, 'c'), isNotNull);
  });

  test('pages survive a restart, sizeBytes counts them and clear empties the file', () async {
    final c = make();
    expect(await c.sizeBytes(), 0);
    await c.put(CatalogKind.songs, 'k', ['x']);
    expect(await c.sizeBytes(), greaterThan(0));
    final again = make();
    expect((await again.get(CatalogKind.songs, 'k'))!.json, ['x']);
    await again.clear();
    expect(await make().count(), 0);
    expect(await again.sizeBytes(), lessThan(5));
  });

  test('a copy dated after now is expired (the clock was set back)', () async {
    final file = tempFileFn('future.json');
    var now = DateTime.utc(2027, 6, 1);
    final c = CatalogCache(file: file, now: () => now);
    addTearDown(c.dispose);
    await c.put(CatalogKind.chart, 'k', [1]);
    now = DateTime.utc(2026, 12, 1);
    expect((await c.get(CatalogKind.chart, 'k'))!.expired, isTrue);
  });

  test('a damaged date reads as no copy, and the next write replaces it', () async {
    final file = tempFileFn('damaged.json');
    await (await file()).writeAsString('{"chart:k":{"s":9000000000000000,"u":1,"d":[1]}}');
    final c = CatalogCache(file: file, now: () => DateTime.utc(2026, 12, 1));
    addTearDown(c.dispose);
    expect(await c.get(CatalogKind.chart, 'k'), isNull);
    await c.put(CatalogKind.chart, 'k', [2]);
    await c.flush();
    expect(await (await file()).readAsString(), isNot(contains('9000000000000000')));
  });

  test('puts that keep coming do not put the write off for ever', () {
    fakeAsync((time) {
      var asked = 0;
      final c = CatalogCache(
        file: () {
          asked++;
          return Future<File>.error(StateError('no disk'));
        },
        now: () => DateTime.utc(2026, 12, 1),
      );
      for (var i = 0; i < 6; i++) {
        unawaited(c.put(CatalogKind.chart, '$i', [i]));
        time.elapse(const Duration(seconds: 1));
      }
      // One ask to read the file, then the writes while the puts go on.
      expect(asked, greaterThan(2));
    });
  });
}
