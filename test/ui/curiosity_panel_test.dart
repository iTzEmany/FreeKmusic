import 'dart:async';

import 'package:codecore/services/net/web_client.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/artist_info_repository.dart';
import 'package:codecore/providers/cache_for.dart';
import 'package:codecore/providers/database_providers.dart' show artistInfoProvider;
import 'package:codecore/providers/translation_providers.dart';
import 'package:codecore/services/lyrics/lyrics_translator.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_curiosity.dart';
import 'package:codecore/providers/online_providers.dart';
import 'package:codecore/providers/player_streams.dart' show ShadowWait, shadowWaitProvider;
import 'package:codecore/services/online/catalog/curiosity_finder.dart';
import 'package:codecore/ui/screens/now_playing/curiosity_panel.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_cards.dart' show NpCard, StreamCardsWait;
import 'package:codecore/ui/screens/now_playing/panel_ids.dart';
import 'package:codecore/ui/widgets/skeleton.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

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

Future<void> _see(WidgetTester t, Finder f) => pumpUntil(t, () => f.evaluate().isNotEmpty, reason: '$f');

/// Gates the translation until the test lets it go.
class _Translator extends Fake implements LyricsTranslator {
  final gate = Completer<void>();
  var done = false;

  @override
  Future<bool> isModelReady(String lang) async => true;

  @override
  Future<List<String>> translateLines(List<String> lines, {required String from, required String to}) async {
    await gate.future;
    done = true;
    return [for (final l in lines) '[$to] $l'];
  }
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
    String? bio,
    ValueNotifier<bool>? shown,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t, tracks: 1);
    await t.runAsync(() => h.db.update(h.db.tracks).write(TracksCompanion(
      artist: const Value('Band'),
      curiosities: Value(song == null ? null : '$song\nhttps://it.wikipedia.org/wiki/Song'),
    )));
    if (bio != null) {
      await t.runAsync(() => ArtistInfoRepository(h.db)
          .save('Band', body: bio, source: Uri.parse('https://it.wikipedia.org/wiki/Band'), lang: 'it'));
    }
    final track = (await t.runAsync(() => h.db.select(h.db.tracks).getSingle()))!;
    await h.pump(
      t,
      Scaffold(
        body: Builder(
          builder: (context) => Theme(
            data: Theme.of(context).copyWith(visualDensity: VisualDensity.compact),
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
              child: shown == null
                  ? CuriosityPanel(track: track, top: top)
                  : ValueListenableBuilder(
                      valueListenable: shown,
                      builder: (_, v, _) => v ? CuriosityPanel(track: track, top: top) : const SizedBox.shrink(),
                    ),
            ),
          ),
        ),
      ),
      extraOverrides: [
        curiosityFinderProvider.overrideWithValue(_Finder(answer ?? () async => const CuriosityPair())),
      ],
    );
    // The panel's reads are done: the artist's bio has answered.
    final container = ProviderScope.containerOf(t.element(find.byType(MaterialApp)));
    await pumpUntil(t, () => container.read(artistInfoProvider('Band')).hasValue, reason: 'bio read');
    await t.pump();
  }

  Future<void> search(WidgetTester t) async {
    await t.tap(find.text('Cerca curiosità'));
    await t.pump();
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
    await _see(t, find.text('Nessuna curiosità trovata'));
    await h.dispose(t);
  });

  testWidgets('nothing found', (t) async {
    await open(t);
    await search(t);
    await _see(t, find.text('Nessuna curiosità trovata'));
    expect(find.text('Cerca ancora'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a search that throws shows the error, not an endless spinner', (t) async {
    await open(t, answer: () async => throw StateError('boom'));
    await search(t);
    await _see(t, find.text('Servizio non disponibile'));
    expect(find.text('Cerco curiosità…'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await h.dispose(t);
  });

  testWidgets('a failed refresh keeps the saved text, with the error above it', (t) async {
    await open(t, song: 'Testo salvato', answer: () async => throw StateError('boom'));
    await t.tap(find.text('Aggiorna'));
    await _see(t, find.text('Servizio non disponibile'));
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
    await t.pumpAndSettle();
    expect(t.getSize(find.text(text)).height, greaterThan(folded));
    await h.dispose(t);
  });

  for (final (name, error) in [('failed', StateError('x') as Object), ('refused', const RateLimitedException(429))]) {
    testWidgets('a source that $name shows «Servizio non disponibile», not «nothing found»', (t) async {
      await open(t, answer: () async => CuriosityPair(songError: error));
      await search(t);
      await _see(t, find.text('Servizio non disponibile'));
      expect(find.text('Nessuna curiosità trovata'), findsNothing);
      await h.dispose(t);
    });
  }

  testWidgets('only the artist is known: the bio is shown, not «never searched»', (t) async {
    await open(t, bio: 'Una band.');
    await _see(t, find.text('Una band.'));
    expect(find.text('Curiosità non ancora cercate'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('a retry hides the error while it runs', (t) async {
    var gate = Completer<CuriosityPair>();
    await open(t, answer: () => gate.future);
    await search(t);
    gate.completeError(StateError('boom'));
    await _see(t, find.text('Riprova'));
    gate = Completer<CuriosityPair>();
    await t.tap(find.text('Riprova'));
    await t.pump();
    expect(find.text('Servizio non disponibile'), findsNothing);
    expect(find.text('Cerco curiosità…'), findsOneWidget);
    gate.complete(const CuriosityPair());
    await _see(t, find.text('Nessuna curiosità trovata'));
    await h.dispose(t);
  });

  testWidgets('a search outlives a panel closed for more than the cache time, and is not repeated', (t) async {
    final shown = ValueNotifier(true);
    addTearDown(shown.dispose);
    final gate = Completer<CuriosityPair>();
    var calls = 0;
    await open(t, shown: shown, answer: () {
      calls++;
      return gate.future;
    });
    await search(t);
    await pumpUntil(t, () => calls == 1, reason: 'asked');
    shown.value = false;
    await t.pump();
    await t.pump(kFamilyCache + const Duration(seconds: 1));
    shown.value = true;
    await t.pump();
    expect(find.text('Cerco curiosità…'), findsOneWidget);
    gate.complete(const CuriosityPair());
    await _see(t, find.text('Nessuna curiosità trovata'));
    expect(calls, 1);
    await h.dispose(t);
  });

  testWidgets('a short tab change keeps how the search went', (t) async {
    final shown = ValueNotifier(true);
    addTearDown(shown.dispose);
    await open(t, shown: shown);
    await search(t);
    await _see(t, find.text('Nessuna curiosità trovata'));
    shown.value = false;
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    shown.value = true;
    await t.pump();
    expect(find.text('Nessuna curiosità trovata'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a translation that ends after new text arrived is dropped', (t) async {
    final translator = _Translator();
    final text = ValueNotifier('Old words');
    addTearDown(text.dispose);
    final h = await Harness.create(t, tracks: 0);
    await h.pump(
      t,
      Scaffold(
        body: ValueListenableBuilder(
          valueListenable: text,
          builder: (_, v, _) => CuriosityText(heading: const Text('h'), text: v, lang: 'en'),
        ),
      ),
      extraOverrides: [lyricsTranslatorProvider.overrideWithValue(translator)],
    );
    await t.tap(find.byKey(const ValueKey('curiosity-translate')));
    await t.pump();
    text.value = 'New words';
    await t.pump();
    translator.gate.complete();
    await pumpUntil(t, () => translator.done && find.byType(CircularProgressIndicator).evaluate().isEmpty, reason: 'translated');
    expect(find.text('New words'), findsOneWidget);
    expect(find.text('[it] Old words'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('200 % at 320 dp: the source row does not overflow', (t) async {
    await open(t, song: 'Testo salvato', textScale: 2, size: const Size(320, 3000));
    await _see(t, find.text('Testo salvato'));
    expect(t.takeException(), isNull);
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
