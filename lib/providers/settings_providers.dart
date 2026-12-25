import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/online/download_choice.dart';
import '../core/app_log.dart';
import '../core/fire_and_log.dart';
import '../data/repositories/favorite_collections_repository.dart' show FavoriteCollectionsRepository;
import '../data/repositories/track_marks_repository.dart';
import '../data/settings/settings_store.dart';
import 'database_provider.dart' show trackMarksRepositoryProvider;
export 'database_provider.dart' show trackMarksRepositoryProvider;
import 'settings_save.dart';
import 'settings_store_provider.dart';
export 'settings_store_provider.dart';

/// Fills a marks notifier from `track_user_marks` once built (it starts empty). Each notifier keeps the returned
/// future as `loaded`, and every writer awaits it first: the load never undoes a change, a change never works on the
/// empty state. It completes also when the read fails (logged; the notifier stays empty).
Future<void> loadMarks(Ref ref, TrackMark mark, void Function(Set<int>) set) =>
    ref.read(trackMarksRepositoryProvider).marked(mark).then((ids) {
      if (ref.mounted) set(ids);
    }).catchError((Object e, StackTrace st) => AppLog.w('marks ${mark.name} unreadable', e, st));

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
      fireAndLog(persistOrWarn(ref, () => ref.read(settingsStoreProvider).writeRecogPassDone(0), 'settings'), 'save settings');
    }
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _save);
  }

  void pickDownloadChoice(DownloadChoice c) {
    update((s) => s.copyWith(downloadFormat: c.format, downloadQuality: c.quality));
    fireAndLog(
      persistOrWarn(ref, () => ref.read(settingsStoreProvider).writeDownloadPair(c.format, c.quality), 'settings'),
      'save settings',
    );
  }

  void setSuggestContinueHere(bool v) => update((s) => s.copyWith(suggestContinueHere: v));

  /// Writes a pending change now instead of waiting for the debounce.
  Future<void> flush() async {
    if (_debounce?.isActive != true) return;
    _debounce!.cancel();
    await _save();
  }

  Future<void> _save() {
    return persistOrWarn(ref, () => ref.read(settingsStoreProvider).writeSettings(state), 'settings');
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

/// Tracks whose «Testo sincronizzato» switch is off (D-472), kept in the settings.
class UnsyncedLyricsNotifier extends Notifier<Set<int>> {
  late Future<void> loaded;

  @override
  Set<int> build() {
    loaded = loadMarks(ref, TrackMark.lyricsUnsynced, (s) => state = s);
    return const {};
  }

  Future<void> setSynced(int id, bool synced) async {
    await loaded;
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
  late Future<void> loaded;

  @override
  Set<int> build() {
    loaded = loadMarks(ref, TrackMark.lyricsHandWritten, (s) => state = s);
    return const {};
  }

  /// Always writes (per id, idempotent): the preferences may disagree with the state.
  Future<void> set(int id, bool handWritten) async {
    await loaded;
    state = handWritten ? {...state, id} : ({...state}..remove(id));
    await ref.read(trackMarksRepositoryProvider).setMark(id, TrackMark.lyricsHandWritten, handWritten);
  }

  /// Marks [ids] (the backup merge); the ones already marked stay.
  Future<void> addAll(Set<int> ids) async {
    await loaded;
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
  /// As for the marks ([loadMarks]): writers await it.
  late Future<void> loaded;

  @override
  Map<int, String> build() {
    loaded = ref.read(trackMarksRepositoryProvider).romanizations().then((m) {
      if (ref.mounted) state = m;
    }).catchError((Object e, StackTrace st) => AppLog.w('transliterations unreadable', e, st));
    return const {};
  }

  /// [text] null removes the entry.
  Future<void> setText(int id, String? text) async {
    await loaded;
    state = text == null ? ({...state}..remove(id)) : {...state, id: text};
    await ref.read(trackMarksRepositoryProvider).setRomanization(id, text);
  }

  /// Adds what [texts] bring for tracks that have none (the backup merge).
  Future<void> addMissing(Map<int, String> texts) async {
    await loaded;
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
