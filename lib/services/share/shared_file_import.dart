import 'package:drift/drift.dart';

import '../../core/app_log.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/credits_repository.dart';
import '../../data/sync/track_meta.dart';

/// What a received .m3u8 carries for a row, put into the library row [id] ONLY where the row has nothing yet:
/// year, genre, album, lyrics (plain and synced each on its own; never over a text the user wrote or chose,
/// `lyricsByUser`), trivia and credits (`saveIfNone`). Never throws: a failure is logged and the row stays as it is.
/// shortcut: an album written here does not regroup the row (`albumKey` stays), a rescan or an edit does.
Future<void> fillEmptyFromMeta(AppDatabase db, CreditsRepository credits, int id, TrackMeta m) async {
  try {
    final t = await (db.select(db.tracks)..where((r) => r.id.equals(id))).getSingleOrNull();
    if (t == null) return;
    bool empty(String? s) => s == null || s.trim().isEmpty;
    String? ifEmpty(String? have, String? got) => empty(have) && !empty(got) ? got : null;
    final byUser = (await (db.select(db.trackEnrich)..where((e) => e.trackId.equals(id))).getSingleOrNull())?.lyricsByUser ?? false;
    final album = ifEmpty(t.album, m.album), genre = ifEmpty(t.genre, m.genre);
    final plain = byUser ? null : ifEmpty(t.lyricsPlain, m.lyricsPlain);
    final synced = byUser ? null : ifEmpty(t.lyricsSynced, m.lyricsSynced);
    final trivia = ifEmpty(t.curiosities, m.curiosities);
    final year = t.year == null && m.year != null ? m.year : null;
    if (album != null || genre != null || plain != null || synced != null || trivia != null || year != null) {
      await (db.update(db.tracks)..where((r) => r.id.equals(id))).write(
        TracksCompanion(
          album: Value.absentIfNull(album),
          genre: Value.absentIfNull(genre),
          year: Value.absentIfNull(year),
          lyricsPlain: Value.absentIfNull(plain),
          lyricsSynced: Value.absentIfNull(synced),
          curiosities: Value.absentIfNull(trivia),
        ),
      );
    }
    await credits.saveIfNone(id, m.credits, m.details);
  } on Object catch (e, st) {
    AppLog.w('m3u8 import: metadata not applied', e, st);
  }
}
