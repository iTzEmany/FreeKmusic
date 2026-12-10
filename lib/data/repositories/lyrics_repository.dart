import 'dart:async';
import 'package:drift/drift.dart';
import '../db/app_database.dart';

/// Lyrics, instrumental mark and curiosities of one track.
/// The lyrics of a track and its enrichment marks, as [LyricsRepository.clearLyrics] found them.
typedef LyricsSnapshot = ({
  String? plain,
  String? synced,
  bool byUser,
  int? noneAt,
  int? syncedNoneAt,
});

class LyricsRepository {
  LyricsRepository(this._db);

  final AppDatabase _db;

  /// Stores the lyrics of one track; a missing synced version clears the column.
  /// [byUser]: the user chose or wrote them, so the enrichment never replaces them.
  Future<void> setLyrics(
    int id, {
    String? plain,
    String? synced,
    bool byUser = false,
  }) => _db.transaction(() async {
    await (_db.update(_db.tracks)..where((t) => t.id.equals(id))).write(
      TracksCompanion(lyricsPlain: Value(plain), lyricsSynced: Value(synced)),
    );
    if (byUser) {
      await _db
          .into(_db.trackEnrich)
          .insertOnConflictUpdate(
            TrackEnrichCompanion(
              trackId: Value(id),
              lyricsByUser: const Value(true),
            ),
          );
    }
  });

  /// Removes the lyrics of one track and lets the automatic search try again:
  /// the «by user» flag and the «nothing found» marks go too (D-471). Returns
  /// what was there, for [restoreLyrics].
  Future<LyricsSnapshot> clearLyrics(int id) => _db.transaction(() async {
    final t = await (_db.select(
      _db.tracks,
    )..where((t) => t.id.equals(id))).getSingle();
    final e = await (_db.select(
      _db.trackEnrich,
    )..where((e) => e.trackId.equals(id))).getSingleOrNull();
    await (_db.update(_db.tracks)..where((t) => t.id.equals(id))).write(
      const TracksCompanion(
        lyricsPlain: Value(null),
        lyricsSynced: Value(null),
      ),
    );
    await (_db.update(
      _db.trackEnrich,
    )..where((e) => e.trackId.equals(id))).write(
      const TrackEnrichCompanion(
        lyricsByUser: Value(false),
        lyricsNoneAt: Value(null),
        syncedNoneAt: Value(null),
      ),
    );
    return (
      plain: t.lyricsPlain,
      synced: t.lyricsSynced,
      byUser: e?.lyricsByUser ?? false,
      noneAt: e?.lyricsNoneAt,
      syncedNoneAt: e?.syncedNoneAt,
    );
  });

  /// Puts back exactly what [clearLyrics] took away.
  Future<void> restoreLyrics(int id, LyricsSnapshot s) =>
      _db.transaction(() async {
        await (_db.update(_db.tracks)..where((t) => t.id.equals(id))).write(
          TracksCompanion(
            lyricsPlain: Value(s.plain),
            lyricsSynced: Value(s.synced),
          ),
        );
        await (_db.update(
          _db.trackEnrich,
        )..where((e) => e.trackId.equals(id))).write(
          TrackEnrichCompanion(
            lyricsByUser: Value(s.byUser),
            lyricsNoneAt: Value(s.noneAt),
            syncedNoneAt: Value(s.syncedNoneAt),
          ),
        );
      });

  /// Marks a track as instrumental (or not); null in the column means unknown.
  Future<void> setInstrumental(int id, bool value) => _db
      .into(_db.trackEnrich)
      .insertOnConflictUpdate(
        TrackEnrichCompanion(trackId: Value(id), instrumental: Value(value)),
      );

  Future<bool?> isInstrumental(int id) async =>
      (await (_db.select(_db.trackEnrich)..where((e) => e.trackId.equals(id)))
              .getSingleOrNull())
          ?.instrumental;

  /// Stores the «curiosities» text of one track (null clears it).
  Future<void> setCuriosities(int id, String? text) =>
      (_db.update(_db.tracks)..where((t) => t.id.equals(id))).write(
        TracksCompanion(curiosities: Value(text)),
      );
}
