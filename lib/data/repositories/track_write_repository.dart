import 'dart:async';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import '../../core/clock.dart';
import '../../core/text_utils.dart';
import '../sync/track_meta.dart';
import 'stream_key.dart';
import '../db/app_database.dart';
import '../db/tables.dart' show TombstoneKind;
import '../db/chunked.dart';
import 'track_genre_repository.dart';
import 'sync_tombstone_repository.dart';
import 'track_kinds.dart';
import 'track_trim.dart';
import 'trim_policy.dart';
import '../../core/app_log.dart';
import './cover_rows_repository.dart';
import 'genre_pick_repository.dart';

/// Writes to `tracks`: scan upsert, received meta, flags, lengths, play counters and deletes.
class TrackWriteRepository {
  TrackWriteRepository(this._db) : _covers = CoverRowsRepository(_db);

  final AppDatabase _db;
  final CoverRowsRepository _covers;

  /// Inserts new rows; for existing paths only file-derived fields change, so
  /// favourites, lyrics, counters and user edits survive a rescan. [genresByPath]
  /// are the genres read for a path; they replace its `track_genres` rows.
  Future<void> upsertBatch(
    List<TracksCompanion> rows, {
    Map<String, List<String>> genresByPath = const {},
  }) async {
    if (rows.isEmpty) return;
    final genres = TrackGenreRepository(_db);
    await _db.transaction(() async {
      final newGenres = <int, List<String>>{};
      final retagged = <int>[]; // another title or artist: what was found online is of the old ones
      for (var row in rows) {
        final path = row.path.value;
        // The album's hand-picked cover may have changed since the scan read it.
        if (row.coverSource.present && row.coverSource.value == 1) {
          row = await _covers.freshAlbumCover(row);
        }
        final existing = await (_db.select(
          _db.tracks,
        )..where((t) => t.path.equals(path))).getSingleOrNull();
        if (existing == null) {
          final id = await _db.into(_db.tracks).insert(row);
          final g = genresByPath[path];
          if (g != null) newGenres[id] = g;
          continue;
        }
        final keepText = existing.userEdited;
        if (!keepText &&
            (row.title.present && row.title.value != existing.title ||
                row.artist.present && row.artist.value != existing.artist)) {
          retagged.add(existing.id);
        }
        // A row moved to another album leaves the album's hand-picked cover behind.
        final moved =
            existing.coverSource == 1 &&
            !keepText &&
            row.albumKey.present &&
            row.albumKey.value != existing.albumKey;
        final handPicked = existing.coverSource > 0 && !moved;
        final keepCover =
            handPicked ||
            keepText && !(row.hasCover.present && row.hasCover.value);
        // A hash of the old bytes says nothing about the new ones.
        final changed =
            existing.sizeBytes != row.sizeBytes.value ||
            existing.mtimeMs != row.mtimeMs.value;
        await (_db.update(
          _db.tracks,
        )..where((t) => t.id.equals(existing.id))).write(
          TracksCompanion(
            folderId: row.folderId,
            title: keepText ? const Value.absent() : row.title,
            artist: keepText ? const Value.absent() : row.artist,
            albumArtist: keepText ? const Value.absent() : row.albumArtist,
            album: keepText ? const Value.absent() : row.album,
            albumKey: keepText ? const Value.absent() : row.albumKey,
            trackNumber: row.trackNumber,
            discNumber: row.discNumber,
            year: row.year,
            genre: row.genre,
            durationMs: row.durationMs,
            format: row.format,
            sampleRateHz: row.sampleRateHz,
            bitDepth: row.bitDepth,
            bitrateKbps: row.bitrateKbps,
            channels: row.channels,
            sizeBytes: row.sizeBytes,
            mtimeMs: row.mtimeMs,
            // An edited row keeps the cover it was given when the scan finds none.
            hasCover: keepCover ? const Value.absent() : row.hasCover,
            coverKey: keepCover ? const Value.absent() : row.coverKey,
            // A hand-picked cover stays; a row that joins a hand-picked album takes its source.
            coverSource: handPicked ? const Value.absent() : row.coverSource,
            replayGainDb: row.replayGainDb,
            isrc: (existing.isrc ?? '').isEmpty
                ? row.isrc
                : const Value.absent(),
            missing: const Value(false),
            hiddenByFolder: const Value(false), // a row hidden by «Rimuovi cartella» returns with its folder
            // An «Apri con» row (kind 1, `external|` album) becomes a library track once a scan finds it.
            kind: existing.albumKey.startsWith(kExternalAlbumPrefix) ? const Value(kMusicKind) : const Value.absent(),
            sha256: changed ? const Value(null) : const Value.absent(),
          ),
        );
        // A rescan that finds another length (file replaced outside the app) drops the trim (R-395).
        if (row.durationMs.present) {
          final drop = TrimPolicy.onDurationChanged(existing, row.durationMs.value);
          if (drop != null) {
            AppLog.i('trim of track ${existing.id} dropped: duration ${existing.durationMs} -> ${row.durationMs.value}');
            await (_db.update(_db.tracks)..where((t) => t.id.equals(existing.id))).write(drop);
          }
        }
        final g = genresByPath[path];
        if (g != null) newGenres[existing.id] = g;
      }
      await genres.replaceMany(newGenres);
      if (retagged.isNotEmpty) await GenrePickRepository(_db).forgetSongs(retagged);
    });
  }

  /// Writes the non-null fields of a received [TrackMeta] over the row (the
  /// sender's package wins over the local tags), recomputes `albumKey` and
  /// sets `userEdited` so a rescan keeps title, artist and album.
  /// `enrichStatus` is not applied: the receiver judges its own enrichment.
  /// shortcut: year/genre/numbers come back from the file on a rescan if it
  /// changes outside Codecore; fixed by writing tags (37.4).
  /// Returns the new `albumKey`, or null when the row does not exist.
  Future<String?> applyReceivedMeta(int trackId, TrackMeta m) async {
    final t = await (_db.select(
      _db.tracks,
    )..where((r) => r.id.equals(trackId))).getSingleOrNull();
    if (t == null) return null;
    final albumArtist = m.albumArtist ?? t.albumArtist;
    final artist = m.artist ?? t.artist;
    final album = m.album ?? t.album;
    final key = computeAlbumKey(
      albumArtist: albumArtist,
      artist: artist,
      album: album,
      directory: p.dirname(t.path),
    );
    await (_db.update(_db.tracks)..where((r) => r.id.equals(trackId))).write(
      TracksCompanion(
        title: Value(m.title ?? t.title),
        artist: Value(artist),
        albumArtist: Value(albumArtist),
        album: Value(album),
        albumKey: Value(key),
        year: Value(m.year ?? t.year),
        genre: Value(m.genre ?? t.genre),
        trackNumber: Value(m.trackNumber ?? t.trackNumber),
        discNumber: Value(m.discNumber ?? t.discNumber),
        isrc: Value(m.isrc ?? t.isrc),
        lyricsPlain: Value(m.lyricsPlain ?? t.lyricsPlain),
        lyricsSynced: Value(m.lyricsSynced ?? t.lyricsSynced),
        userEdited: const Value(true),
      ),
    );
    if ((m.title ?? t.title) != t.title || artist != t.artist || album != t.album) {
      await GenrePickRepository(_db).forgetSongs([trackId]);
    }
    await _covers.settleMovedCover(t, key);
    return key;
  }

  Future<Map<String, ({int size, int mtime})>> fileIndexForFolder(
    int folderId,
  ) async {
    final rows = await (_db.select(
      _db.tracks,
    )..where((t) => t.folderId.equals(folderId))).get();
    return {
      for (final r in rows) r.path: (size: r.sizeBytes, mtime: r.mtimeMs),
    };
  }

  Future<Set<String>> missingPathsForFolder(int folderId) async {
    final rows =
        await (_db.select(_db.tracks)..where(
              (t) => t.folderId.equals(folderId) & t.missing.equals(true),
            ))
            .get();
    return rows.map((r) => r.path).toSet();
  }

  Future<void> markMissing(Set<String> paths, bool missing) async {
    if (paths.isEmpty) return;
    await _db.transaction(() async {
      for (final chunk in chunked(paths.toList())) {
        await (_db.update(_db.tracks)..where((t) => t.path.isIn(chunk))).write(
          TracksCompanion(missing: Value(missing)),
        );
      }
    });
  }

  Future<void> registerPlay(int id) async {
    await _db.customUpdate(
      'UPDATE tracks SET play_count = play_count + 1, last_played_at = ? WHERE id = ?',
      variables: [
        Variable.withInt(DateTime.now().millisecondsSinceEpoch),
        Variable.withInt(id),
      ],
      updates: {_db.tracks},
    );
  }

  /// Where a long track was left (see `resumePointFor`); null clears it.
  Future<void> setResumePosition(int id, int? ms) =>
      (_db.update(_db.tracks)..where((t) => t.id.equals(id))).write(
        TracksCompanion(resumePositionMs: Value(ms)),
      );

  /// The length the player measured (an episode's tags or feed can be wrong).
  Future<void> setDurationMs(int id, int ms) =>
      (_db.update(_db.tracks)..where((t) => t.id.equals(id))).write(
        TracksCompanion(durationMs: Value(ms)),
      );

  /// Local mp3 music files that are there (no episodes: the player corrects their length; no
  /// stream shadow rows), for the one-off length fix.
  Future<List<({int id, String path, int durationMs, int? bitrateKbps})>>
  mp3LengthRows() async {
    final rows =
        await (_db.select(_db.tracks)..where(
              (t) =>
                  t.format.equals('mp3') &
                  t.kind.equals(kMusicKind) &
                  t.missing.equals(false),
            ))
            .get();
    return [
      for (final r in rows)
        if (!r.path.startsWith('stream:'))
          (
            id: r.id,
            path: r.path,
            durationMs: r.durationMs,
            bitrateKbps: r.bitrateKbps,
          ),
    ];
  }

  /// Only the length and the bitrate: titles, artists and the rest stay as they are.
  Future<void> setLengths(
    List<({int id, int durationMs, int bitrateKbps})> rows,
  ) => _db.transaction(() async {
    for (final r in rows) {
      await (_db.update(_db.tracks)..where((t) => t.id.equals(r.id))).write(
        TracksCompanion(
          durationMs: Value(r.durationMs),
          bitrateKbps: Value(r.bitrateKbps),
        ),
      );
    }
  });

  /// Hides or shows tracks (the duplicates a merge leaves behind). The
  /// scanner never touches the flag, so a hidden file stays hidden.
  Future<void> setIgnored(Set<int> ids, bool value) async {
    if (ids.isEmpty) return;
    await _db.transaction(() async {
      for (final chunk in chunked(ids.toList())) {
        await (_db.update(_db.tracks)..where((t) => t.id.isIn(chunk))).write(
          TracksCompanion(ignored: Value(value)),
        );
      }
    });
  }

  Future<void> deleteTrack(int id) => deleteTracks([id]);

  /// Marks a track as edited by hand (its tags then survive a rescan) or not.
  Future<void> setUserEdited(int id, bool value) =>
      (_db.update(_db.tracks)..where((t) => t.id.equals(id))).write(
        TracksCompanion(userEdited: Value(value)),
      );

  Future<void> setFavorite(int id, bool value) => setFavoriteMany([id], value);

  /// Sets the favourite flag of many tracks in one transaction. A heart put on is dated (`favorited_at`)
  /// and clears the `favoriteStream` tombstone; one taken off a streamed row leaves it (D-708).
  /// [keepDate]: a heart given back by an undo keeps its old date.
  Future<void> setFavoriteMany(List<int> ids, bool value, {bool keepDate = false}) async {
    if (ids.isEmpty) return;
    await _db.transaction(() async {
      for (final chunk in chunked(ids)) {
        final changing = (_db.tracks.id.isIn(chunk) & _db.tracks.isFavorite.equals(!value));
        final streams = await (_db.selectOnly(_db.tracks)
              ..addColumns([_db.tracks.path])
              ..where(changing & _db.tracks.kind.equals(kStreamKind)))
            .map((r) => r.read(_db.tracks.path)!)
            .get();
        if (value && !keepDate) {
          await (_db.update(_db.tracks)..where((t) => changing)).write(TracksCompanion(favoritedAt: Value(nowMs())));
        }
        await (_db.update(_db.tracks)..where((t) => t.id.isIn(chunk))).write(
          TracksCompanion(isFavorite: Value(value)),
        );
        final tomb = SyncTombstoneRepository(_db);
        for (final path in streams) {
          final key = keyOfStreamPath(path);
          if (key == null) continue;
          await (value ? tomb.clear(TombstoneKind.favoriteStream, key) : tomb.record(TombstoneKind.favoriteStream, key));
        }
      }
    });
  }

  /// Sets `exclude_from_stats` (D-1047) on [ids] and dates the change (exclude and re-admit alike); the listens stay recorded.
  Future<void> setExcludeFromStats(List<int> ids, bool value) async {
    if (ids.isEmpty) return;
    final now = nowMs();
    await _db.transaction(() async {
      for (final chunk in chunked(ids)) {
        await (_db.update(_db.tracks)..where((t) => t.id.isIn(chunk))).write(TracksCompanion(excludeFromStats: Value(value), excludeFromStatsAt: Value(now)));
      }
    });
  }

  /// Sets the trim of [id] (D-1062); null start/end = file start/end. Returns why it was refused, null when saved.
  /// Episodes (kind 1) are refused (R-384); both null clears the trim.
  Future<TrimError?> setTrim(int id, int? start, int? end) async {
    final t = await (_db.select(_db.tracks)..where((r) => r.id.equals(id))).getSingleOrNull();
    if (t == null) return TrimError.notFound;
    if (t.kind == kEpisodeKind) return TrimError.episode;
    // A point that changes nothing is no trim: 0 start and an end at the file end are stored as null.
    if (start == 0) start = null;
    if (end != null && end == t.durationMs) end = null;
    if (start != null || end != null) {
      final err = checkTrim(start, end, t.durationMs);
      if (err != null) return err;
    }
    await (_db.update(_db.tracks)..where((r) => r.id.equals(id))).write(
      TracksCompanion(trimStartMs: Value(start), trimEndMs: Value(end), trimUpdatedAt: Value(nowMs())),
    );
    return null;
  }

  /// «Salta inizio/fine…» on many tracks (R-394): the same [skipStartMs] off the start and [cutEndMs] off the end of each
  /// file; a part given as 0 keeps the point the track already has. Episodes, unknown lengths and results under [kMinPlayedMs] are skipped. One transaction.
  Future<({int trimmed, int skipped})> trimMany(List<int> ids, {required int skipStartMs, required int cutEndMs}) async {
    var trimmed = 0;
    final now = nowMs();
    await _db.transaction(() async {
      for (final chunk in chunked(ids)) {
        for (final t in await (_db.select(_db.tracks)..where((r) => r.id.isIn(chunk))).get()) {
          final start = skipStartMs > 0 ? skipStartMs : t.trimStartMs;
          final end = cutEndMs > 0 ? t.durationMs - cutEndMs : t.trimEndMs;
          if (t.kind == kEpisodeKind || t.durationMs <= 0 || checkTrim(start, end, t.durationMs) != null) continue;
          await (_db.update(_db.tracks)..where((r) => r.id.equals(t.id))).write(
            TracksCompanion(trimStartMs: Value(start), trimEndMs: Value(end), trimUpdatedAt: Value(now)),
          );
          trimmed++;
        }
      }
    });
    return (trimmed: trimmed, skipped: ids.length - trimmed);
  }

  /// «Ripristina intero» (R-385): removes both points from [ids] and dates the change; rows with no trim stay as they are.
  Future<void> clearTrim(List<int> ids) async {
    if (ids.isEmpty) return;
    final now = nowMs();
    await _db.transaction(() async {
      for (final chunk in chunked(ids)) {
        await (_db.update(_db.tracks)..where((t) => t.id.isIn(chunk) & (t.trimStartMs.isNotNull() | t.trimEndMs.isNotNull())))
            .write(TracksCompanion(trimStartMs: const Value(null), trimEndMs: const Value(null), trimUpdatedAt: Value(now)));
      }
    });
  }

  /// Forgets library rows, but only those whose file is gone (`missing`): a
  /// track that is still there is never touched. Returns how many went.
  Future<int> deleteMissingTracks(List<int> ids) async {
    if (ids.isEmpty) return 0;
    return _db.transaction(() async {
      var removed = 0;
      for (final chunk in chunked(ids)) {
        removed += await (_db.delete(
          _db.tracks,
        )..where((t) => t.id.isIn(chunk) & t.missing.equals(true))).go();
      }
      return removed;
    });
  }

  /// Deletes library rows whatever their state (the caller has already made
  /// sure the files are gone). Playlist entries, history and tags go with them
  /// (cascade). Returns how many rows went.
  Future<int> deleteTracks(List<int> ids) async {
    if (ids.isEmpty) return 0;
    return _db.transaction(() async {
      var removed = 0;
      for (final chunk in chunked(ids)) {
        // A saved streamed row leaves the library: tombstone. A file row (kind 0) never gets one.
        final t = _db.tracks;
        final streams = await (_db.selectOnly(t)
              ..addColumns([t.path, t.saved, t.isFavorite])
              ..where(t.id.isIn(chunk) & t.kind.equals(kStreamKind) & (t.saved.equals(true) | t.isFavorite.equals(true))))
            .get();
        final tomb = SyncTombstoneRepository(_db);
        for (final r in streams) {
          final key = keyOfStreamPath(r.read(t.path)!);
          if (key == null) continue;
          if (r.read(t.saved)!) await tomb.record(TombstoneKind.savedStream, key);
          if (r.read(t.isFavorite)!) await tomb.record(TombstoneKind.favoriteStream, key);
        }
        removed += await (_db.delete(
          _db.tracks,
        )..where((t) => t.id.isIn(chunk))).go();
      }
      return removed;
    });
  }
}
