// Flipped by F-1538 (fase 246)
import 'package:codecore/providers/translation_providers.dart';
import 'package:codecore/services/lyrics/lyrics_translator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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
    c = ProviderContainer(overrides: [lyricsTranslatorProvider.overrideWithValue(translator)]);
    addTearDown(c.dispose);
  });

  Future<void> translate(int id) => c.read(lyricsTranslationProvider.notifier).translate(trackId: id, synced: false, lines: ['ciao'], from: 'it', to: 'en');

  test('one translation is held in memory only, for the last track translated', () async {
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

  test('nothing is saved: going back to a track translated before asks the translator again', () async {
    await translate(1);
    await translate(2);
    await translate(1);
    expect(translator.calls, 3);
  });
}
