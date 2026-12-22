import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../data/db/app_database.dart' show Track;
import '../services/karaoke_video/karaoke_video.dart' show isKaraokeVideo;
import 'cache_for.dart';
import 'database_providers.dart' show trackRepositoryProvider;
import 'karaoke_providers.dart' show setInstrumentalFlag;
import 'online_providers.dart' show lyricsChainProvider;
import 'track_ops.dart';

/// How the search asked by hand stands; a text found leaves it [idle].
enum LyricsSearch { idle, searching, failed, notFound }

/// The «Cerca testo» of one track (by id). It outlives the panel that started it:
/// a tab change or a closed sheet neither loses nor repeats it.
class LyricsSearchNotifier extends Notifier<LyricsSearch> {
  LyricsSearchNotifier(this.trackId);

  final int trackId;
  CancelToken? _cancel;

  @override
  LyricsSearch build() {
    ref.cacheFor(kFamilyCache);
    return LyricsSearch.idle;
  }

  /// Searches the text of [t] and saves it on that row, whatever plays by then.
  Future<void> search(Track t) async {
    if (state == LyricsSearch.searching) return;
    final token = _cancel = CancelToken();
    // Alive while searching, listened or not.
    final link = ref.keepAlive();
    bool dropped() => token.isCancelled || !ref.mounted;
    state = LyricsSearch.searching;
    try {
      final repo = ref.read(trackRepositoryProvider);
      final before = await repo.getById(t.id);
      if (dropped()) return;
      final r = await ref.read(lyricsChainProvider).find(t, ignoreDuration: isKaraokeVideo(t), cancel: token);
      if (dropped()) return;
      final now = await repo.getById(t.id);
      if (dropped()) return;
      // A text written while searching wins.
      if (now?.lyricsPlain != before?.lyricsPlain || now?.lyricsSynced != before?.lyricsSynced) {
        state = LyricsSearch.idle;
        return;
      }
      final found = r.lyrics;
      var outcome = LyricsSearch.idle;
      if (r.instrumental) {
        await setInstrumentalFlag(ref, t, true);
      } else if (found == null) {
        outcome = r.failed ? LyricsSearch.failed : LyricsSearch.notFound;
      } else {
        // A text the user found clears a wrong instrumental flag (D-700).
        await setInstrumentalFlag(ref, t, false);
        // The user asked for this text: the automatic searches never replace it.
        await ref.read(trackOpsProvider).setLyrics(t.id, plain: found.plain, synced: found.synced, byUser: true);
      }
      if (!dropped()) state = outcome;
    } on Object catch (e, st) {
      if (dropped()) return;
      AppLog.w('lyrics search failed', e, st);
      state = LyricsSearch.failed;
    } finally {
      link.close();
    }
  }

  /// Drops the running search: a late answer changes nothing.
  void cancel() {
    _cancel?.cancel();
    state = LyricsSearch.idle;
  }
}

final lyricsSearchProvider = NotifierProvider.autoDispose
    .family<LyricsSearchNotifier, LyricsSearch, int>(LyricsSearchNotifier.new);
