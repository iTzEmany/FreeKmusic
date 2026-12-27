// The pages of a genre (radioGenreProvider) over a fake catalog.
import 'dart:async';

import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/providers/radio_genre_provider.dart';
import 'package:codecore/providers/radio_providers.dart';
import 'package:codecore/services/radio/radio_browser_client.dart';
import 'package:codecore/services/radio/radio_catalog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

RadioStation _st(int i) => RadioStation(id: 's$i', name: 'Station $i', streamUrl: 'http://s/$i');

class _Catalog implements RadioCatalog {
  final asked = <(String, String?, int)>[];
  Completer<void>? gate;
  bool offline = false;

  /// Rows before this offset are all unplayable: pages that add nothing.
  int playableFrom = 0;

  /// 120 stations; the second page repeats the last of the first.
  @override
  Future<RadioPage> byGenre(String tag, {String? countryCode, int offset = 0, int limit = kRadioPageSize}) async {
    asked.add((tag, countryCode, offset));
    await gate?.future;
    if (offline) throw const RadioOffline();
    final end = offset + limit > 120 ? 120 : offset + limit;
    if (offset < playableFrom) return (stations: <RadioStation>[], last: false);
    return (stations: [if (offset == 50) _st(49), for (var i = offset; i < end; i++) _st(i)], last: end == 120);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const key = (tag: 'rock', countryCode: 'IT');
  late _Catalog catalog;
  late ProviderContainer container;

  GenreStations now() => container.read(radioGenreProvider(key)).requireValue;
  RadioGenreNotifier notifier() => container.read(radioGenreProvider(key).notifier);

  setUp(() async {
    catalog = _Catalog();
    container = ProviderContainer(overrides: [radioCatalogProvider.overrideWith((ref) async => catalog)]);
    addTearDown(container.dispose);
    container.listen(radioGenreProvider(key), (_, _) {});
    await container.read(radioGenreProvider(key).future);
  });

  test('50, then 100, then 120 without repeats, then nothing more is asked', () async {
    expect((now().stations.length, now().finished), (50, false));
    await notifier().loadMore();
    expect((now().stations.length, now().finished), (100, false));
    await notifier().loadMore();
    expect((now().stations.length, now().finished), (120, true));
    await notifier().loadMore();
    expect(catalog.asked, [('rock', 'IT', 0), ('rock', 'IT', 50), ('rock', 'IT', 100)]);
  });

  test('two calls together load one page', () async {
    catalog.gate = Completer<void>();
    final first = notifier().loadMore();
    final second = notifier().loadMore();
    expect(now().loadingMore, isTrue);
    catalog.gate!.complete();
    await Future.wait([first, second]);
    expect(catalog.asked, hasLength(2));
    expect(now().stations, hasLength(100));
  });

  test('a failed page keeps the loaded ones; retry asks the same page', () async {
    catalog.offline = true;
    await notifier().loadMore();
    expect((now().stations.length, now().loadingMore), (50, false));
    expect(now().moreError, isA<RadioOffline>());
    catalog.offline = false;
    await notifier().loadMore();
    expect((now().stations.length, now().moreError), (100, null));
    expect([for (final a in catalog.asked) a.$3], [0, 50, 50]);
  });

  test('a failed first page is not kept: reopening asks again; a success is kept', () async {
    const jazz = (tag: 'jazz', countryCode: null);
    catalog.offline = true;
    var page = container.listen(radioGenreProvider(jazz), (_, _) {});
    await expectLater(container.read(radioGenreProvider(jazz).future), throwsA(isA<RadioOffline>()));
    page.close();
    await container.pump();
    catalog.offline = false;
    page = container.listen(radioGenreProvider(jazz), (_, _) {});
    await container.read(radioGenreProvider(jazz).future);
    page.close();
    await container.pump();
    page = container.listen(radioGenreProvider(jazz), (_, _) {});
    await container.read(radioGenreProvider(jazz).future);
    expect(catalog.asked.where((a) => a.$1 == 'jazz'), hasLength(2));
  });

  test('pages that add nothing go on by themselves, five at most', () async {
    const jazz = (tag: 'jazz', countryCode: null);
    catalog.playableFrom = 100;
    container.listen(radioGenreProvider(jazz), (_, _) {});
    final first = await container.read(radioGenreProvider(jazz).future);
    expect((first.stations.length, first.finished), (20, true));
    expect([for (final a in catalog.asked.skip(1)) a.$3], [0, 50, 100]);

    const blues = (tag: 'blues', countryCode: null);
    catalog.playableFrom = 1000;
    container.listen(radioGenreProvider(blues), (_, _) {});
    final empty = await container.read(radioGenreProvider(blues).future);
    expect((empty.stations.length, empty.finished), (0, false));
    expect(catalog.asked.where((a) => a.$1 == 'blues'), hasLength(5));
  });

  test('a page arriving after a reload is dropped', () async {
    final gate = catalog.gate = Completer<void>();
    final more = notifier().loadMore();
    catalog.gate = null;
    container.invalidate(radioGenreProvider(key));
    await container.read(radioGenreProvider(key).future);
    gate.complete();
    await more;
    expect(now().stations, hasLength(50));
    await notifier().loadMore();
    expect(catalog.asked.last.$3, 50);
  });
}
