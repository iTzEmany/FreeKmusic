// Fase 265 (265.5): Podcast and Radio work inside Search, and ask nothing until on screen (D-1108).
import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/constants.dart' show kEnableYoutube;
import 'package:codecore/core/network_kind.dart';
import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/podcast_providers.dart';
import 'package:codecore/providers/radio_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show networkProbeProvider;
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/online/catalog/ytm_podcasts.dart';
import 'package:codecore/services/online/net/http_client.dart';
import 'package:codecore/services/podcast/podcast_service.dart';
import 'package:codecore/services/radio/radio_browser_client.dart';
import 'package:codecore/services/radio/radio_catalog.dart';
import 'package:codecore/ui/screens/podcast/podcast_chart_grid.dart';
import 'package:codecore/ui/screens/podcast/podcast_preview_screen.dart';
import 'package:codecore/ui/screens/radio/radio_region_sheet.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/fake_youtube.dart';
import '../support/fake_ytm.dart';
import '../support/temp_dir.dart';
import '../support/wait_until.dart';

Object _fixture(String name) => jsonDecode(File('test/fixtures/$name.json').readAsStringSync()) as Object;

class _Web implements WebClient {
  final asked = <String>[];

  @override
  Future<Object?> getJson(String url, {Map<String, String>? query, CancelToken? cancel, bool strict = false}) async {
    asked.add(url);
    return switch (url) {
      final u when u.contains('ws/genres') => _fixture('podcast/apple_genres'),
      final u when u.contains('toppodcasts') => _fixture('apple_top_podcasts_it'),
      final u when u.contains('/search') => _fixture('apple_search_it_comedy'),
      _ => null,
    };
  }

  @override
  Future<List<int>?> getBytes(String url, {int maxBytes = 5 * 1024 * 1024, CancelToken? cancel}) async => null;
}

class _Ytm implements YtmPodcasts {
  var asked = 0;
  @override
  Future<List<YtmShowHit>> searchShows(String query, {String hl = 'en', CancelToken? cancel}) async {
    asked++;
    return const [];
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Radio implements RadioBrowserClient {
  final asked = <String>[];

  RadioStation _st(String name) =>
      RadioStation(id: name, name: name, streamUrl: 'http://radio.test/x', state: 'Lombardia', codec: 'MP3', bitrate: 128);

  @override
  Future<List<RadioStation>> byCountry(String countryCode, {int limit = 3000}) async {
    asked.add('country');
    return [_st('Radio Nazionale')];
  }

  @override
  Future<List<RadioStation>> search({String? name, String? tag, String? countryCode, int limit = 100, int offset = 0}) async {
    asked.add('search ${name ?? tag}');
    return [_st('Radio ${name ?? tag}')];
  }

  @override
  Future<({List<RadioStation> stations, int raw})> searchPage(
          {String? name, String? tag, String? countryCode, int limit = 100, int offset = 0}) async =>
      (stations: await search(name: name, tag: tag), raw: 1);

  @override
  Future<List<RadioCountry>> countries() async {
    asked.add('countries');
    return const [RadioCountry(name: 'Italy', code: 'IT', stationCount: 1)];
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const _net = MethodChannel('test/net');

NetworkProbe _probe({required bool Function() online}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_net, (_) async => {'online': online()});
  return NetworkProbe(channel: _net, android: true)..listen();
}

Future<void> _settle(WidgetTester t) async {
  // The radio catalog writes its copy to disk: event turns until nothing moves.
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() => pumpEventQueue(times: 100));
    await t.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _type(WidgetTester t, String hint, String text) async {
  await t.enterText(find.widgetWithText(TextField, hint), text);
  await t.testTextInput.receiveAction(TextInputAction.search);
  await _settle(t);
}

const _podcast = 'Cerca un podcast per nome', _radio = 'Cerca una radio';

// Changed by 270.8: names and texts of the glossary.
void main() {
  late Harness h;
  late _Web web;
  late _Ytm ytm;
  late _Radio radio;
  var connected = true;

  Future<void> open(WidgetTester t, {bool online = true, String region = 'lombardia'}) async {
    t.view.physicalSize = const Size(400, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t, radio: true);
    await h.store.writeSettings(h.store.readSettings().copyWith(radioCountry: 'IT', radioRegion: region));
    connected = online;
    web = _Web();
    ytm = _Ytm();
    radio = _Radio();
    final dir = tempDir('radio_discovery');
    final service = PodcastService(
      repo: PodcastRepository(h.db),
      fetch: (url) async => url,
      parse: (text) async => const PodcastFeed(title: 'x', author: null, episodes: []),
      web: web,
      searchLimiter: RateLimiter(minGap: Duration.zero),
    );
    await h.pump(t, const AppShell(), extraOverrides: [
      youtubeServiceProvider.overrideWithValue(FakeYoutube()),
      ytmCatalogProvider.overrideWithValue(FakeCatalog((_) async => null)),
      podcastServiceProvider.overrideWithValue(service),
      ytmPodcastsProvider.overrideWithValue(ytm),
      radioClientProvider.overrideWithValue(radio),
      radioCatalogProvider.overrideWith((ref) async => RadioCatalog(radio, dir.path)),
      radioRefreshProvider.overrideWithValue(() async => false),
      networkProbeProvider.overrideWithValue(_probe(online: () => connected)),
    ]);
    await _settle(t);
  }

  ProviderContainer container(WidgetTester t) => ProviderScope.containerOf(t.element(find.byType(AppShell)));

  Future<void> tab(WidgetTester t, NavTab tab) async {
    container(t).read(navIndexProvider.notifier).set(tab.index);
    await _settle(t);
  }

  Future<void> go(WidgetTester t, SearchSection s) async {
    await t.tap(find.byKey(ValueKey('search-section-${s.name}')));
    await _settle(t);
  }

  int podcastAsked() => web.asked.length + ytm.asked;

  testWidgets('nothing is asked on Musica, nor while the tab is hidden', (t) async {
    await open(t);
    expect(podcastAsked(), 0);
    expect(radio.asked, isEmpty);
    await tab(t, NavTab.search);
    // The lite build opens the tab on Podcast.
    expect(podcastAsked(), kEnableYoutube ? 0 : greaterThan(0));
    expect(radio.asked, isEmpty);

    await go(t, SearchSection.radio);
    // The catalog reads its disk copy first: real I/O, no fixed wait covers it.
    await pumpUntil(t, () => radio.asked.contains('country'), reason: 'the radio section asks');
    expect(radio.asked, contains('country'));
    expect(podcastAsked(), kEnableYoutube ? 0 : greaterThan(0));
    // Hidden section: a change that would refetch asks nothing.
    await go(t, SearchSection.podcast);
    final before = radio.asked.length;
    container(t).read(settingsProvider.notifier).update((s) => s.copyWith(radioCountry: 'FR'));
    await _settle(t);
    expect(radio.asked.length, before);
    await h.dispose(t);
  });

  testWidgets('Podcast: the chart by genre, the search by name, a tap opens the preview', (t) async {
    await open(t);
    await tab(t, NavTab.search);
    if (kEnableYoutube) await go(t, SearchSection.podcast);
    expect(find.text('Lo Zoo di 105'), findsOneWidget);
    // The genre chips are category tiles with their own page.
    final tile = find.byKey(const ValueKey('genre-1303'));
    await t.scrollUntilVisible(tile, 300, scrollable: find.descendant(of: find.byType(PodcastChartView), matching: find.byType(Scrollable)).first);
    await t.ensureVisible(tile);
    await _settle(t);
    await t.tap(tile);
    await _settle(t);
    expect(web.asked.any((u) => u.contains('genre=1303')), isTrue);
    await t.tap(find.byType(BackButton));
    await _settle(t);

    await _type(t, _podcast, 'comedy');
    expect(find.text('Apple Podcasts'), findsNWidgets(3));
    expect(web.asked.where((u) => u.contains('/search')), hasLength(1));
    expect(ytm.asked, kEnableYoutube ? 1 : 0);
    await t.tap(find.text('Apple Podcasts').first);
    await _settle(t);
    expect(find.byType(PodcastPreviewScreen), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('Radio: the sections, the search from two characters, one genre', (t) async {
    await open(t);
    await tab(t, NavTab.search);
    await go(t, SearchSection.radio);
    expect(find.text('Radio salvate'), findsNothing);
    expect(find.text('Generi'), findsOneWidget);
    expect(find.textContaining('Vicino a me'), findsOneWidget);
    expect(find.textContaining('Le più ascoltate'), findsOneWidget);

    await t.enterText(find.widgetWithText(TextField, _radio), 'j');
    await t.pump(const Duration(seconds: 1));
    await _settle(t);
    expect(radio.asked.where((a) => a.startsWith('search')), isEmpty);
    await t.enterText(find.widgetWithText(TextField, _radio), 'ja');
    await t.pump(const Duration(seconds: 1));
    await _settle(t);
    expect(radio.asked.where((a) => a.startsWith('search')), ['search ja']);
    expect(find.text('Radio ja'), findsOneWidget);
    expect(find.byKey(const ValueKey('radio-only-country')), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('Radio without a region: the sheet waits for a tap', (t) async {
    await open(t, region: '');
    await tab(t, NavTab.search);
    await go(t, SearchSection.radio);
    expect(find.byType(RadioRegionSheet), findsNothing);
    await t.tap(find.text('Scegli la regione'));
    await _settle(t);
    expect(find.byType(RadioRegionSheet), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('offline: both sections say so on top', (t) async {
    await open(t, online: false);
    await tab(t, NavTab.search);
    for (final s in [SearchSection.podcast, SearchSection.radio]) {
      await go(t, s);
      expect(find.text('Sei offline.'), findsOneWidget);
    }
    // Back online: the system says so and the row goes.
    connected = true;
    await t.binding.defaultBinaryMessenger.handlePlatformMessage(
      _net.name,
      const StandardMethodCodec().encodeMethodCall(const MethodCall('changed')),
      (_) {},
    );
    await _settle(t);
    expect(find.text('Sei offline.'), findsNothing);
    await h.dispose(t);
  });

  // A debounce still pending when the field goes off screen asks nothing (D-1108).
  for (final (from, hint, away) in [
    (SearchSection.radio, _radio, 'podcast'),
    (SearchSection.podcast, _podcast, 'radio'),
    (SearchSection.radio, _radio, 'tab'),
    (SearchSection.podcast, _podcast, 'tab'),
  ]) {
    testWidgets('a pending query in ${from.name} waits while hidden ($away)', (t) async {
      await open(t);
      await tab(t, NavTab.search);
      if (container(t).read(searchSectionProvider) != from) await go(t, from);
      int searched() => from == SearchSection.radio
          ? radio.asked.where((a) => a.startsWith('search')).length
          : web.asked.where((u) => u.contains('/search')).length + ytm.asked;
      await t.enterText(find.widgetWithText(TextField, hint), 'jazz');
      await t.pump(const Duration(milliseconds: 50));
      if (away == 'tab') {
        container(t).read(navIndexProvider.notifier).set(NavTab.home.index);
      } else {
        await t.tap(find.byKey(ValueKey('search-section-$away')));
      }
      // The frame that hides the field comes before the debounce, as on a device.
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await _settle(t);
      expect(searched(), 0);
      if (away != 'tab') {
        await go(t, from);
        expect(searched(), greaterThan(0), reason: 'the text is still there: searched now');
      }
      await h.dispose(t);
    });
  }
}
