import 'dart:async';
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/providers/translation_cache_providers.dart';
import 'package:codecore/services/lyrics/translation_cache.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/translation_providers.dart';
import 'package:codecore/services/lyrics/lyrics_translator.dart';
import 'package:codecore/ui/widgets/panel_shell.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/lyrics_panel_host.dart';

class FakeTranslator implements LyricsTranslator {
  FakeTranslator({Set<String>? ready}) : ready = ready ?? {'en', 'it'};

  final Set<String> ready;
  final downloads = <String>[];
  final calls = <List<String>>[];
  bool closed = false;

  @override
  Future<bool> isModelReady(String lang) async => ready.contains(lang);

  @override
  Future<void> downloadModel(String lang) async {
    downloads.add(lang);
    ready.add(lang);
  }

  @override
  Future<void> deleteModel(String lang) async => ready.remove(lang);

  @override
  Future<List<String>> translateLines(
    List<String> lines, {
    required String from,
    required String to,
  }) async {
    calls.add(lines);
    return [for (final l in lines) '[$to] $l'];
  }

  @override
  Future<void> close() async => closed = true;
}

/// In memory: a real file and isolate never complete under the widget tester's fake clock.
class _MemCache extends TranslationCache {
  _MemCache() : super(file: () async => throw StateError('memory only'));

  final saved = <String, CachedTranslation>{};

  @override
  Future<CachedTranslation?> get(int trackId, String to, List<String> source, {required bool synced}) async => saved['$trackId|$to'];

  @override
  Future<void> put(int trackId, String to, List<String> source, {required bool synced, required List<String> lines}) async =>
      saved['$trackId|$to'] = CachedTranslation(synced: synced, lines: lines);
}

TranslationCache freshCache() => _MemCache();

void main() {
  group('translateKeepingLayout', () {
    test('blank and symbol-only lines pass through, order is kept', () async {
      final t = FakeTranslator();
      final out = await translateKeepingLayout(
        t,
        ['Hello', '', '♪', '  World  '],
        from: 'en',
        to: 'it',
      );
      expect(out, ['[it] Hello', '', '♪', '[it] World']);
      expect(t.calls.single, ['Hello', 'World']);
    });

    test('same language returns the input without calling the model', () async {
      final t = FakeTranslator();
      final out = await translateKeepingLayout(t, ['a'], from: 'it', to: 'it');
      expect(out, ['a']);
      expect(t.calls, isEmpty);
    });

    test('nothing to translate does not call the model', () async {
      final t = FakeTranslator();
      final out = await translateKeepingLayout(
        t,
        ['', '♪'],
        from: 'en',
        to: 'it',
      );
      expect(out, ['', '♪']);
      expect(t.calls, isEmpty);
    });

    test('a translator that drops lines is an error', () async {
      final t = _ShortTranslator();
      expect(
        translateKeepingLayout(t, ['a', 'b'], from: 'en', to: 'it'),
        throwsStateError,
      );
    });

    test('every app language can be translated to', () {
      // The translate flow looks the app's language up with `!`.
      for (final l in AppLocalizations.supportedLocales) {
        expect(translationLanguages, contains(l.languageCode));
      }
    });
  });

  testWidgets('no translator (desktop): no translate button', (tester) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 1);
    await tester.runAsync(() async {
      await (h.db.update(h.db.tracks))
          .write(const TracksCompanion(lyricsPlain: Value('Hello')));
      final rows = await h.db.select(h.db.tracks).get();
      await h.handler.playQueue([QueueId(rows.single.id)], 0);
    });
    await h.pump(tester, const LyricsPanelHost());
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byIcon(Icons.g_translate_rounded), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('translated lines sit under the timed originals', (tester) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final fake = FakeTranslator();
    final h = await Harness.create(tester, tracks: 1);
    await tester.runAsync(() async {
      await (h.db.update(h.db.tracks)).write(
        const TracksCompanion(
          lyricsSynced: Value('[00:01.00]Hello\n[00:05.00]\n[00:09.00]Bye'),
        ),
      );
      final rows = await h.db.select(h.db.tracks).get();
      await h.handler.playQueue([QueueId(rows.single.id)], 0);
    });
    await h.pump(
      tester,
      const LyricsPanelHost(),
      extraOverrides: [
        lyricsTranslatorProvider.overrideWithValue(fake),
        translationCacheProvider.overrideWithValue(freshCache()),
      ],
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byIcon(Icons.g_translate_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(FilledButton, 'Traduci'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('translated-0')), findsOneWidget);
    expect(find.text('[it] Hello'), findsOneWidget);
    expect(find.text('[it] Bye'), findsOneWidget);
    expect(find.byKey(const ValueKey('translated-1')), findsNothing);
    expect(fake.downloads, isEmpty);
    // Tapping again removes the translation.
    await tester.tap(find.byIcon(Icons.translate_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('[it] Hello'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('a rotation with the source dialog open still applies the translation', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 1);
    await tester.runAsync(() async {
      await h.db.update(h.db.tracks).write(const TracksCompanion(lyricsPlain: Value('Hello')));
      await h.handler.playQueue([QueueId((await h.db.select(h.db.tracks).get()).single.id)], 0);
    });
    await h.pump(
      tester,
      const PanelShell(child: LyricsPanelHost()),
      extraOverrides: [
        lyricsTranslatorProvider.overrideWithValue(FakeTranslator()),
        translationCacheProvider.overrideWithValue(freshCache()),
      ],
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byIcon(Icons.g_translate_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    tester.view.physicalSize = const Size(800, 360);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(FilledButton, 'Traduci'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('[it] Hello'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a missing model asks before downloading', (tester) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final fake = FakeTranslator(ready: {'it'});
    final h = await Harness.create(tester, tracks: 1);
    await tester.runAsync(() async {
      await (h.db.update(h.db.tracks))
          .write(const TracksCompanion(lyricsPlain: Value('Hello there')));
      final rows = await h.db.select(h.db.tracks).get();
      await h.handler.playQueue([QueueId(rows.single.id)], 0);
    });
    await h.pump(
      tester,
      const LyricsPanelHost(),
      extraOverrides: [
        lyricsTranslatorProvider.overrideWithValue(fake),
        translationCacheProvider.overrideWithValue(freshCache()),
      ],
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byIcon(Icons.g_translate_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(FilledButton, 'Traduci'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Scaricare il modello'), findsOneWidget);
    expect(fake.downloads, isEmpty);
    await tester.tap(find.widgetWithText(FilledButton, 'Scarica'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(fake.downloads, ['en']);
    expect(find.byKey(const ValueKey('translated-plain-0')), findsOneWidget);
    expect(find.text('[it] Hello there'), findsOneWidget);
    await h.dispose(tester);
  });

  Future<(Harness, FakeTranslator)> savedHarness(WidgetTester tester, {FakeTranslator? fake}) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    fake ??= FakeTranslator();
    final cache = _MemCache();
    final h = await Harness.create(tester, tracks: 1);
    late int id;
    await tester.runAsync(() async {
      await (h.db.update(h.db.tracks)).write(const TracksCompanion(lyricsPlain: Value('Hello')));
      id = (await h.db.select(h.db.tracks).get()).single.id;
      await h.handler.playQueue([QueueId(id)], 0);
      // The first translation, saved earlier (wrong source language, say).
      await cache.put(id, 'it', ['Hello'], synced: false, lines: ['OLD']);
    });
    await h.pump(
      tester,
      const LyricsPanelHost(),
      extraOverrides: [
        lyricsTranslatorProvider.overrideWithValue(fake),
        translationCacheProvider.overrideWithValue(cache),
      ],
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byIcon(Icons.g_translate_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    return (h, fake);
  }

  testWidgets('a saved translation shows at once; «translate again» asks and replaces it', (tester) async {
    final (h, fake) = await savedHarness(tester);
    expect(find.text('OLD'), findsOneWidget);
    expect(find.text('Traduzione salvata'), findsOneWidget);
    expect(fake.calls, isEmpty);
    await tester.tap(find.text('Traduci di nuovo'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(FilledButton, 'Traduci'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('[it] Hello'), findsOneWidget);
    expect(find.text('OLD'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('cancelling the source dialog keeps the saved translation', (tester) async {
    final (h, fake) = await savedHarness(tester);
    await tester.tap(find.text('Traduci di nuovo'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(TextButton, 'Annulla'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('OLD'), findsOneWidget);
    expect(fake.calls, isEmpty);
    await h.dispose(tester);
  });

  testWidgets('a failed new translation keeps the saved one', (tester) async {
    final (h, _) = await savedHarness(tester, fake: _FailingTranslator());
    await tester.tap(find.text('Traduci di nuovo'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(FilledButton, 'Traduci'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('OLD'), findsOneWidget);
    await h.dispose(tester);
  });

  // Two tracks with lyrics, the first one with a saved translation. The lyrics
  // page sits on a route so it can be closed; the messenger is the app's.
  Future<(Harness, List<int>)> twoTracks(WidgetTester tester, _MemCache cache) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    late List<int> ids;
    await tester.runAsync(() async {
      await (h.db.update(h.db.tracks)).write(const TracksCompanion(lyricsPlain: Value('Hello')));
      ids = [for (final r in await h.db.select(h.db.tracks).get()) r.id];
      await h.handler.playQueue([for (final i in ids) QueueId(i)], 0);
      await cache.put(ids.first, 'it', ['Hello'], synced: false, lines: ['OLD']);
    });
    await h.pump(
      tester,
      Scaffold(
        body: Builder(
          builder: (c) => TextButton(
            onPressed: () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => const LyricsPanelHost())),
            child: const Text('open'),
          ),
        ),
      ),
      extraOverrides: [
        lyricsTranslatorProvider.overrideWithValue(FakeTranslator()),
        translationCacheProvider.overrideWithValue(cache),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    return (h, ids);
  }

  Future<void> tapTranslate(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.g_translate_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('the saved message goes away when the track changes', (tester) async {
    final (h, _) = await twoTracks(tester, _MemCache());
    await tapTranslate(tester);
    expect(find.text('Traduzione salvata'), findsOneWidget);
    expect(find.text('Song 0'), findsOneWidget);
    await tester.runAsync(h.handler.skipToNext);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300)); // the hide animation starts one frame late
    expect(find.text('Song 1'), findsOneWidget);
    expect(find.text('Traduzione salvata'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the saved message goes away when the lyrics page closes', (tester) async {
    final (h, _) = await twoTracks(tester, _MemCache());
    await tapTranslate(tester);
    expect(find.text('Traduzione salvata'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    // The route leaves, then the hide animation runs: each starts one frame late.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('Traduzione salvata'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('a message of something else is not removed when the page closes', (tester) async {
    final (h, _) = await twoTracks(tester, _MemCache());
    await tapTranslate(tester);
    ScaffoldMessenger.of(tester.element(find.byType(LyricsPanelHost)))
      ..clearSnackBars()
      ..showSnackBar(const SnackBar(content: Text('other'), duration: Duration(hours: 1)));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    // The route leaves, then the hide animation runs: each starts one frame late.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('other'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a second tap while the saved translation is looked up does nothing: one dialog', (tester) async {
    final cache = _GateCache()..gate = Completer<void>();
    final (h, _) = await twoTracks(tester, cache);
    await tester.tap(find.byIcon(Icons.g_translate_rounded));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byIcon(Icons.g_translate_rounded));
    await tester.pump(const Duration(milliseconds: 50));
    expect(cache.gets, 1);
    cache.gate!.complete();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AlertDialog), findsNothing, reason: 'the saved one showed instead');
    expect(find.text('Traduzione salvata'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a track change while the saved one loads changes nothing on screen', (tester) async {
    final cache = _GateCache()..gate = Completer<void>();
    final (h, _) = await twoTracks(tester, cache);
    await tester.tap(find.byIcon(Icons.g_translate_rounded));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(h.handler.skipToNext);
    await tester.pump(const Duration(milliseconds: 300));
    cache.gate!.complete();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Traduzione salvata'), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('OLD'), findsNothing);
    await h.dispose(tester);
  });
}

/// A saved entry per track; [get] waits for [gate] when there is one.
class _GateCache extends _MemCache {
  Completer<void>? gate;
  int gets = 0;

  @override
  Future<CachedTranslation?> get(int trackId, String to, List<String> source, {required bool synced}) async {
    gets++;
    await gate?.future;
    return saved['$trackId|$to'];
  }

}

class _FailingTranslator extends FakeTranslator {
  @override
  Future<List<String>> translateLines(List<String> lines, {required String from, required String to}) async =>
      throw StateError('no');
}

class _ShortTranslator extends FakeTranslator {
  @override
  Future<List<String>> translateLines(
    List<String> lines, {
    required String from,
    required String to,
  }) async => [lines.first];
}
