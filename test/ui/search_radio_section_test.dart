// Fase 267 (267.3): Search › Radio, two shelves and the genres.
import 'dart:async';

import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/providers/radio_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/ui_providers.dart';
import 'package:codecore/services/radio/radio_browser_client.dart';
import 'package:codecore/services/radio/radio_catalog.dart';
import 'package:codecore/ui/screens/radio/radio_genre_screen.dart';
import 'package:codecore/ui/screens/radio/radio_region_sheet.dart';
import 'package:codecore/ui/screens/radio/radio_station_sheet.dart';
import 'package:codecore/ui/screens/search/search_radio_section.dart';
import 'package:codecore/ui/widgets/skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/temp_dir.dart';
import '../support/wait_until.dart';

RadioStation _st(String id, String name, {String state = 'Lombardia'}) => RadioStation(
    id: id, name: name, streamUrl: 'http://radio.test/$id', state: state, codec: 'MP3', bitrate: 128);

class _Client implements RadioBrowserClient {
  var countryRequests = 0;
  final names = <String>[];

  @override
  Future<List<RadioStation>> search({String? name, String? countryCode, String? tag, int limit = 50, int offset = 0}) async {
    names.add(name!);
    return [_st('r', 'Trovata')];
  }

  @override
  Future<List<RadioStation>> byCountry(String countryCode, {int limit = 3000}) async {
    countryRequests++;
    return [_st('a', 'Radio Vicina'), _st('b', 'Radio Lontana', state: 'Sicilia')];
  }

  @override
  Future<({List<RadioStation> stations, int raw})> searchPage(
          {String? name, String? tag, String? countryCode, int limit = 100, int offset = 0}) async =>
      (stations: [_st('j', 'Radio Jazz')], raw: 1);

  @override
  Future<List<RadioCountry>> countries() async => const [
        RadioCountry(name: 'Italy', code: 'IT', stationCount: 2),
        RadioCountry(name: 'France', code: 'FR', stationCount: 1),
      ];

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<void> _settle(WidgetTester t) async {
  // The catalog writes its copy off thread: event turns until nothing moves.
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() => pumpEventQueue(times: 100));
    await t.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  late Harness h;
  late _Client client;

  Future<void> open(
    WidgetTester t, {
    String region = 'lombardia',
    double scale = 1,
    Size size = const Size(400, 1400),
    List<Override> extra = const [],
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t, radio: true);
    await h.store.writeSettings(h.store.readSettings().copyWith(radioCountry: 'IT', radioRegion: region));
    client = _Client();
    final dir = tempDir('search_radio');
    await h.pump(t, const Scaffold(body: SearchRadioSection(bar: null, oneRow: false)), textScale: scale, extraOverrides: [
      radioClientProvider.overrideWithValue(client),
      radioCatalogProvider.overrideWith((ref) async => RadioCatalog(client, dir.path)),
      ...extra,
    ]);
    await _settle(t);
    // Real file I/O and one isolate per shelf, in any order: wait until neither shelf is still loading.
    if (extra.isEmpty) {
      await pumpUntil(
        t,
        () => find.text('Radio Lontana').evaluate().isNotEmpty && find.byType(Skeleton).evaluate().isEmpty,
        reason: 'both shelves',
      );
    }
  }

  testWidgets('without a region no sheet opens until the row is tapped', (t) async {
    await open(t, region: '');
    expect(find.byType(RadioRegionSheet), findsNothing);
    await t.tap(find.byKey(const ValueKey('radio-pick-region')));
    await _settle(t);
    expect(find.byType(RadioRegionSheet), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('near you, most listened, genres; one request for the country', (t) async {
    await open(t);
    double y(String s) => t.getTopLeft(find.textContaining(s).first).dy;
    expect(y('Vicino a me'), lessThan(y('Le più ascoltate')));
    expect(y('Le più ascoltate'), lessThan(y('Generi')));
    expect(find.textContaining('Italia'), findsOneWidget);
    expect(find.text('Radio Vicina'), findsNWidgets(2));
    expect(find.text('Radio Lontana'), findsOneWidget);
    expect(client.countryRequests, 1);
    await h.dispose(t);
  });

  testWidgets('a card plays its shelf; long press opens the details', (t) async {
    await open(t);
    await t.tap(find.text('Radio Lontana'));
    await pumpUntil(t, () => h.backend.loadedUris.isNotEmpty, reason: 'the radio starts');
    expect(h.backend.loadedUris.single.uri.toString(), 'http://radio.test/b');
    await t.longPress(find.text('Radio Lontana'));
    await _settle(t);
    expect(find.byType(RadioStationSheet), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('«Cambia» of the country chooses it and closes', (t) async {
    await open(t);
    await t.tap(find.bySemanticsLabel('Cambia paese'));
    await _settle(t);
    await t.tap(find.text('Francia'));
    await _settle(t);
    expect(find.byType(RadioRegionSheet), findsNothing);
    final settings = ProviderScope.containerOf(t.element(find.byType(SearchRadioSection))).read(settingsProvider);
    expect((settings.radioCountry, settings.radioRegion), ('FR', ''));
    await h.dispose(t);
  });

  testWidgets('one character asks nothing and says why', (t) async {
    await open(t);
    await t.enterText(find.byType(TextField), 'z');
    await t.pump(const Duration(seconds: 1));
    await _settle(t);
    expect(find.text('Scrivi almeno 2 caratteri per cercare.'), findsOneWidget);
    expect(client.names, isEmpty);
    await h.dispose(t);
  });

  testWidgets('the same country chosen again keeps the region', (t) async {
    await open(t);
    await t.tap(find.bySemanticsLabel('Cambia paese'));
    await _settle(t);
    await t.tap(find.text('Italia').last);
    await _settle(t);
    final settings = ProviderScope.containerOf(t.element(find.byType(SearchRadioSection))).read(settingsProvider);
    expect((settings.radioCountry, settings.radioRegion), ('IT', 'lombardia'));
    await h.dispose(t);
  });

  testWidgets('«Riprova» of a shelf shows loading at once, on both', (t) async {
    final gate = Completer<void>();
    final calls = [0, 0];
    Future<RadioList> load(int i) async {
      if (calls[i]++ > 0) await gate.future;
      throw const RadioOffline();
    }

    await open(t, extra: [
      nearYouProvider.overrideWith((ref) => load(0)),
      radioCountryStationsProvider.overrideWith((ref) => load(1)),
    ]);
    expect(find.text('Riprova'), findsNWidgets(2));
    await t.tap(find.text('Riprova').first);
    await _settle(t);
    expect((find.text('Riprova').evaluate().length, find.byType(Skeleton).evaluate().length), (1, 1));
    await t.tap(find.text('Riprova'));
    await _settle(t);
    expect((find.text('Riprova').evaluate().length, find.byType(Skeleton).evaluate().length), (0, 2));
    expect(calls, [2, 2]);
    gate.complete();
    await _settle(t);
    await h.dispose(t);
  });

  testWidgets('each shelf loads and fails on its own', (t) async {
    final never = Completer<RadioList>();
    var fail = true;
    await open(t, extra: [
      nearYouProvider.overrideWith((ref) async => fail ? throw const RadioOffline() : RadioList([_st('n', 'Ripresa')])),
      radioCountryStationsProvider.overrideWith((ref) => never.future),
    ]);
    expect(find.text('Non riesco a caricare le radio'), findsOneWidget);
    expect(find.byType(Skeleton), findsOneWidget);
    fail = false;
    await t.tap(find.text('Riprova'));
    await _settle(t);
    expect(find.text('Ripresa'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('an old copy says when it is from', (t) async {
    await open(t, extra: [
      radioCountryStationsProvider
          .overrideWith((ref) async => RadioList([_st('n', 'Vecchia')], stale: true, fetchedAt: DateTime(2026, 10, 1))),
    ]);
    expect(find.textContaining('Non in linea, elenco del'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a genre opens its page', (t) async {
    await open(t);
    await t.tap(find.byKey(const ValueKey('genre-jazz')));
    await _settle(t);
    expect(find.byType(RadioGenreScreen), findsOneWidget);
    expect(find.text('Radio Jazz'), findsOneWidget);
    await h.dispose(t);
  });

  for (final region in ['', 'lombardia']) {
    testWidgets('200% text at 360 dp has no overflow (region "$region")', (t) async {
      await open(t, region: region, scale: 2, size: const Size(360, 800));
      expect(t.takeException(), isNull);
      await h.dispose(t);
    });
  }

  testWidgets('a text sent from Library is written and searched by itself', (t) async {
    await open(t);
    final container = ProviderScope.containerOf(t.element(find.byType(SearchRadioSection)));
    container.read(radioPrefillProvider.notifier).set('jazz');
    await _settle(t);
    expect(t.widget<TextField>(find.byType(TextField)).controller!.text, 'jazz');
    expect(find.text('Risultati'), findsOneWidget);
    await pumpUntil(t, () => find.text('Trovata').evaluate().isNotEmpty, reason: 'the result row');
    expect(client.names, ['jazz']);
    expect(container.read(radioPrefillProvider), isNull);
    await h.dispose(t);
  });
}
