// Fase 267 (267.5): Library › Radio, only the saved stations.
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/radio_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/providers/connectivity_providers.dart';
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/radio_providers.dart';
import 'package:codecore/providers/ui_providers.dart';
import 'package:codecore/services/radio/radio_browser_client.dart';
import 'package:codecore/ui/screens/radio/radio_region_sheet.dart';
import 'package:codecore/ui/screens/radio/radio_screen.dart';
import 'package:codecore/ui/widgets/page_frame.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/mark_finder.dart';
import '../support/app_harness.dart';
import '../support/wait_until.dart';

/// Any request is a failure of the page.
class _NoClient implements RadioBrowserClient {
  var asked = 0;

  @override
  dynamic noSuchMethod(Invocation i) {
    asked++;
    return super.noSuchMethod(i);
  }
}

class _FailingReorder extends RadioRepository {
  _FailingReorder(super.db);

  @override
  Future<void> reorder(List<String> ids) async => throw Exception('disk full');
}

RadioStation _st(String id, String name) => RadioStation(
    id: id, name: name, streamUrl: 'http://radio.test/$id', state: 'Lazio', codec: 'MP3', bitrate: 128);

// Changed by 270.8: names and texts of the glossary.
void main() {
  late Harness h;
  late RadioRepository repo;
  late _NoClient client;
  late int refreshes;

  /// Event-loop turns deliver the db streams; the pumps move the debounce and the routes.
  Future<void> settle(WidgetTester t) async {
    await t.runAsync(() => pumpEventQueue(times: 100));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
  }

  Future<void> open(
    WidgetTester t, {
    List<String> saved = const ['Charlie', 'Alfa', 'Bravo'],
    List<Override> extra = const [],
    Size size = const Size(400, 900),
    double scale = 1,
    bool failReorder = false,
    Map<String, int> addedAt = const {},
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t, radio: true);
    repo = RadioRepository(h.db);
    await t.runAsync(() async {
      for (final n in saved) {
        await repo.save(_st(n.toLowerCase(), n));
      }
      // Before the page listens: no stream to wake while writing.
      for (final MapEntry(:key, :value) in addedAt.entries) {
        await (h.db.update(h.db.radioStations)..where((r) => r.stationId.equals(key)))
            .write(RadioStationsCompanion(addedAt: Value(value)));
      }
    });
    client = _NoClient();
    refreshes = 0;
    await h.pump(t, const RadioScreen(), textScale: scale, extraOverrides: [
      radioClientProvider.overrideWithValue(client),
      radioRefreshProvider.overrideWithValue(() async {
        refreshes++;
        return false;
      }),
      if (failReorder) radioRepositoryProvider.overrideWithValue(_FailingReorder(h.db)),
      ...extra,
    ]);
    await settle(t);
  }

  ProviderContainer container(WidgetTester t) => ProviderScope.containerOf(t.element(find.byType(MaterialApp)));

  double y(WidgetTester t, String name) => t.getTopLeft(find.text(name)).dy;

  Future<void> drag(WidgetTester t, {Duration hold = Duration.zero}) async {
    final gesture = await t.startGesture(t.getCenter(find.byIcon(Icons.drag_handle_rounded).first));
    if (hold > Duration.zero) await t.pump(hold);
    await t.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, 18));
      await t.pump(const Duration(milliseconds: 20));
    }
    await gesture.up();
    await settle(t);
  }

  Future<List<String>> order(WidgetTester t) async => [for (final r in (await t.runAsync(repo.getAll))!) r.stationId];

  Future<void> sortBy(WidgetTester t, String criterion) async {
    await t.tap(find.byKey(const ValueKey('sort-button')));
    await settle(t);
    await t.tap(find.text(criterion).last);
    await settle(t);
  }

  Future<void> play(WidgetTester t, String name) async {
    await t.tap(find.text(name));
    await pumpUntil(t, () => h.handler.isRadio && h.backend.loadedUris.isNotEmpty, reason: 'the radio starts');
    await settle(t);
  }

  testWidgets('only the saved ones: no discovery, no region sheet, no request', (t) async {
    await open(t);
    expect(find.text('3 radio'), findsOneWidget);
    expect(find.textContaining('Vicino a me'), findsNothing);
    expect(find.text('Generi'), findsNothing);
    expect(find.byType(RadioRegionSheet), findsNothing);
    expect(client.asked, 0);
    expect(refreshes, 1); // the daily re-read of the saved ones stays
    await h.dispose(t);
  });

  testWidgets('«Il mio ordine»: the grip writes the new positions', (t) async {
    await open(t);
    await drag(t);
    expect(await order(t), ['alfa', 'bravo', 'charlie']);
    await h.dispose(t);
  });

  testWidgets('a finger that waits on the grip before moving still drags', (t) async {
    await open(t);
    await drag(t, hold: const Duration(seconds: 1));
    expect(await order(t), ['alfa', 'bravo', 'charlie']);
    await h.dispose(t);
  });

  testWidgets('a reorder that fails shows the message and keeps the old order', (t) async {
    await open(t, failReorder: true);
    await drag(t);
    expect(find.text('Non riesco a salvare il nuovo ordine. Riprova.'), findsOneWidget);
    expect(await order(t), ['charlie', 'alfa', 'bravo']);
    expect(y(t, 'Charlie'), lessThan(y(t, 'Alfa')));
    await h.dispose(t);
  });

  testWidgets('by name or date added there is no grip, and the choice is remembered', (t) async {
    await open(t);
    await sortBy(t, 'Nome');
    expect(y(t, 'Alfa'), lessThan(y(t, 'Bravo')));
    expect(y(t, 'Bravo'), lessThan(y(t, 'Charlie')));
    expect(find.byIcon(Icons.drag_handle_rounded), findsNothing);
    expect(h.store.readSettings().listSorts[ListScreen.radios.name], 'title:asc');
    await sortBy(t, 'Data di aggiunta');
    expect(find.byIcon(Icons.drag_handle_rounded), findsNothing);
    expect(await order(t), ['charlie', 'alfa', 'bravo']); // sorting never moves positions
    await sortBy(t, 'Il mio ordine');
    expect(find.byIcon(Icons.drag_handle_rounded), findsNWidgets(3));
    await h.dispose(t);
  });

  testWidgets('«Data di aggiunta» shows the newest first, then the oldest first', (t) async {
    // Added: Alfa, then Charlie, then Bravo (neither by name nor in the user's order).
    await open(t, addedAt: const {'alfa': 1000, 'charlie': 1001, 'bravo': 1002});
    await sortBy(t, 'Data di aggiunta');
    expect(y(t, 'Bravo'), lessThan(y(t, 'Charlie')));
    expect(y(t, 'Charlie'), lessThan(y(t, 'Alfa')));
    await sortBy(t, 'Data di aggiunta'); // the same criterion again turns it round
    expect(y(t, 'Alfa'), lessThan(y(t, 'Charlie')));
    expect(y(t, 'Charlie'), lessThan(y(t, 'Bravo')));
    await h.dispose(t);
  });

  testWidgets('the accent covers «In onda:» also when the title is inside it', (t) async {
    await open(t, extra: [onAirProvider.overrideWith((ref) => Stream.value('In'))]);
    await play(t, 'Alfa');
    final line = t.widget<RichText>(find.textContaining('In onda: In', findRichText: true).last);
    final spans = <String>[];
    line.text.visitChildren((s) {
      if (s is TextSpan && s.text != null) spans.add(s.text!);
      return true;
    });
    expect(spans.any((s) => s.endsWith('In onda: ')), isTrue, reason: '$spans');
    await h.dispose(t);
  });

  testWidgets('a text searches the saved names only and takes the grips away', (t) async {
    await open(t);
    await t.enterText(find.byType(TextField), 'alf');
    await settle(t);
    expect(find.text('Alfa'), findsOneWidget);
    expect(find.text('Bravo'), findsNothing);
    expect(find.byIcon(Icons.drag_handle_rounded), findsNothing);
    expect(client.asked, 0);
    await h.dispose(t);
  });

  testWidgets('no match: «Cerca «x» in Radio» writes the text in Search', (t) async {
    await open(t);
    await t.enterText(find.byType(TextField), 'zzz');
    await settle(t);
    expect(find.text('Nessuna radio salvata con «zzz»'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Cerca «zzz» in Radio'));
    await t.pump();
    expect(container(t).read(radioPrefillProvider), 'zzz');
    expect(container(t).read(searchSectionProvider), SearchSection.radio);
    expect(client.asked, 0);
    await h.dispose(t);
  });

  testWidgets('empty: «Cerca radio» leads to Search › Radio', (t) async {
    await open(t, saved: const []);
    expect(find.text('Nessuna radio salvata'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await t.tap(find.widgetWithText(FilledButton, 'Cerca radio'));
    await t.pump();
    expect(container(t).read(searchSectionProvider), SearchSection.radio);
    await h.dispose(t);
  });

  testWidgets('the last station removed with a text typed leaves the field', (t) async {
    await open(t, saved: const ['Alfa']);
    await t.enterText(find.byType(TextField), 'alf');
    await settle(t);
    await t.tap(markIcon(Icons.favorite_rounded));
    await settle(t);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Nessuna radio salvata'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a read error says so, with «Riprova» and the log', (t) async {
    await open(t, extra: [savedRadiosProvider.overrideWith((ref) => Stream.error(StateError('db')))]);
    expect(find.text('Non riesco a leggere le radio'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Riprova'), findsOneWidget);
    expect(find.text('Il database non risponde. Il problema è stato annotato nel File di diagnostica.'), findsOneWidget);
    expect(find.text('Apri il Registro'), findsNothing); // «Esporta diagnostica» is release only
    await h.dispose(t);
  });

  testWidgets('a saved station that stopped answering stays, marked', (t) async {
    await open(t, saved: const ['Muta']);
    await t.runAsync(() => repo.applyRefresh(const [], ['muta']));
    await settle(t);
    expect(find.textContaining('non risponde'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('the title on air is only on the station that plays', (t) async {
    await open(t, extra: [onAirProvider.overrideWith((ref) => Stream.value('Elisa, Luce'))]);
    expect(find.textContaining('In onda'), findsNothing);
    await play(t, 'Alfa');
    expect(find.textContaining('In onda: Elisa, Luce'), findsOneWidget);
    expect(
      t.getCenter(find.textContaining('In onda')).dy,
      inInclusiveRange(y(t, 'Alfa'), y(t, 'Bravo')),
    );
    expect(find.textContaining('MP3'), findsNWidgets(2)); // the others keep their line
    await h.dispose(t);
  });

  testWidgets('offline the list stays, without titles on air', (t) async {
    await open(t, extra: [
      onAirProvider.overrideWith((ref) => Stream.value('Elisa, Luce')),
      offlineProvider.overrideWith((ref) => Stream.value(true)),
    ]);
    await play(t, 'Alfa');
    expect(find.text('Sei offline.'), findsOneWidget);
    expect(find.textContaining('In onda'), findsNothing);
    expect(find.text('Bravo'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('at 200 % on 360 dp the title on air wraps, nothing overflows, targets are 48 dp', (t) async {
    const title = 'Un brano dal titolo davvero molto lungo che non sta in una riga';
    await open(t,
        size: const Size(360, 800),
        scale: 2,
        extra: [onAirProvider.overrideWith((ref) => Stream.value(title))]);
    final handle = t.ensureSemantics();
    // Checked before scrolling: a row half under the pinned field would read as small.
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(t, meetsGuideline(textContrastGuideline));
    handle.dispose();
    await t.scrollUntilVisible(find.text('Charlie'), 100, scrollable: find.byType(Scrollable).first);
    await play(t, 'Charlie');
    expect(t.getSize(find.textContaining(title)).height, greaterThan(100));
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('at 1920 px the list is 960 px wide and centred', (t) async {
    await open(t, size: const Size(1920, 900));
    final r = t.getRect(find.descendant(of: find.byType(PageFrame), matching: find.byType(ConstrainedBox)).first);
    expect((r.width, r.center.dx), (960, 960));
    await h.dispose(t);
  });
}
