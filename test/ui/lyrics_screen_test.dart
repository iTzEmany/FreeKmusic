import 'dart:async';

import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/credits_repository.dart';
import 'package:codecore/providers/lyrics_search_provider.dart';
import 'package:codecore/providers/online_providers.dart';
import 'package:codecore/services/online/catalog/lrclib_client.dart' show LyricsResult;
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/lyrics_panel_host.dart';
import '../support/wait_until.dart';
import '../support/enrich_fakes.dart';

void main() {
  testWidgets(
    'plain lyrics are shown with copy; the stored trivia is not (it lives in Now Playing)',
    (tester) async {
      tester.view.physicalSize = const Size(500, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 1);
      await tester.runAsync(() async {
        await (h.db.update(h.db.tracks)).write(
          const TracksCompanion(
            lyricsPlain: Value('Hello darkness\nmy old friend'),
            curiosities: Value(
              'A famous song.\nhttps://en.wikipedia.org/wiki/X',
            ),
          ),
        );
        final rows = await h.db.select(h.db.tracks).get();
        await h.handler.playQueue([QueueId(rows.single.id)], 0);
      });
      await h.pump(tester, const LyricsPanelHost());
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Hello darkness'), findsOneWidget);
      // The trivia box left the lyrics page (it lives in Now Playing now).
      expect(find.text('Fonte: Wikipedia (CC BY-SA)'), findsNothing);
      expect(find.byIcon(Icons.copy_rounded), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets('a long synced line is shown in full', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const long =
        'And the signs said the words of the prophets were written '
        'on the subway walls and tenement halls';
    final h = await Harness.create(tester, tracks: 1);
    await tester.runAsync(() async {
      await (h.db.update(h.db.tracks)).write(
        const TracksCompanion(
          lyricsSynced: Value(
            '[00:01.00]Hello\n[00:05.00]$long\n[00:09.00]Bye',
          ),
        ),
      );
      final rows = await h.db.select(h.db.tracks).get();
      await h.handler.playQueue([QueueId(rows.single.id)], 0);
    });
    await h.pump(tester, const LyricsPanelHost());
    await tester.pump(const Duration(milliseconds: 300));
    final text = tester.widget<Text>(find.text(long));
    expect(text.maxLines, isNull);
    expect(text.overflow, isNull);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('searching by hand saves the text as the user\'s own', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 1);
    final chain = FakeChain(EnrichWeb());
    await tester.runAsync(() async {
      await h.handler.playQueue([
        QueueId((await h.db.select(h.db.tracks).get()).single.id),
      ], 0);
    });
    await h.pump(
      tester,
      const LyricsPanelHost(),
      extraOverrides: [lyricsChainProvider.overrideWithValue(chain)],
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Cerca testo'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final (t, e) = (await tester.runAsync(
      () async => (
        (await h.db.select(h.db.tracks).get()).single,
        await CreditsRepository(h.db).enrichOf(1),
      ),
    ))!;
    expect(chain.calls, 1);
    expect(t.lyricsPlain, 'la la');
    expect(e?.lyricsByUser, isTrue);
    await h.dispose(tester);
  });

  group('search states', () {
    Future<(Harness, FakeChain)> open(
      WidgetTester tester, {
      int tracks = 1,
      Widget child = const LyricsPanelHost(),
      Size size = const Size(500, 1000),
      double textScale = 1,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: tracks);
      final chain = FakeChain(EnrichWeb());
      await tester.runAsync(() async {
        final rows = await h.db.select(h.db.tracks).get();
        await h.handler.playQueue([for (final r in rows) QueueId(r.id)], 0);
      });
      await h.pump(tester, child, textScale: textScale, extraOverrides: [lyricsChainProvider.overrideWithValue(chain)]);
      await tester.pump(const Duration(milliseconds: 200));
      return (h, chain);
    }

    Future<List<Track>> rows(WidgetTester tester, Harness h) async =>
        (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;

    bool searching(WidgetTester tester) =>
        ProviderScope.containerOf(tester.element(find.byType(MaterialApp))).read(lyricsSearchProvider(1)) ==
        LyricsSearch.searching;

    Future<void> see(WidgetTester tester, Finder f) => pumpUntil(tester, () => f.evaluate().isNotEmpty, reason: '$f');

    /// Lets real and fake async work go on, to prove that nothing comes of it.
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump();
      }
    }

    /// Taps «Cerca testo» with the search held until the returned gate completes.
    Future<Completer<void>> start(WidgetTester tester, FakeChain chain) async {
      final gate = Completer<void>();
      chain.during = () => gate.future;
      await tester.tap(find.text('Cerca testo'));
      await pumpUntil(tester, () => chain.calls == 1, reason: 'search asked');
      await tester.pump();
      return gate;
    }

    testWidgets('one tap: spinner, then the text in the panel with its subtitle', (tester) async {
      final (h, chain) = await open(tester);
      expect(find.text('Nessun testo per questo brano'), findsOneWidget);
      final gate = await start(tester, chain);
      expect(find.text('Cerco il testo…'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      gate.complete();
      await see(tester, find.text('Sincronizzato'));
      await see(tester, find.text('la la'));
      expect(find.text('Testo'), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('a failure shows «Riprova», which searches again', (tester) async {
      final (h, chain) = await open(tester);
      chain.failed = true;
      await tester.tap(find.text('Cerca testo'));
      await see(tester, find.text('Servizio non disponibile'));
      expect(find.byType(SnackBar), findsNothing);
      chain.failed = false;
      await tester.tap(find.text('Riprova'));
      await see(tester, find.text('la la'));
      expect(chain.calls, 2);
      await h.dispose(tester);
    });

    testWidgets('nothing found: said in the panel, with a new search', (tester) async {
      final (h, chain) = await open(tester);
      chain.result = null;
      await tester.tap(find.text('Cerca testo'));
      await see(tester, find.text('Testo non trovato'));
      await tester.tap(find.text('Cerca ancora'));
      await pumpUntil(tester, () => chain.calls == 2, reason: 'second search');
      await see(tester, find.text('Testo non trovato'));
      await h.dispose(tester);
    });

    testWidgets('«Annulla» drops the late result', (tester) async {
      final (h, chain) = await open(tester);
      final gate = await start(tester, chain);
      await tester.tap(find.text('Annulla'));
      await tester.pump();
      expect(find.text('Cerca testo'), findsOneWidget);
      gate.complete();
      await settle(tester);
      expect((await rows(tester, h)).single.lyricsPlain, isNull);
      await h.dispose(tester);
    });

    testWidgets('the search survives the closed panel, is not repeated and is saved', (tester) async {
      final shown = ValueNotifier(true);
      addTearDown(shown.dispose);
      final (h, chain) = await open(
        tester,
        child: ValueListenableBuilder(
          valueListenable: shown,
          builder: (_, v, _) => v ? const LyricsPanelHost() : const SizedBox.shrink(),
        ),
      );
      final gate = await start(tester, chain);
      shown.value = false;
      await tester.pump();
      shown.value = true;
      await see(tester, find.text('Cerco il testo…'));
      shown.value = false;
      await tester.pump();
      gate.complete();
      await pumpUntil(tester, () => !searching(tester), reason: 'search over');
      expect((await rows(tester, h)).single.lyricsPlain, 'la la');
      expect(chain.calls, 1);
      await h.dispose(tester);
    });

    testWidgets('the text is saved on the track searched, also after a track change', (tester) async {
      final (h, chain) = await open(tester, tracks: 2);
      final gate = await start(tester, chain);
      await tester.runAsync(h.handler.skipToNext);
      await see(tester, find.text('Song 1'));
      gate.complete();
      await pumpUntil(tester, () => !searching(tester), reason: 'search over');
      expect([for (final t in await rows(tester, h)) t.lyricsPlain], ['la la', null]);
      await h.dispose(tester);
    });

    testWidgets('a text written while searching is kept', (tester) async {
      final (h, chain) = await open(tester);
      final gate = await start(tester, chain);
      await tester.runAsync(
        () => h.db.update(h.db.tracks).write(const TracksCompanion(lyricsPlain: Value('mine'))),
      );
      gate.complete();
      await pumpUntil(tester, () => !searching(tester), reason: 'search over');
      expect((await rows(tester, h)).single.lyricsPlain, 'mine');
      await h.dispose(tester);
    });

    testWidgets('instrumental: said so, writing stays open', (tester) async {
      final (h, chain) = await open(tester);
      chain.instrumental = true;
      await tester.tap(find.text('Cerca testo'));
      await see(tester, find.text('Brano strumentale'));
      expect(find.text('Non c’è nulla da cantare qui.'), findsOneWidget);
      expect(find.text('Scrivi comunque un testo'), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('a plain text says it is not synchronised', (tester) async {
      final (h, chain) = await open(tester);
      chain.result = const LyricsResult(plain: 'just words');
      await tester.tap(find.text('Cerca testo'));
      await see(tester, find.text('just words'));
      expect(find.text('Senza sincronia'), findsOneWidget);
      expect(find.text('Questo testo non è sincronizzato: scorri tu mentre ascolti.'), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('text at 200 % on 360 dp: empty, searching and result do not overflow', (tester) async {
      final (h, chain) = await open(tester, size: const Size(360, 640), textScale: 2);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Cerca testo'));
      final gate = await start(tester, chain);
      expect(tester.takeException(), isNull);
      gate.complete();
      await see(tester, find.text('la la'));
      expect(tester.takeException(), isNull);
      await h.dispose(tester);
    });
  });
}
