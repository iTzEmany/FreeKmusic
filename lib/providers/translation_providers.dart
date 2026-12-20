import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/platform.dart';
import '../services/lyrics/lyrics_translator.dart';
import '../services/lyrics/lyrics_translator_mlkit.dart';
import 'translation_cache_providers.dart';

/// The on-device translator, or null where there is none (everything but
/// Android): the UI hides every translation entry then.
final lyricsTranslatorProvider = Provider<LyricsTranslator?>((ref) {
  if (!isAndroid) return null;
  final t = MlKitLyricsTranslator();
  ref.onDispose(t.close);
  return t;
});

/// Translated lyrics of one track, line by line (same order as the original).
class LyricsTranslation {
  const LyricsTranslation({
    required this.trackId,
    required this.synced,
    required this.lines,
  });

  final int trackId;

  /// True when [lines] line up with the timed (LRC) lines.
  final bool synced;
  final List<String> lines;
}

class LyricsTranslationNotifier extends Notifier<LyricsTranslation?> {
  @override
  LyricsTranslation? build() => null;

  /// The save in progress; [showSaved] waits for it so it reads what was just made.
  Future<void> _saving = Future.value();

  /// Translates [lines] and shows the result for [trackId]. Returns false on
  /// failure (logged), leaving any previous translation in place.
  Future<bool> translate({
    required int trackId,
    required bool synced,
    required List<String> lines,
    required String from,
    required String to,
  }) async {
    final translator = ref.read(lyricsTranslatorProvider);
    if (translator == null) return false;
    final cache = ref.read(translationCacheProvider);
    try {
      final out = await translateKeepingLayout(
        translator,
        lines,
        from: from,
        to: to,
      );
      // Saved under the track it was asked for, whichever one is shown now. Not
      // awaited: saving never delays or fails the result (it logs its own errors).
      _saving = cache
          .put(trackId, to, lines, synced: synced, lines: out)
          .catchError((Object e, StackTrace st) => AppLog.w('translation not saved', e, st));
      if (ref.mounted) {
        state = LyricsTranslation(trackId: trackId, synced: synced, lines: out);
        // A translation can have fetched a model: the settings list re-reads.
        ref.invalidate(translationModelsProvider);
      }
      return true;
    } on Object catch (e, st) {
      AppLog.e('lyrics translation failed', e, st);
      return false;
    }
  }

  /// Shows the saved translation of [trackId] into [to] when there is one made
  /// from exactly [lines] (same [synced] form). False when there is none, or
  /// when [stillWanted] says no by the time it is read (nothing changes).
  Future<bool> showSaved({
    required int trackId,
    required List<String> lines,
    required bool synced,
    required String to,
    bool Function()? stillWanted,
  }) async {
    if (ref.read(lyricsTranslatorProvider) == null) return false;
    await _saving;
    if (!ref.mounted) return false;
    final saved = await ref
        .read(translationCacheProvider)
        .get(trackId, to, lines, synced: synced);
    if (saved == null || !ref.mounted || stillWanted?.call() == false) return false;
    state = LyricsTranslation(
      trackId: trackId,
      synced: saved.synced,
      lines: saved.lines,
    );
    return true;
  }

  void clear() => state = null;

  /// Drops the translation when it belongs to [trackId] (its text just changed).
  void clearFor(int trackId) {
    if (state?.trackId == trackId) state = null;
  }
}

final lyricsTranslationProvider =
    NotifierProvider<LyricsTranslationNotifier, LyricsTranslation?>(
      LyricsTranslationNotifier.new,
    );

/// The languages whose model is on the phone, for Settings → translation
/// models. Re-read each time the page opens.
class TranslationModelsNotifier extends AsyncNotifier<List<String>> {
  @override
  Future<List<String>> build() => _ready();

  Future<List<String>> _ready() async {
    final translator = ref.read(lyricsTranslatorProvider);
    if (translator == null) return const [];
    final found = <String>[];
    try {
      for (final lang in translationLanguages.keys) {
        if (await translator.isModelReady(lang)) found.add(lang);
      }
    } on Object catch (e, st) {
      AppLog.e('translation models listing failed', e, st);
    }
    return found;
  }

  /// Deletes [lang]'s model and refreshes the list. The platform can still
  /// report a just-deleted model as present for a moment, so a delete that
  /// succeeded is trusted over that answer.
  Future<void> delete(String lang) async {
    try {
      await ref.read(lyricsTranslatorProvider)?.deleteModel(lang);
    } on Object catch (e, st) {
      AppLog.e('translation model delete failed', e, st);
      final ready = await _ready();
      if (ref.mounted) state = AsyncData(ready);
      rethrow; // the page says it (modelsDeleteFailed)
    }
    if (!ref.mounted) return;
    state = AsyncData([
      for (final l in state.value ?? const <String>[])
        if (l != lang) l,
    ]);
    final ready = await _ready();
    if (!ref.mounted) return;
    state = AsyncData([
      for (final l in ready)
        if (l != lang) l,
    ]);
  }
}

final translationModelsProvider =
    AsyncNotifierProvider.autoDispose<TranslationModelsNotifier, List<String>>(
      TranslationModelsNotifier.new,
    );
