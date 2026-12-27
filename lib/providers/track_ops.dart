import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sort_spec.dart';
import '../core/import_row.dart' show LibraryEntryLite;
import '../data/db/app_database.dart';
import '../data/repositories/track_kinds.dart' show kStreamKind;
import '../data/repositories/track_repository.dart';
import '../core/online/yt_types.dart' show YtResult;
import '../data/repositories/stream_key.dart' show keyOfStreamPath;
import 'library_add_providers.dart' show libraryAdderProvider;
import 'youtube_providers.dart' show downloadIndexProvider;
import '../core/app_log.dart';
import 'library_providers.dart' show readPlainList, searchTracks;
import '../core/text/lrc_parser.dart' show lyricsFromText;
import 'database_providers.dart';
import 'history_providers.dart' show yearAgoProvider;
import '../data/repositories/play_history_repository.dart';
import 'enrich_completer_providers.dart';
import 'online_providers.dart' show autoParts;
import 'player_providers.dart';
import 'player_streams.dart' show PlayContext;
import 'list_shuffle_providers.dart' show libraryListKey;
import 'settings_providers.dart';
import 'translation_providers.dart';
import '../data/repositories/track_trim.dart' show TrimError;
import '../data/repositories/track_write_repository.dart';
import '../data/repositories/lyrics_repository.dart';
import '../data/repositories/stream_row_repository.dart';
import '../data/repositories/cover_rows_repository.dart';

/// What the UI does to library tracks: writes that used to be spread over
/// widgets via the repositories. Streams stay in their own providers.
class TrackOps {
  TrackOps(this._ref);

  final Ref _ref;

  TrackRepository get _repo => _ref.read(trackRepositoryProvider);
  TrackWriteRepository get _writes => _ref.read(trackWriteRepositoryProvider);
  LyricsRepository get _lyrics => _ref.read(lyricsRepositoryProvider);
  StreamRowRepository get _streams => _ref.read(streamRowRepositoryProvider);
  CoverRowsRepository get _covers => _ref.read(coverRowsRepositoryProvider);

  /// Favourite for all [tracks] (or off, when they all are already). Touches
  /// only the ones that change; [undo] puts those back.
  Future<({int count, bool added, Future<void> Function() undo})>
  toggleFavorites(List<Track> tracks) async {
    final added = tracks.isEmpty || !tracks.every((t) => t.isFavorite);
    final changed = [
      for (final t in tracks)
        if (t.isFavorite != added) t.id,
    ];
    await _writes.setFavoriteMany(changed, added);
    return (
      count: changed.length,
      added: added,
      undo: () => _writes.setFavoriteMany(changed, !added),
    );
  }

  /// Leaves [ids] out of the statistics (or back in). Touches only the tracks that change; [undo] puts those back.
  Future<({int count, Future<void> Function() undo})> setExcludeFromStats(List<int> ids, bool value) async {
    final changed = [
      for (final t in await _repo.getByIds(ids))
        if (t.excludeFromStats != value) t.id,
    ];
    await _writes.setExcludeFromStats(changed, value);
    return (count: changed.length, undo: () => _writes.setExcludeFromStats(changed, !value));
  }

  /// «Salta inizio/fine…» on [ids] (R-394); see [TrackWriteRepository.trimMany].
  Future<({int trimmed, int skipped})> trimMany(List<int> ids, int skipStartMs, int cutEndMs) =>
      _writes.trimMany(ids, skipStartMs: skipStartMs, cutEndMs: cutEndMs);

  /// Flips the exclusion of one track from its stored state; null when the row is gone.
  Future<({bool excluded, Future<void> Function() undo})?> toggleExcludeFromStats(int id) async {
    final fresh = await _repo.getById(id);
    if (fresh == null) return null;
    final r = await setExcludeFromStats([id], !fresh.excludeFromStats);
    return (excluded: !fresh.excludeFromStats, undo: r.undo);
  }

  /// Flips one track from its stored state; null when the row is gone.
  Future<({bool added, Future<void> Function() undo})?> toggleFavorite(
    int id,
  ) async {
    final fresh = await _repo.getById(id);
    if (fresh == null) return null;
    final previous = fresh.isFavorite;
    await _writes.setFavorite(id, !previous);
    return (added: !previous, undo: () => _writes.setFavorite(id, previous));
  }

  /// «Preferito» of an online result (D-781): saves it as a streamed row without a file, then flips the
  /// heart; with the file already on disk the heart goes to that row, no second row. Null when no row came out.
  Future<({bool added, Future<void> Function() undo})?> favoriteOnline(YtResult r) async {
    final idx = await _ref.read(downloadIndexProvider.future);
    final id =
        await _ref.read(libraryAdderProvider).saveStreamNow(r) ??
        (await _repo.byPath(idx.pathForKey(r.indexKey) ?? ''))?.id;
    // Online (negative) ids never reach the favourite flag (R104).
    if (id == null || id <= 0) {
      AppLog.w('favorite online: no library row for ${r.indexKey}');
      return null;
    }
    return toggleFavorite(id);
  }

  /// Streamed and local rows into each playlist, in [ids] order; returns how many each took, for the picked order.
  Future<List<int>> addToPlaylists(List<int> playlistIds, List<int> ids) async {
    final repo = _ref.read(playlistRepositoryProvider);
    return [for (final p in playlistIds) await repo.addStreamTracks(p, ids)];
  }

  /// Favourites for the ids that are not yet; returns how many changed.
  Future<int> addFavorites(List<int> ids) async {
    final changed = [
      for (final t in await _repo.getByIds(ids))
        if (!t.isFavorite) t.id,
    ];
    await _writes.setFavoriteMany(changed, true);
    return changed.length;
  }

  Future<void> setLyrics(
    int id, {
    String? plain,
    String? synced,
    bool byUser = false,
  }) async {
    await _lyrics.setLyrics(id, plain: plain, synced: synced, byUser: byUser);
    // A text from a search is no longer one the user typed, and a
    // transliteration typed for the old text no longer fits.
    await _ref.read(handWrittenLyricsProvider.notifier).set(id, false);
    await _ref.read(manualRomanizationProvider.notifier).setText(id, null);
  }

  /// Saves lyrics typed or pasted by the user (F-110): timed lines make them
  /// synced. Returns null when there is nothing to save, else whether they are synced.
  Future<bool?> saveLyricsText(int id, String raw) async {
    final parsed = lyricsFromText(raw);
    if (parsed.plain == null && parsed.synced == null) return null;
    await _lyrics.setLyrics(
      id,
      plain: parsed.plain,
      synced: parsed.synced,
      byUser: true,
    );
    // A new text starts with the sync on, and an old translation no longer fits.
    await _ref.read(unsyncedLyricsProvider.notifier).setSynced(id, true);
    await _ref.read(handWrittenLyricsProvider.notifier).set(id, true);
    await _ref.read(manualRomanizationProvider.notifier).setText(id, null);
    _ref.read(lyricsTranslationProvider.notifier).clearFor(id);
    return parsed.synced != null;
  }

  /// Turns the synced version of one track on or off (D-472); its translation no longer fits.
  Future<void> setLyricsSynced(int id, bool synced) async {
    _ref.read(lyricsTranslationProvider.notifier).clearFor(id);
    await _ref.read(unsyncedLyricsProvider.notifier).setSynced(id, synced);
  }

  /// Deletes the lyrics of one track (D-471) and, when the enrichment is on,
  /// lets it look for them again. [undo] puts everything back.
  Future<Future<void> Function()> deleteLyrics(int id) async {
    final unsynced = _ref.read(unsyncedLyricsProvider.notifier);
    final handWritten = _ref.read(handWrittenLyricsProvider.notifier);
    final manual = _ref.read(manualRomanizationProvider.notifier);
    // What the undo puts back must come from the database, not from a state still loading.
    await Future.wait([unsynced.loaded, handWritten.loaded, manual.loaded]);
    final wasUnsynced = _ref.read(unsyncedLyricsProvider).contains(id);
    final wasHandWritten = _ref.read(handWrittenLyricsProvider).contains(id);
    final manualBefore = _ref.read(manualRomanizationProvider)[id];
    final snapshot = await _lyrics.clearLyrics(id);
    await unsynced.setSynced(id, true);
    await handWritten.set(id, false);
    await manual.setText(id, null);
    _ref.read(lyricsTranslationProvider.notifier).clearFor(id);
    if (autoParts(_ref.read(settingsProvider)).isNotEmpty) {
      unawaited(_ref.read(enrichCompleterProvider.notifier).start());
    }
    return () async {
      try {
        await _lyrics.restoreLyrics(id, snapshot);
        if (wasUnsynced) await unsynced.setSynced(id, false);
        if (wasHandWritten) await handWritten.set(id, true);
        if (manualBefore != null) await manual.setText(id, manualBefore);
      } on Object catch (e, st) {
        AppLog.e('undo delete lyrics failed', e, st);
      }
    };
  }

  Future<void> setIgnored(Set<int> ids, bool value) =>
      _writes.setIgnored(ids, value);

  /// «Rimuovi dalla libreria» of saved streamed rows: they stay in playlists and history. Returns how many left.
  Future<int> removeSavedStreams(List<Track> rows) async {
    var removed = 0;
    for (final t in rows) {
      final key = keyOfStreamPath(t.path);
      if (t.kind == kStreamKind && t.saved && key != null && await removeStream(key) != null) removed++;
    }
    return removed;
  }

  /// The «saved» flag of the streamed track [key] (270.11: remove and «Annulla»); returns the rows changed.
  Future<int> setStreamSaved(String key, bool saved) => _streams.setSaved(key, saved);

  /// Takes the saved stream [key] out of the library, heart included (Preferiti lists saved rows only, so the
  /// players must not keep it filled). Null when nothing changed, else what puts both back.
  Future<Future<void> Function()?> removeStream(String key) async {
    final row = await _streams.streamRow(key);
    if (await _streams.setSaved(key, false) == 0) return null;
    final hearted = row != null && row.isFavorite;
    if (hearted) await _writes.setFavorite(row.id, false);
    return () async {
      await _streams.setSaved(key, true);
      if (hearted) await _writes.setFavoriteMany([row.id], true, keepDate: true);
    };
  }

  /// The library row of the file at [path], or null.
  Future<int?> idAtPath(String path) async => (await _repo.byPath(path))?.id;

  Future<void> deleteTrack(int id) => _writes.deleteTrack(id);

  /// Drops library rows whose file is gone; returns how many went.
  Future<int> deleteMissing(List<int> ids) => _writes.deleteMissingTracks(ids);

  Future<void> resetCovers() => _covers.resetCovers();

  Future<void> setResumePosition(int id, int? ms) =>
      _writes.setResumePosition(id, ms);

  /// Start/end of the played part (D-1062); null = saved, else why it was refused.
  Future<TrimError?> setTrim(int id, int? start, int? end) => _writes.setTrim(id, start, end);

  /// «Ripristina intero»: whole file again for [ids].
  Future<void> clearTrim(List<int> ids) => _writes.clearTrim(ids);

  /// «Togli dalla cronologia», on this device only; the returned rows are what [restoreListens] takes.
  Future<List<Play>> removeListens(List<int> playIds) => _history((h) => h.remove(playIds));

  /// «Annulla» after [removeListens]; returns how many came back.
  Future<int> restoreListens(List<Play> rows) => _history((h) => h.restore(rows));

  /// «Cronologia» wiped, on this device only; returns how many plays went.
  Future<int> clearHistory() => _history((h) => h.clear());

  /// The statistics watch `plays` by themselves; «Un anno fa oggi» is a one-shot read, so it is redone.
  Future<T> _history<T>(Future<T> Function(PlayHistoryRepository) write) async {
    final out = await write(_ref.read(playHistoryRepositoryProvider));
    if (_ref.mounted) _ref.invalidate(yearAgoProvider);
    return out;
  }

  // One-shot reads the screens used to do through the repository.
  Future<List<Track>> byIds(List<int> ids) => _repo.getByIds(ids);
  Future<List<Track>> all() => _repo.watchTracks().first;

  /// Ids of the whole library (what «Riproduci tutta la libreria» plays), D-137.
  Future<List<int>> libraryIds() async => [for (final t in await all()) t.id];

  /// Plays the whole library, not what a search shows; errors are logged.
  Future<void> playLibrary() async {
    try {
      final tracks = await all();
      if (tracks.isEmpty) return;
      await _ref
          .read(playerControllerProvider)
          .playAll(
            tracks,
            context: const PlayContext(PlayContextKind.library),
            listKey: libraryListKey,
          );
    } on Object catch (e, st) {
      AppLog.e('play everything failed', e, st);
    }
  }

  /// «Shuffle+ della libreria» of the empty player: the whole library from a
  /// random song, with Shuffle+ where it is allowed; errors are logged.
  Future<void> playLibraryPlus() async {
    try {
      await _ref
          .read(playerControllerProvider)
          .playShufflePlus(
            await libraryIds(),
            context: const PlayContext(PlayContextKind.library),
            listKey: libraryListKey,
          );
    } on Object catch (e, st) {
      AppLog.e('shuffle+ of the library failed', e, st);
    }
  }

  /// What ▶ does when nothing plays (D-364): the last queue again, else Shuffle+ of the library.
  Future<void> playWhenEmpty() async {
    try {
      // Decided on what the label says (lastQueueProvider), not on the raw queue.
      final last = await _ref.read(lastQueueProvider.future);
      if (last == null ||
          !await _ref.read(playerControllerProvider).resumeLastQueue()) {
        await playLibraryPlus();
      }
    } on Object catch (e, st) {
      AppLog.w('play when empty failed', e, st);
    }
  }

  Future<List<Track>> favorites({SortSpec sort = SortSpec.title}) =>
      _repo.watchTracks(favoritesOnly: true, sort: sort).first;
  Future<List<Track>> ofAlbums(Iterable<String> keys) =>
      _repo.tracksOfAlbums(keys);
  Future<Track?> byPath(String path) => _repo.byPath(path);
  Future<List<LibraryEntryLite>> liteEntries() => _repo.liteEntries();
}

final trackOpsProvider = Provider<TrackOps>(TrackOps.new);

/// Library tracks matching a search text (all of them for ''), live.
final _allTracksProvider = StreamProvider.autoDispose<List<Track>>(
  (ref) => ref.watch(trackRepositoryProvider).watchTracks(),
);

// Accents ignored (D-500): filtered in Dart on the whole list.
final trackSearchProvider = StreamProvider.autoDispose
    .family<List<Track>, String>((ref, query) async* {
      final all = await readPlainList(ref, _allTracksProvider);
      yield await searchTracks(all, query);
    });
