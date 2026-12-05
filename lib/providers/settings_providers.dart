import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../data/repositories/favorite_collections_repository.dart' show FavoriteCollectionsRepository;
import '../data/repositories/track_marks_repository.dart';
import '../data/settings/settings_store.dart';
import 'database_providers.dart' show trackMarksRepositoryProvider;
export 'database_providers.dart' show trackMarksRepositoryProvider;
import 'settings_store_provider.dart';
export 'settings_store_provider.dart';

/// Fills a marks notifier from `track_user_marks` once built (the notifier starts empty; a change made meanwhile stays).
void loadMarks(Ref ref, TrackMark mark, Set<int> Function() current, void Function(Set<int>) set) {
  ref.read(trackMarksRepositoryProvider).marked(mark).then((ids) {
    if (ref.mounted) set({...ids, ...current()});
  }).catchError((Object e, StackTrace st) => AppLog.w('marks ${mark.name} unreadable', e, st));
}


class SettingsNotifier extends Notifier<AppSettings> {
  Timer? _debounce;

  @override
  AppSettings build() {
    ref.onDispose(() => _debounce?.cancel());
    // An album whose tags changed keeps its Offline mark (`a:<albumKey>`).
    final moves = FavoriteCollectionsRepository.albumKeyMoves.listen(moveAlbumMark);
    ref.onDispose(moves.cancel);
    return ref.read(settingsStoreProvider).readSettings();
  }

  void moveAlbumMark((String, String) m) {
    final (o, n) = m;
    if (!state.offlinePlaylists.contains('a:$o')) return;
    update((s) => s.copyWith(offlinePlaylists: [
          for (final e in s.offlinePlaylists)
            if (e != 'a:$o' && e != 'a:$n') e,
          'a:$n',
        ]));
  }

  void update(AppSettings Function(AppSettings) change) {
    final before = state;
    state = change(state);
    // Tracks passed over while AcoustID was off must be asked again.
    if (!before.acoustId && state.acoustId) {
      ref.read(settingsStoreProvider).writeRecogPassDone(0).catchError((
        Object e,
        StackTrace st,
      ) {
        AppLog.w('save settings failed', e, st);
      });
    }
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _save);
  }

  void setSuggestContinueHere(bool v) => update((s) => s.copyWith(suggestContinueHere: v));

  /// Writes a pending change now instead of waiting for the debounce.
  Future<void> flush() async {
    if (_debounce?.isActive != true) return;
    _debounce!.cancel();
    await _save();
  }

  Future<void> _save() {
    return ref.read(settingsStoreProvider).writeSettings(state).catchError((
      Object e,
      StackTrace st,
    ) {
      AppLog.w('save settings failed', e, st);
    });
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

/// Tracks whose «Testo sincronizzato» switch is off (D-472), kept in the settings.
class UnsyncedLyricsNotifier extends Notifier<Set<int>> {
  @override
  Set<int> build() {
    loadMarks(ref, TrackMark.lyricsUnsynced, () => state, (s) => state = s);
    return const {};
  }

  Future<void> setSynced(int id, bool synced) async {
    state = synced ? ({...state}..remove(id)) : {...state, id};
    await ref.read(trackMarksRepositoryProvider).setMark(id, TrackMark.lyricsUnsynced, !synced);
  }
}

final unsyncedLyricsProvider =
    NotifierProvider<UnsyncedLyricsNotifier, Set<int>>(
      UnsyncedLyricsNotifier.new,
    );

/// Tracks whose lyrics the user typed in the editor (D-475): their
/// transliteration is never searched online. Kept in the settings (backup).
class HandWrittenLyricsNotifier extends Notifier<Set<int>> {
  @override
  Set<int> build() {
    loadMarks(ref, TrackMark.lyricsHandWritten, () => state, (s) => state = s);
    return const {};
  }

  Future<void> set(int id, bool handWritten) async {
    if (state.contains(id) == handWritten) return;
    state = handWritten ? {...state, id} : ({...state}..remove(id));
    await ref.read(trackMarksRepositoryProvider).setMark(id, TrackMark.lyricsHandWritten, handWritten);
  }

  /// Marks [ids] (the backup merge); the ones already marked stay.
  Future<void> addAll(Set<int> ids) async {
    if (state.containsAll(ids)) return;
    state = {...state, ...ids};
    await ref.read(trackMarksRepositoryProvider).setMarks(ids, TrackMark.lyricsHandWritten, true);
  }
}

final handWrittenLyricsProvider =
    NotifierProvider<HandWrittenLyricsNotifier, Set<int>>(
      HandWrittenLyricsNotifier.new,
    );

/// Transliterations typed by hand, track id -> text (D-475), kept in the
/// settings so they travel in the backup like the other user data.
class ManualRomanizationNotifier extends Notifier<Map<int, String>> {
  @override
  Map<int, String> build() {
    final repo = ref.read(trackMarksRepositoryProvider);
    repo.romanizations().then((m) {
      if (ref.mounted) state = {...m, ...state};
    }).catchError((Object e, StackTrace st) => AppLog.w('transliterations unreadable', e, st));
    return const {};
  }

  /// [text] null removes the entry.
  Future<void> setText(int id, String? text) async {
    state = text == null ? ({...state}..remove(id)) : {...state, id: text};
    await ref.read(trackMarksRepositoryProvider).setRomanization(id, text);
  }

  /// Adds what [texts] bring for tracks that have none (the backup merge).
  Future<void> addMissing(Map<int, String> texts) async {
    final fresh = await ref.read(trackMarksRepositoryProvider).addMissingRomanizations(texts);
    if (fresh.isNotEmpty) state = {...state, ...fresh};
  }
}

final manualRomanizationProvider =
    NotifierProvider<ManualRomanizationNotifier, Map<int, String>>(
      ManualRomanizationNotifier.new,
    );

/// Flushes a pending settings write when the app leaves the foreground (D-664).
/// Listened by the app root, so the notifier itself needs no binding.
final settingsFlushOnPauseProvider = Provider<void>((ref) {
  final life = AppLifecycleListener(
    onStateChange: (s) {
      if (s == AppLifecycleState.paused || s == AppLifecycleState.detached) {
        ref.read(settingsProvider.notifier).flush();
      }
    },
  );
  ref.onDispose(life.dispose);
});
