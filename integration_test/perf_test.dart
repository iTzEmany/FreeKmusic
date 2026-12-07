import 'package:codecore/core/frame_stats.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/app_driver.dart';

/// The phase 28 tour (as `scripts/perf_device.py` does on a phone) on 3 000
/// enriched tracks, with the frame times of each scroll printed. In a debug
/// build the times are only comparable with each other; the real numbers come
/// from the profile build on a phone.
const _tracks = 3000;

final _lyrics = List.filled(
  40,
  'Verso della canzone di prova, lungo come uno vero',
).join('\n');

TracksCompanion _row(int i) => TracksCompanion.insert(
  path: '/m/artist ${i % 150}/album ${i % 300}/song $i.mp3',
  title: 'Brano $i',
  artist: Value('Artista ${i % 150}'),
  album: Value('Album ${i % 300}'),
  albumKey: 'artista ${i % 150}|album ${i % 300}',
  durationMs: Value(120000 + (i % 240) * 1000),
  format: 'mp3',
  sizeBytes: 1000,
  mtimeMs: i,
  addedAt: i,
  lyricsPlain: Value(_lyrics),
  lyricsSynced: Value(_lyrics),
  curiosities: Value(_lyrics),
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('scrolling the big lists: frame times per screen', (
    tester,
  ) async {
    // The tag-read warnings of the fake /m/... paths flood the throttled debugPrint on the
    // emulator and swallow the failure text: print it straight (run 47115901078 lost it).
    try {
      await _tour(tester);
    } catch (e, st) {
      // ignore: avoid_print
      print('perf28 FAILED: $e\n$st');
      // What was on screen, so the next failure needs no extra CI round to read.
      final texts = {for (final el in find.byType(Text).evaluate()) (el.widget as Text).data};
      // ignore: avoid_print
      print('perf28 on screen: ${texts.whereType<String>().take(40).join(' | ')}');
      rethrow;
    }
  });
}

Future<void> _tour(WidgetTester tester) async {
  {
    final app = await AppUnderTest.create();
    await tester.runAsync(
      () => app.db.batch(
        (b) => b.insertAll(app.db.tracks, [
          for (var i = 0; i < _tracks; i++) _row(i),
        ]),
      ),
    );
    await app.launch(tester);

    final frames = <FrameSample>[];
    void onTimings(List<FrameTiming> t) => frames.addAll(t.map(FrameSample.of));
    SchedulerBinding.instance.addTimingsCallback(onTimings);
    addTearDown(
      () => SchedulerBinding.instance.removeTimingsCallback(onTimings),
    );

    Future<void> measure(String name, Future<void> Function() action) async {
      await settle(tester, by: const Duration(seconds: 2));
      frames.clear();
      await action();
      await settle(tester, by: const Duration(seconds: 2));
      final s = summarizeFrames(frames);
      // ignore: avoid_print
      print('perf28 $name: ${s.toJson()}');
      expect(s.frames, greaterThan(0), reason: name);
    }

    Future<void> flings() async {
      await waitFor(
        tester,
        () => find.byType(Scrollable).evaluate().isNotEmpty,
        // The emulator loads the 3 000-track lists slowly (a phone-size Linux run passes in 4 min).
        within: const Duration(seconds: 30),
        reason: 'no Scrollable to fling',
      );
      for (final dy in const <double>[-1200, -1200, -1200, 1200, 1200, 1200]) {
        await tester.fling(find.byType(Scrollable).last, Offset(0, dy), 3000);
        await settle(tester, by: const Duration(milliseconds: 900));
      }
    }

    // Library tabs (the library is on the Album tab here).
    Finder block(String label) => find.descendant(
      of: find.byKey(const ValueKey('library-tabs')),
      matching: find.text(label),
    );

    // The tab icon exists in both the phone dock and the desktop sidebar (the label does not).
    await tester.tap(find.byIcon(Icons.library_music_outlined).last);
    await settle(tester);
    // The 3 000-track library may still be loading: wait for the shortcut instead of guessing.
    await waitFor(
      tester,
      () => find.text('Tutti i brani').evaluate().isNotEmpty,
      within: const Duration(seconds: 30),
    );
    await tester.tap(find.text('Tutti i brani').first);
    await settle(tester);
    await measure('Tutti i brani', flings);

    await waitFor(
      tester,
      () => find.byType(BackButton).evaluate().isNotEmpty,
      reason: 'no BackButton after «Tutti i brani»',
    );
    await tester.tap(find.byType(BackButton).last);
    await settle(tester);
    await waitFor(
      tester,
      () => block('Album').evaluate().isNotEmpty,
      reason: 'no library tabs after back',
    );
    await tester.tap(block('Album'));
    await settle(tester);
    await measure('Album', flings);

    await measure('Libreria Tutto→Playlist→Album→Artisti', () async {
      for (var round = 0; round < 3; round++) {
        for (final label in const ['Tutto', 'Playlist', 'Album', 'Artisti']) {
          await tester.tap(block(label));
          await settle(tester, by: const Duration(milliseconds: 600));
        }
      }
    });

    // The new surfaces of phase 87 (the library is on the Album tab: back to «Tutto»).
    await tester.tap(block('Tutto'));
    await settle(tester);
    await measure('Scroll Libreria', flings);

    await measure('Lente Libreria', () async {
      for (var i = 0; i < 4; i++) {
        await tester.tap(
          find.widgetWithIcon(IconButton, Icons.search_rounded).first,
        );
        await settle(tester, by: const Duration(milliseconds: 800));
        await tester.tap(find.byTooltip('Chiudi la ricerca'));
        await settle(tester, by: const Duration(milliseconds: 800));
      }
    });

    // The slow emulator may still show the Album list, scrolled: back to «Tutto», then up to the shortcut.
    await tester.tap(block('Tutto'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Tutti i brani'), -300,
        scrollable: find.byType(Scrollable).last, maxScrolls: 200);
    // The scrolled shortcut may sit under the tab bar and swallow the tap (the screen stayed on the library): bring it into view and retry until the BackButton shows.
    for (var attempt = 0;
        attempt < 5 && find.byType(BackButton).evaluate().isEmpty;
        attempt++) {
      await tester.ensureVisible(find.text('Tutti i brani').first);
      await tester.tap(find.text('Tutti i brani').first, warnIfMissed: false);
      await settle(tester);
    }
    await waitFor(
      tester,
      () => find.byType(BackButton).evaluate().isNotEmpty,
      reason: 'no BackButton after the second «Tutti i brani»',
    );
    await measure('Scroll Tutti i brani', () async {
      for (final dy in const <double>[-600, -600, -600, 600, 600, 600]) {
        await tester.drag(find.byType(Scrollable).last, Offset(0, dy));
        await settle(tester, by: const Duration(milliseconds: 600));
      }
    });
    await tester.tap(find.byType(BackButton).last);
    await settle(tester);

    await measure('Cambio scheda', () async {
      for (var i = 0; i < 3; i++) {
        // Search and Home: their icons are the same selected or not (Home: either of the two).
        for (final tab in [
          find.byIcon(Icons.search_rounded),
          find.byWidgetPredicate(
            (w) =>
                w is Icon &&
                (w.icon == Icons.home_outlined || w.icon == Icons.home_rounded),
          ),
        ]) {
          await tester.tap(tab.last);
          await settle(tester, by: const Duration(milliseconds: 500));
        }
      }
    });

    await tester.tap(find.text('Cerca').last);
    await settle(tester);
    await measure('Ricerca', () async {
      await tester.enterText(find.byType(TextField).first, 'brano 1');
      await settle(tester, by: const Duration(seconds: 1));
      await flings();
    });
    await app.dispose(tester);
  }
}
