import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/platform.dart';
import '../services/lyrics/lyrics_translator.dart';
import '../services/lyrics/lyrics_translator_mlkit.dart';
import 'jam_providers.dart';
import 'settings_providers.dart';
import 'translation_cache_providers.dart';

/// The on-device translator, or null where there is none (everything but
/// Android): the UI hides every translation entry then.
final lyricsTranslatorProvider = Provider<LyricsTranslator?>((ref) {
  if (!isAndroid) return null;
  final t = MlKitLyricsTranslator();
  ref.onDispose(t.close);
  return t;
});

/// Whose text is translated. [jam]: [id] is a Jam item id, else a library row
/// id, so the two never meet. [cacheId] is the row the result is saved under;
/// null (somebody else's Jam track) keeps it in memory until the Jam ends.
typedef TranslationTarget = ({int id, bool jam, int? cacheId});

/// Translated lyrics of one track, line by line (same order as the original).
class LyricsTranslation {
  const LyricsTranslation({
    required this.trackId,
    required this.synced,
    required this.lines,
    this.jam = false,
  });

  final int trackId;

  /// [trackId] is a Jam item id, not a library row.
  final bool jam;

  /// True when [lines] line up with the timed (LRC) lines.
  final bool synced;
  final List<String> lines;
}

class LyricsTranslationNotifier extends Notifier<LyricsTranslation?> {
  @override
  LyricsTranslation? build() => null;

  /// The save in progress; [showSaved] waits for it so it reads what was just made.
  Future<void> _saving = Future.value();

  /// Somebody else's Jam tracks, translated: gone with the Jam.
  final _jamMemory = <(int, String), ({String source, LyricsTranslation translation})>{};
  bool _watchingJam = false;

  void _watchJam() {
    if (_watchingJam) return;
    _watchingJam = true;
    // Listened only from the first Jam translation: the local player never wakes the Jam.
    ref.listen(jamProvider.select((s) => s.phase), (_, phase) {
      if (phase == JamPhase.active) return;
      _jamMemory.clear();
      if (state?.jam ?? false) state = null;
    });
  }

  /// Our own row of a Jam item. Not when the library shows its text unsynced: the Jam's timed
  /// form must not replace the saved plain one.
  int? _jamRow(int? id, bool synced) => synced && id != null && ref.read(unsyncedLyricsProvider).contains(id) ? null : id;

  /// The Jam still plays [itemId].
  bool _jamPlays(int itemId) {
    final s = ref.read(jamProvider);
    return s.phase == JamPhase.active && s.jam?.current?.id == itemId;
  }

  /// Translates [lines] and shows the result for [trackId] (with [jam], a Jam
  /// item id, saved under [cacheId] if any; a result that arrives after the Jam
  /// moved on is dropped). Returns false on failure (logged), leaving any
  /// previous translation in place.
  Future<bool> translate({
    required int trackId,
    required bool synced,
    required List<String> lines,
    required String from,
    required String to,
    bool jam = false,
    int? cacheId,
  }) async {
    final translator = ref.read(lyricsTranslatorProvider);
    if (translator == null) return false;
    final cache = ref.read(translationCacheProvider);
    final saveAs = jam ? _jamRow(cacheId, synced) : trackId;
    if (jam) _watchJam();
    try {
      final out = await translateKeepingLayout(
        translator,
        lines,
        from: from,
        to: to,
      );
      // Saved under the track it was asked for, whichever one is shown now. Not
      // awaited: saving never delays or fails the result (it logs its own errors).
      if (saveAs != null) {
        _saving = cache
            .put(saveAs, to, lines, synced: synced, lines: out)
            .catchError((Object e, StackTrace st) => AppLog.w('translation not saved', e, st));
      }
      if (ref.mounted && (!jam || _jamPlays(trackId))) {
        final result = LyricsTranslation(trackId: trackId, jam: jam, synced: synced, lines: out);
        if (saveAs == null) _jamMemory[(trackId, to)] = (source: lines.join('\n'), translation: result);
        state = result;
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
    bool jam = false,
    int? cacheId,
  }) async {
    if (ref.read(lyricsTranslatorProvider) == null) return false;
    final saveAs = jam ? _jamRow(cacheId, synced) : trackId;
    if (jam) _watchJam();
    if (saveAs == null) {
      final kept = _jamMemory[(trackId, to)];
      if (kept == null || kept.source != lines.join('\n') || kept.translation.synced != synced) return false;
      state = kept.translation;
      return true;
    }
    await _saving;
    if (!ref.mounted) return false;
    final saved = await ref
        .read(translationCacheProvider)
        .get(saveAs, to, lines, synced: synced);
    if (saved == null || !ref.mounted || stillWanted?.call() == false) return false;
    state = LyricsTranslation(
      trackId: trackId,
      jam: jam,
      synced: saved.synced,
      lines: saved.lines,
    );
    return true;
  }

  void clear() => state = null;

  /// Drops the translation when it belongs to [trackId] (its text just changed).
  void clearFor(int trackId) {
    if (state?.trackId == trackId && !state!.jam) state = null;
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
