// Fase 265 (265.7): top artists and Top 100 above the Top 20 of Search › Musica.
import 'package:codecore/core/constants.dart' show kEnableYoutube;
import 'package:codecore/data/repositories/stats_queries.dart' show ListenedArtist;
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/online_providers.dart' show appleRssClientProvider;
import 'package:codecore/providers/search_top_artists_provider.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/online/catalog/apple_rss_client.dart';
import 'package:codecore/services/online/catalog/catalog_cache.dart';
import 'package:codecore/ui/screens/online/online_playlist_screen.dart';
import 'package:codecore/ui/screens/search/search_screen.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/fake_youtube.dart';
import '../support/fake_ytm.dart';

/// The feed cannot be read: the page is enough for these tests.
class _NoFeed implements AppleRssClient {
  final asked = <String>[];
  @override
  Future<List<AppleSong>?> mostPlayed(String country, {Iterable<String> genreIds = const [], CancelToken? cancel}) async {
    asked.add(country);
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// In memory and always empty: the real one needs the app support folder.
class _EmptyCache implements CatalogCache {
  @override
  Future<CatalogEntry?> get(CatalogKind kind, String key) async => null;

  @override
  Future<void> put(CatalogKind kind, String key, Object? json, {bool keepDate = false}) async {}

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<void> _settle(WidgetTester t) async {
  await t.runAsync(() => pumpEventQueue(times: 100));
  for (var i = 0; i < 3; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

Future<Harness> _search(WidgetTester t, List<String> artists, {bool music = true}) async {
  t.view.physicalSize = const Size(400, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final h = await Harness.create(t, tracks: 2);
  await h.pump(t, const SearchScreen(), extraOverrides: [
    youtubeServiceProvider.overrideWithValue(FakeYoutube()),
    ytmCatalogProvider.overrideWithValue(FakeCatalog((_) async => null)),
    appleRssClientProvider.overrideWithValue(_NoFeed()),
    catalogCacheProvider.overrideWithValue(_EmptyCache()),
    searchHasMusicProvider.overrideWithValue(music),
    searchTopArtistsProvider.overrideWith((ref) async => [for (final a in artists) ListenedArtist(a.toLowerCase(), a, 3, 1000)]),
  ]);
  await _settle(t);
  return h;
}

const _title = 'I tuoi artisti più ascoltati';

void main() {
  testWidgets('fewer than three artists: no row, the Top 100 stays above the Top 20', (t) async {
    final h = await _search(t, ['Artist', 'Mina']);
    expect(find.text(_title), findsNothing);
    expect(t.getTopLeft(find.text('Apri la Top 100')).dy, lessThan(t.getTopLeft(find.text('Top 20 per genere')).dy));
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  testWidgets('three artists: the row, and a tap opens the artist in the Library', (t) async {
    final h = await _search(t, ['Artist', 'Mina', 'Elisa']);
    expect(find.text(_title), findsOneWidget);
    expect(find.text('3 ascolti'), findsNWidgets(3));
    final container = ProviderScope.containerOf(t.element(find.byType(SearchScreen)));
    await t.tap(find.byKey(const ValueKey('search-artist-artist')));
    await _settle(t);
    expect(container.read(navIndexProvider), NavTab.library.index);
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  testWidgets('the title names the country, «Cambia paese» changes it, the tile opens the chart', (t) async {
    t.platformDispatcher.localeTestValue = const Locale('it', 'IT');
    addTearDown(t.platformDispatcher.clearLocaleTestValue);
    final h = await _search(t, const []);
    await t.tap(find.text('Cambia paese'));
    await _settle(t);
    await t.tap(find.text('Germania'));
    await _settle(t);
    expect(find.text('Top 100, Germania'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('search-top100')));
    await _settle(t);
    expect(t.widget<OnlinePlaylistScreen>(find.byType(OnlinePlaylistScreen)).source.toString(), contains('ChartRef'));
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  testWidgets('without Music there is neither row nor Top 100', (t) async {
    final h = await _search(t, ['Artist', 'Mina', 'Elisa'], music: false);
    expect(find.text(_title), findsNothing);
    expect(find.byKey(const ValueKey('search-top100'), skipOffstage: false), findsNothing);
    await h.dispose(t);
  });
}
