// Fase 267 (267.4): a genre's page loads more while scrolling.
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/providers/radio_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/services/radio/radio_browser_client.dart';
import 'package:codecore/services/radio/radio_catalog.dart';
import 'package:codecore/ui/screens/radio/radio_genre_screen.dart';
import 'package:codecore/ui/screens/radio/radio_station_row.dart';
import 'package:codecore/ui/screens/radio/radio_station_sheet.dart';
import 'package:codecore/ui/widgets/cc_app_bar.dart';
import 'package:codecore/ui/widgets/skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/temp_dir.dart';
import '../support/wait_until.dart';

RadioStation _st(int i) =>
    RadioStation(id: 's$i', name: 'Station $i', streamUrl: 'http://radio.test/$i', codec: 'MP3', bitrate: 128);

class _Client implements RadioBrowserClient {
  _Client(this.total);

  final int total;
  final asked = <int>[];
  final failAt = <int>{};

  /// Held answers while set.
  Completer<void>? gate;

  /// Stations per page when set: a full page of rows where few are playable.
  int? playable;

  @override
  Future<({List<RadioStation> stations, int raw})> searchPage(
      {String? name, String? tag, String? countryCode, int limit = 100, int offset = 0}) async {
    asked.add(offset);
    await gate?.future;
    if (failAt.contains(offset)) throw const RadioOffline();
    final list = [for (var i = offset; i < total && i < offset + limit; i++) _st(i)];
    if (playable case final n?) return (stations: [for (var i = 0; i < n; i++) _st(offset + i)], raw: limit);
    return (stations: list, raw: list.length);
  }

  @override
  Future<List<RadioCountry>> countries() async => const [RadioCountry(name: 'Italy', code: 'IT', stationCount: 1)];

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(() => pumpEventQueue(times: 100));
    await t.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  late Harness h;
  late _Client client;

  Future<void> open(WidgetTester t, {int total = 120, Set<int> failAt = const {}, double scale = 1, int? playable}) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t, radio: true);
    await h.store.writeSettings(h.store.readSettings().copyWith(radioCountry: 'IT'));
    client = _Client(total)
      ..failAt.addAll(failAt)
      ..playable = playable;
    final dir = tempDir('radio_genre');
    await h.pump(t, const RadioGenreScreen(tag: 'jazz'), textScale: scale, extraOverrides: [
      radioClientProvider.overrideWithValue(client),
      radioCatalogProvider.overrideWith((ref) async => RadioCatalog(client, dir.path)),
    ]);
    await _settle(t);
  }

  Finder row(int i) => find.text('Station $i');

  Future<void> scrollToEnd(WidgetTester t) async {
    final position = t.state<ScrollableState>(find.byType(Scrollable).first).position;
    position.jumpTo(position.maxScrollExtent);
    await _settle(t);
  }

  testWidgets('50, then 100, then 120, then it stops', (t) async {
    await open(t);
    expect(client.asked, [0]);
    await scrollToEnd(t);
    expect(client.asked, [0, 50]);
    await scrollToEnd(t);
    await scrollToEnd(t);
    await scrollToEnd(t);
    expect(client.asked, [0, 50, 100]);
    expect(row(119), findsOneWidget);
    expect(find.byKey(const ValueKey('radio-more')), findsNothing);
    await h.dispose(t);
  });

  testWidgets('a failed second page keeps the first; only «Riprova» asks again', (t) async {
    await open(t, failAt: {50});
    await scrollToEnd(t);
    await scrollToEnd(t);
    expect(find.text('Non riesco a caricarne altre'), findsOneWidget);
    expect(client.asked, [0, 50]);
    expect(row(49), findsOneWidget);
    client.failAt.clear();
    await t.tap(find.text('Riprova'));
    await _settle(t);
    expect(client.asked, [0, 50, 50]);
    await h.dispose(t);
  });

  testWidgets('a failed first page shows «Riprova»', (t) async {
    await open(t, failAt: {0});
    expect(find.text('Non riesco a caricare le radio'), findsOneWidget);
    client.failAt.clear();
    await t.tap(find.text('Riprova'));
    await _settle(t);
    expect(row(0), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('the title is the page title', (t) async {
    await open(t);
    expect(find.byType(CcAppBar), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('«Riprova» of the first page shows loading and asks once', (t) async {
    await open(t, failAt: {0});
    client.failAt.clear();
    client.gate = Completer<void>();
    await t.tap(find.text('Riprova'));
    await _settle(t);
    expect(find.text('Riprova'), findsNothing);
    expect(find.byType(Skeleton), findsOneWidget);
    expect(client.asked, [0, 0]);
    client.gate!.complete();
    await _settle(t);
    expect(row(0), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a short first page asks the next ones by itself, at most four', (t) async {
    await open(t, playable: 1);
    await _settle(t);
    await _settle(t);
    expect(client.asked, [0, 50, 100, 150, 200]);
    expect(find.byKey(const ValueKey('radio-more')), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a row past the queue cap plays that station, in a queue of 200', (t) async {
    await open(t, total: 250);
    for (var i = 0; i < 6; i++) {
      await scrollToEnd(t);
    }
    await t.scrollUntilVisible(row(230), -200, scrollable: find.byType(Scrollable).first);
    await _settle(t);
    await t.tap(row(230));
    await pumpUntil(t, () => h.backend.loadedUris.isNotEmpty, reason: 'the radio starts');
    expect(h.backend.loadedUris.single.uri.toString(), 'http://radio.test/230');
    expect(h.handler.queueIds, hasLength(200));
    await t.runAsync(h.handler.skipToNext);
    expect(h.backend.loadedUris.last.uri.toString(), 'http://radio.test/231');
    await h.dispose(t);
  });

  testWidgets('the field filters what is loaded and asks no more pages', (t) async {
    await open(t);
    await t.enterText(find.byType(TextField), 'Station 4');
    await t.pump(const Duration(seconds: 1));
    await _settle(t);
    expect(find.byType(RadioStationRow).evaluate(), isNotEmpty);
    expect(row(1), findsNothing);
    expect(client.asked, [0]);
    await t.enterText(find.byType(TextField), 'zzz');
    await t.pump(const Duration(seconds: 1));
    await _settle(t);
    expect(find.text('Nessuna radio trovata'), findsOneWidget);
    expect(client.asked, [0]);
    await t.tap(find.byKey(const ValueKey('radio-more')));
    await _settle(t);
    expect(client.asked, [0, 50]);
    await h.dispose(t);
  });

  testWidgets('a tap plays with every loaded station as the queue; long press opens the sheet', (t) async {
    await open(t);
    await t.tap(row(2));
    await pumpUntil(t, () => h.backend.loadedUris.isNotEmpty, reason: 'the radio starts');
    expect(h.backend.loadedUris.single.uri.toString(), 'http://radio.test/2');
    await t.runAsync(h.handler.skipToNext);
    expect(h.backend.loadedUris.last.uri.toString(), 'http://radio.test/3');
    await t.longPress(row(1));
    await _settle(t);
    expect(find.byType(RadioStationSheet), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('«Solo Italia» is the same setting, and reloads', (t) async {
    await open(t);
    final before = h.store.readSettings().radioOnlyCountry;
    await t.tap(find.byKey(const ValueKey('radio-only-country')));
    await _settle(t);
    expect(client.asked, [0, 0]);
    final element = t.element(find.byType(RadioGenreScreen));
    expect(ProviderScope.containerOf(element).read(settingsProvider).radioOnlyCountry, !before);
    await h.dispose(t);
  });

  testWidgets('200% text at 360 dp has no overflow, with a failed page too', (t) async {
    await open(t, scale: 2, failAt: {50});
    await scrollToEnd(t);
    await scrollToEnd(t);
    expect(t.takeException(), isNull);
    expect(find.byType(Skeleton), findsNothing);
    await h.dispose(t);
  });
}
