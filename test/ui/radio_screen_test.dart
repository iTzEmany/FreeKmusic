// The discovery behaviour, in Search › Radio since fase 267 (the saved page: radio_library_page_test).
import 'dart:async';

import 'package:codecore/core/network_kind.dart';
import 'package:codecore/ui/widgets/skeleton.dart';
import 'package:codecore/data/repositories/radio_repository.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show networkProbeProvider;
import 'package:codecore/providers/radio_genre_provider.dart';
import 'package:codecore/providers/radio_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/services/radio/radio_browser_client.dart';
import 'package:codecore/services/radio/radio_catalog.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/ui/screens/radio/radio_region_sheet.dart';
import 'package:codecore/ui/screens/search/search_radio_section.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';
import '../support/mark_finder.dart';

Future<void> _settle(WidgetTester tester) async {
  // In-memory fakes and an in-process db: event-loop turns deliver the results, no clock needed.
  await tester.runAsync(() => pumpEventQueue(times: 100));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

RadioStation st(String id, String name, {String state = 'Lombardia'}) => RadioStation(
    id: id, name: name, streamUrl: 'http://radio.test/$id', state: state, codec: 'MP3', bitrate: 128);

NetworkProbe _probe(bool metered) {
  const channel = MethodChannel('test/net');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel, (call) async => {'metered': metered, 'online': true});
  return NetworkProbe(channel: channel, android: true);
}

final near = [st('n1', 'Radio Vicina Uno'), st('n2', 'Radio Vicina Due')];
final top = [st('t1', 'Radio Nazionale', state: '')];

class _Genre extends RadioGenreNotifier {
  _Genre(super.key, this.load);

  final Future<List<RadioStation>> Function(String) load;

  @override
  Future<GenreStations> build() async => GenreStations(await load(key.tag), finished: true);
}

// Changed by 270.8: names and texts of the glossary.
void main() {
  late Harness h;
  late RadioRepository repo;

  Future<void> open(
    WidgetTester tester, {
    String region = 'lombardia',
    List<RadioStation> saved = const [],
    bool stale = false,
    Future<List<RadioStation>> Function(String)? search,
    Future<List<RadioStation>> Function(String)? genre,
    bool metered = false,
    double height = 900,
    double width = 420,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, radio: true);
    repo = RadioRepository(h.db);
    await h.store.writeSettings(
        h.store.readSettings().copyWith(radioCountry: 'IT', radioRegion: region));
    await tester.runAsync(() async {
      for (final s in saved) {
        await repo.save(s);
      }
    });
    await h.pump(tester, const Scaffold(body: SearchRadioSection(bar: null, oneRow: false)), textScale: textScale, extraOverrides: [
      radioRefreshProvider.overrideWithValue(() async => false),
      networkProbeProvider.overrideWithValue(_probe(metered)),
      radioCountriesProvider.overrideWith(
          (ref) async => [const RadioCountry(name: 'Italy', code: 'IT', stationCount: 1797)]),
      nearYouProvider.overrideWith((ref) async =>
          ref.watch(settingsProvider.select((s) => s.radioRegion)).isEmpty
              ? null
              : RadioList(near, stale: stale, fetchedAt: DateTime(2026, 10, 1))),
      radioCountryStationsProvider.overrideWith((ref) async => RadioList(top)),
      radioSearchProvider.overrideWith((ref, q) => (search ?? (_) async => [near.first])(q)),
      radioGenreProvider.overrideWith2((key) => _Genre(key, genre ?? (_) async => [near.last])),
    ]);
    await _settle(tester);
  }

  testWidgets('with a region: the sections come in order, the saved stations are not among them',
      (tester) async {
    await open(tester, height: 3000); // the wrapped genres push later sections down
    expect(find.text('Radio salvate'), findsNothing);
    double y(String t) => tester.getTopLeft(find.textContaining(t)).dy;
    expect(y('Vicino a me'), lessThan(y('Le più ascoltate')));
    expect(y('Le più ascoltate'), lessThan(y('Generi')));
    expect(find.text('Radio Vicina Uno'), findsOneWidget);
    expect(find.text('Lombardia'), findsNWidgets(2)); // under each card
    await h.dispose(tester);
  });

  testWidgets('a list read from the old copy says when it is from', (tester) async {
    await open(tester, stale: true);
    expect(find.textContaining('Non in linea, elenco del'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a tap plays the list it came from; next goes to the next station', (tester) async {
    await open(tester);
    await tester.tap(find.text('Radio Vicina Uno'));
    await pumpUntil(tester, () => h.handler.isRadio && h.backend.loadedUris.isNotEmpty, reason: 'the radio starts');
    expect(h.handler.isRadio, isTrue);
    expect(h.backend.loadedUris.single.uri.toString(), 'http://radio.test/n1');
    await tester.runAsync(h.handler.skipToNext);
    expect(h.backend.loadedUris.last.uri.toString(), 'http://radio.test/n2');
    await h.dispose(tester);
  });

  testWidgets('on mobile data the first radio says what it costs, once', (tester) async {
    await open(tester, metered: true);
    await tester.tap(find.text('Radio Vicina Uno'));
    await pumpUntil(tester, () => find.text('La radio usa circa 1 MB al minuto di dati.').evaluate().isNotEmpty, reason: 'the mobile data notice');
    expect(find.text('La radio usa circa 1 MB al minuto di dati.'), findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.byType(SearchRadioSection))).clearSnackBars();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Radio Vicina Due'));
    await pumpUntil(tester, () => h.backend.loadedUris.length >= 2, reason: 'the second radio starts');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100))); // negative wait: the notice must not come back
    await tester.pump();
    expect(find.text('La radio usa circa 1 MB al minuto di dati.'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('on wifi there is no notice', (tester) async {
    await open(tester);
    await tester.tap(find.text('Radio Vicina Uno'));
    await pumpUntil(tester, () => h.backend.loadedUris.isNotEmpty, reason: 'the radio starts');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100))); // negative wait: no notice may appear
    await tester.pump();
    expect(find.text('La radio usa circa 1 MB al minuto di dati.'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the star saves a station and takes it out again', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'rtl');
    await tester.pump(const Duration(milliseconds: 500));
    await _settle(tester);
    await tester.tap(markIcon(Icons.favorite_border_rounded).first);
    await _settle(tester);
    expect((await tester.runAsync(repo.getAll))!.map((r) => r.stationId), ['n1']);
    await tester.tap(markIcon(Icons.favorite_rounded).first);
    await _settle(tester);
    expect(await tester.runAsync(repo.getAll), isEmpty);
    await h.dispose(tester);
  });

  testWidgets('search: two letters, the results replace the sections', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'rtl');
    await tester.pump(const Duration(milliseconds: 500));
    await _settle(tester);
    expect(find.text('Risultati'), findsOneWidget);
    expect(find.textContaining('Vicino a me'), findsNothing);
    expect(find.text('Radio Vicina Uno'), findsOneWidget);
    expect(find.text('Solo Italia'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('search that fails shows the message and «Riprova»', (tester) async {
    await open(tester, search: (_) async => throw const RadioOffline());
    await tester.enterText(find.byType(TextField), 'rtl');
    await tester.pump(const Duration(milliseconds: 500));
    await _settle(tester);
    expect(find.text('Non riesco a caricare le radio'), findsOneWidget);
    expect(find.text('Riprova'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('search without matches says so', (tester) async {
    await open(tester, search: (_) async => const []);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump(const Duration(milliseconds: 500));
    await _settle(tester);
    expect(find.text('Nessuna radio trovata'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('genres: 2 uniform columns at 360 dp', (tester) async {
    await open(tester, width: 360, height: 3000);
    final x = {
      for (final t in ['pop', 'rock', 'classic rock', 'jazz'])
        tester.getTopLeft(find.byKey(ValueKey('genre-$t'))).dx,
    };
    expect(x.length, 2);
    expect(tester.getSize(find.byKey(const ValueKey('genre-pop'))).height, greaterThanOrEqualTo(56));
    await h.dispose(tester);
  });

  testWidgets('a list that is loading shows a skeleton, not a spinner', (tester) async {
    final never = Completer<List<RadioStation>>();
    await open(tester, genre: (_) => never.future);
    await tester.ensureVisible(find.byKey(const ValueKey('genre-jazz')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('genre-jazz')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(Skeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('clearing the search brings the sections back at once', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'rtl');
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Risultati'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.text('Risultati'), findsNothing);
    expect(find.text('Generi'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('genres at 1.3x text: one column (threshold)', (tester) async {
    await open(tester, width: 360, height: 3000, textScale: 1.3);
    expect(
        tester.getTopLeft(find.byKey(const ValueKey('genre-rock'))).dy,
        greaterThan(tester.getTopLeft(find.byKey(const ValueKey('genre-pop'))).dy));
    await h.dispose(tester);
  });

  testWidgets('only spaces clear the search at once', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'rtl');
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Risultati'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '  ');
    await tester.pump();
    expect(find.text('Risultati'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the query is trimmed', (tester) async {
    final seen = <String>[];
    await open(tester, search: (q) async {
      seen.add(q);
      return [near.first];
    });
    await tester.enterText(find.byType(TextField), ' rtl ');
    await tester.pump(const Duration(milliseconds: 500));
    expect(seen, ['rtl']);
    await h.dispose(tester);
  });

  testWidgets('leaving the screen during the debounce does not throw', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'rtl');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('genres at 2.0x text: one column, no overflow', (tester) async {
    await open(tester, width: 360, height: 3000, textScale: 2.0);
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.byKey(const ValueKey('genre-rock'))).dx,
        tester.getTopLeft(find.byKey(const ValueKey('genre-pop'))).dx);
    await h.dispose(tester);
  });

  testWidgets('a genre tile opens the page of that genre', (tester) async {
    await open(tester);
    expect(
      find.ancestor(of: find.byKey(const ValueKey('genre-jazz')), matching: find.byType(SliverGrid)),
      findsOneWidget,
    );
    expect(find.textContaining('▾'), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('genre-jazz')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('genre-jazz')));
    await _settle(tester);
    expect(find.text('Radio Vicina Due'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await _settle(tester);
    expect(find.text('Generi'), findsOneWidget);
    expect(find.text('Radio Vicina Due'), findsOneWidget); // its card under «Vicino a me», not the page
    await h.dispose(tester);
  });

  testWidgets('the region sheet changes country and starts the choice again', (tester) async {
    await open(tester);
    await tester.tap(find.bySemanticsLabel('Cambia regione'));
    await _settle(tester);
    expect(find.byKey(const ValueKey('radio-country')), findsOneWidget);
    expect(find.text('Paese: Italia'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('region-piemonte')), 100,
        scrollable: find.descendant(
            of: find.byType(RadioRegionSheet), matching: find.byType(Scrollable)));
    await tester.tap(find.byKey(const ValueKey('region-piemonte')));
    await _settle(tester);
    expect(find.textContaining('Vicino a me  Piemonte'), findsOneWidget);
    await h.dispose(tester);
  });
}
