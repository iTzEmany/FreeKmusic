import 'dart:async';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/online_providers.dart';
import 'package:codecore/providers/player_streams.dart' show ShadowWait, shadowWaitProvider;
import 'package:codecore/services/online/catalog/curiosity_finder.dart';
import 'package:codecore/ui/screens/now_playing/curiosity_panel.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_cards.dart' show NpCard, StreamCardsWait;
import 'package:codecore/ui/screens/now_playing/panel_ids.dart';
import 'package:codecore/ui/widgets/skeleton.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

class _Finder extends Fake implements CuriosityFinder {
  _Finder(this.answer);

  final Future<CuriosityPair> Function() answer;

  @override
  Future<CuriosityPair> find(
    String title,
    String artist,
    String lang, {
    String? isrc,
    int durationMs = 0,
    cancel,
  }) => answer();
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(pumpEventQueue);
    await t.pump();
  }
  await t.pump(const Duration(milliseconds: 300));
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  late Harness h;

  Future<void> open(
    WidgetTester t, {
    String? song,
    Future<CuriosityPair> Function()? answer,
    Widget? top,
    double textScale = 1,
    Size size = const Size(400, 1200),
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t, tracks: 1);
    await t.runAsync(() => h.db.update(h.db.tracks).write(TracksCompanion(
      artist: const Value('Band'),
      curiosities: Value(song == null ? null : '$song\nhttps://it.wikipedia.org/wiki/Song'),
    )));
    final track = (await t.runAsync(() => h.db.select(h.db.tracks).getSingle()))!;
    await h.pump(
      t,
      Scaffold(
        body: Builder(
          builder: (context) => Theme(
            data: Theme.of(context).copyWith(visualDensity: VisualDensity.compact),
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
              child: CuriosityPanel(track: track, top: top),
            ),
          ),
        ),
      ),
      extraOverrides: [
        curiosityFinderProvider.overrideWithValue(_Finder(answer ?? () async => const CuriosityPair())),
      ],
    );
    await _settle(t);
  }

  Future<void> search(WidgetTester t) async {
    await t.tap(find.text('Cerca curiosità'));
    await _settle(t);
  }

  testWidgets('never searched, with the proposal on top', (t) async {
    await open(t, top: const Text('proposal'));
    expect(find.text('Curiosità non ancora cercate'), findsOneWidget);
    expect(t.getTopLeft(find.text('proposal')).dy, lessThan(t.getTopLeft(find.text('Curiosità non ancora cercate')).dy));
    await h.dispose(t);
  });

  testWidgets('searching', (t) async {
    final gate = Completer<CuriosityPair>();
    await open(t, answer: () => gate.future);
    await search(t);
    expect(find.text('Cerco curiosità…'), findsOneWidget);
    gate.complete(const CuriosityPair());
    await _settle(t);
    await h.dispose(t);
  });

  testWidgets('nothing found', (t) async {
    await open(t);
    await search(t);
    expect(find.text('Nessuna curiosità trovata'), findsOneWidget);
    expect(find.text('Cerca ancora'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a search that throws shows the error, not an endless spinner', (t) async {
    await open(t, answer: () async => throw StateError('boom'));
    await search(t);
    expect(find.text('Servizio non disponibile'), findsOneWidget);
    expect(find.text('Cerco curiosità…'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await h.dispose(t);
  });

  testWidgets('a failed refresh keeps the saved text, with the error above it', (t) async {
    await open(t, song: 'Testo salvato', answer: () async => throw StateError('boom'));
    await t.tap(find.text('Aggiorna'));
    await _settle(t);
    expect(
      t.getTopLeft(find.text('Servizio non disponibile')).dy,
      lessThan(t.getTopLeft(find.text('Testo salvato')).dy),
    );
    await h.dispose(t);
  });

  testWidgets('200 % at 360 dp: «Mostra tutto» opens the text, buttons at least 48x48', (t) async {
    // Fits in five lines at 100 %, not at 200 %.
    final text = List.generate(8, (i) => 'Frase numero $i.').join(' ');
    await open(t, song: text, textScale: 2, size: const Size(360, 3000));
    expect(t.takeException(), isNull);
    for (final b in t.widgetList(find.bySubtype<TextButton>())) {
      final size = t.getSize(find.byWidget(b));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
    final folded = t.getSize(find.text(text)).height;
    await t.tap(find.text('Mostra tutto'));
    await _settle(t);
    expect(t.getSize(find.text(text)).height, greaterThan(folded));
    await h.dispose(t);
  });

  for (final panel in PlayerPanel.values) {
    testWidgets('StreamCardsWait(panel: ${panel.name}): its skeleton, then the unavailable state', (t) async {
      final h = await Harness.create(t, tracks: 0);
      await h.pump(
        t,
        Scaffold(body: StreamCardsWait(trackId: -1, panel: panel)),
        extraOverrides: [shadowWaitProvider.overrideWith((ref, id) => Stream.value(ShadowWait.unavailable))],
      );
      expect(find.byType(Skeleton), findsOneWidget);
      expect(find.text('Crediti e dettagli'), findsNothing);
      await t.pump(StreamCardsWait.wait);
      await t.pump();
      expect(find.byType(Skeleton), findsNothing);
      expect(find.text('Non disponibile'), findsOneWidget);
      expect(find.byType(NpCard), findsNothing);
      expect(t.getSize(find.byType(FilledButton)).height, greaterThanOrEqualTo(48));
      await h.dispose(t);
    });
  }
}
