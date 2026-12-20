import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/providers/translation_cache_providers.dart';
import 'package:codecore/services/lyrics/translation_cache.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/translation_providers.dart';
import 'package:codecore/services/lyrics/lyrics_translator.dart';
import 'package:codecore/ui/screens/lyrics/lyrics_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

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
  Future<CachedTranslation?> get(int trackId, String to, List<String> source) async => saved['$trackId|$to'];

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
    await h.pump(tester, const LyricsScreen());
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
      const LyricsScreen(),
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
      const LyricsScreen(),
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
    expect(find.byKey(const ValueKey('translated-plain')), findsOneWidget);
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
      const LyricsScreen(),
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
