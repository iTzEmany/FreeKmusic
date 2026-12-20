import 'dart:async';
import 'dart:io';

import 'package:codecore/providers/translation_cache_providers.dart';
import 'package:codecore/providers/translation_providers.dart';
import 'package:codecore/services/lyrics/translation_cache.dart';
import 'package:codecore/services/lyrics/lyrics_translator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/temp_dir.dart';

class _Translator implements LyricsTranslator {
  int calls = 0;
  @override
  Future<bool> isModelReady(String lang) async => true;
  @override
  Future<void> deleteModel(String lang) async {}
  @override
  Future<void> downloadModel(String lang) async {}
  @override
  Future<List<String>> translateLines(List<String> lines, {required String from, required String to}) async {
    calls++;
    return [for (final l in lines) l.toUpperCase()];
  }

  @override
  Future<void> close() async {}
}

void main() {
  late ProviderContainer c;
  late _Translator translator;
  setUp(() {
    translator = _Translator();
    final file = File(p.join(tempDir('trclear_').path, 'translation_cache.json'));
    c = ProviderContainer(overrides: [
      lyricsTranslatorProvider.overrideWithValue(translator),
      translationCacheProvider.overrideWithValue(TranslationCache(file: () async => file)),
    ]);
    addTearDown(c.dispose);
  });

  Future<void> translate(int id) => c.read(lyricsTranslationProvider.notifier).translate(trackId: id, synced: false, lines: ['ciao'], from: 'it', to: 'en');

  Future<bool> showSaved(int id, {List<String> lines = const ['ciao']}) =>
      c.read(lyricsTranslationProvider.notifier).showSaved(trackId: id, lines: lines, synced: false, to: 'en');

  test('one translation is shown at a time, for the last track translated', () async {
    expect(c.read(lyricsTranslationProvider), isNull);
    await translate(1);
    expect(c.read(lyricsTranslationProvider)!.lines, ['CIAO']);
    await translate(2);
    expect(c.read(lyricsTranslationProvider)!.trackId, 2);
  });

  test('clearFor drops it only for the same track; clear drops any', () async {
    await translate(1);
    c.read(lyricsTranslationProvider.notifier).clearFor(2);
    expect(c.read(lyricsTranslationProvider)!.trackId, 1);
    c.read(lyricsTranslationProvider.notifier).clearFor(1);
    expect(c.read(lyricsTranslationProvider), isNull);
    await translate(3);
    c.read(lyricsTranslationProvider.notifier).clear();
    expect(c.read(lyricsTranslationProvider), isNull);
  });

  test('a translation is saved: going back to a track shows it without the translator', () async {
    await translate(1);
    await translate(2);
    expect(c.read(lyricsTranslationProvider)!.trackId, 2);
    expect(await showSaved(1), isTrue);
    expect(c.read(lyricsTranslationProvider)!.trackId, 1);
    expect(c.read(lyricsTranslationProvider)!.lines, ['CIAO']);
    expect(translator.calls, 2);
  });

  test('clearFor and clear leave the saved translation; a changed text finds nothing', () async {
    await translate(1);
    c.read(lyricsTranslationProvider.notifier).clearFor(1);
    expect(c.read(lyricsTranslationProvider), isNull);
    expect(await showSaved(1, lines: ['ciao!']), isFalse);
    expect(c.read(lyricsTranslationProvider), isNull);
    expect(await showSaved(1), isFalse, reason: 'the changed text dropped the entry');
  });

  test('a saved translation loaded for a track is held for that track only', () async {
    await translate(1);
    c.read(lyricsTranslationProvider.notifier).clear();
    expect(await showSaved(1), isTrue);
    // The screen shows it only where trackId matches (lyrics_view): never for track 2.
    expect(c.read(lyricsTranslationProvider)!.trackId, 1);
    expect(c.read(lyricsTranslationProvider)!.trackId == 2, isFalse);
  });

  test('an answer that arrives for another track is saved under its own track', () async {
    final late = Completer<List<String>>();
    final slow = _Slow(late.future);
    final file = File(p.join(tempDir('trlate_').path, 'c.json'));
    final c2 = ProviderContainer(overrides: [
      lyricsTranslatorProvider.overrideWithValue(slow),
      translationCacheProvider.overrideWithValue(TranslationCache(file: () async => file)),
    ]);
    addTearDown(c2.dispose);
    final n = c2.read(lyricsTranslationProvider.notifier);
    final pending = n.translate(trackId: 7, synced: false, lines: ['ciao'], from: 'it', to: 'en');
    late.complete(['HELLO']);
    await pending;
    expect(await n.showSaved(trackId: 7, lines: ['ciao'], synced: false, to: 'en'), isTrue);
    expect(await TranslationCache(file: () async => file).get(7, 'en', ['ciao'], synced: false), isNotNull);
    expect(await TranslationCache(file: () async => file).get(8, 'en', ['ciao'], synced: false), isNull);
  });

  test('a translation done is a success even when the save hangs and the notifier is disposed', () async {
    final late = Completer<List<String>>();
    final hang = _HangingCache();
    final c2 = ProviderContainer(overrides: [
      lyricsTranslatorProvider.overrideWithValue(_Slow(late.future)),
      translationCacheProvider.overrideWithValue(hang),
    ]);
    final n = c2.read(lyricsTranslationProvider.notifier);
    final pending = n.translate(trackId: 1, synced: false, lines: ['ciao'], from: 'it', to: 'en');
    c2.dispose();
    late.complete(['HELLO']);
    expect(await pending, isTrue);
    hang.release.complete();
  });

  test('showSaved does nothing when the track is no longer wanted', () async {
    await translate(1);
    c.read(lyricsTranslationProvider.notifier).clear();
    final shown = await c.read(lyricsTranslationProvider.notifier).showSaved(
      trackId: 1,
      lines: ['ciao'],
      synced: false,
      to: 'en',
      stillWanted: () => false,
    );
    expect(shown, isFalse);
    expect(c.read(lyricsTranslationProvider), isNull);
  });
}

class _HangingCache extends TranslationCache {
  _HangingCache() : super(file: () async => throw StateError('memory only'));
  final release = Completer<void>();
  @override
  Future<void> put(int trackId, String to, List<String> source, {required bool synced, required List<String> lines}) =>
      release.future;
}

class _Slow extends _Translator {
  _Slow(this.out);
  final Future<List<String>> out;
  @override
  Future<List<String>> translateLines(List<String> lines, {required String from, required String to}) => out;
}
