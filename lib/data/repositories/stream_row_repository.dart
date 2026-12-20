import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import '../../core/app_log.dart';
import '../../core/clock.dart';
import '../../core/text_utils.dart';
import 'stream_key.dart';
import '../../core/online/yt_types.dart' show YtResult;
import '../db/app_database.dart';
import '../db/tables.dart' show TombstoneKind;
import 'duplicate_repository.dart';
import 'not_duplicate_repository.dart';
import 'light_tracks.dart';
import 'favorite_collections_repository.dart';
import '../db/chunked.dart';
import 'sync_tombstone_repository.dart';
import 'track_kinds.dart';
import 'track_trim.dart';
import 'trim_policy.dart';
import './track_repository.dart';
import './cover_rows_repository.dart';

/// Gets what a saved stream shows for its thumbnail [url]: a `coverKey` and whether it is the album's real cover
/// (`real`; a thumbnail is not: the row keeps `hasCover` false so the enrichment still asks for the large one),
/// or null (set from outside: a repository starts no network call of its own, so `services/` supplies this one).
/// [albumKeyNow] is the album key the row has now, or null when the row no longer wants a cover: the function
/// asks it before and after the download and saves under the last answer.
typedef StreamCoverFetch = Future<({String key, bool real})?> Function(String url, Future<String?> Function() albumKeyNow);

/// The streamed-track shadow rows (`kind = 2`) of `tracks`: cache, save, promote, demote, merge, rekey and ingest.
class StreamRowRepository {
  StreamRowRepository(this._db) : _tracks = TrackRepository(_db), _covers = CoverRowsRepository(_db);

  final AppDatabase _db;
  final TrackRepository _tracks;
  final CoverRowsRepository _covers;

  /// How saved streams get their cover; null = none is downloaded (tests, sync and backup merge, which
  /// build their own repository: a stream that arrives from outside has no thumbnail and waits for the enrichment).
  StreamCoverFetch? coverFetch;

  /// At most this many thumbnails download at once (a whole playlist saved together).
  static const maxCoverDownloads = 3;
  final _coverJobs = <String, Future<void>>{};
  final _albumTurn = <String, Future<void>>{};
  final _coverWaiting = Queue<Completer<void>>();
  var _coverRunning = 0;

  /// Completes when the cover downloads started so far are over (tests, shutdown).
  Future<void> get coverDownloadsDone async {
    while (_coverJobs.isNotEmpty) {
      await Future.wait(_coverJobs.values.toList());
    }
  }

  /// After the save has committed (never inside its transaction): downloads the thumbnail of [r] in the
  /// background, one job per track key and one at a time per album. Nothing here delays or fails the save; a
  /// failure is logged and the row stays as it is (the enrichment looks for the cover later).
  void _fetchCover(YtResult r) {
    final url = r.thumbnailUrl;
    final fetch = coverFetch;
    if (fetch == null || url == null || url.isEmpty) return;
    final key = r.indexKey;
    if (_coverJobs.containsKey(key)) return;
    _coverJobs[key] = _downloadCover(key, url, fetch)
        .catchError((Object e, StackTrace st) => AppLog.w('cover of $key failed', e, st))
        .whenComplete(() {
          _coverJobs.remove(key); // a block: returning the removed future would make it wait for itself
        });
  }

  Future<void> _downloadCover(String key, String url, StreamCoverFetch fetch) async {
    final first = await streamRow(key);
    if (first == null || !_wantsCover(first)) return;
    // The file is per album: the tracks of one album take their turns, so the first one's file serves the rest.
    final prev = _albumTurn[first.albumKey] ?? Future<void>.value();
    final run = prev.then((_) => _downloadInTurn(first.id, url, fetch));
    final safe = run.then<void>((_) {}, onError: (Object _) {}); // the failure goes to this job's caller only
    _albumTurn[first.albumKey] = safe;
    try {
      await run;
    } finally {
      if (identical(_albumTurn[first.albumKey], safe)) _albumTurn.remove(first.albumKey);
    }
  }

  bool _wantsCover(Track t) => t.kind == kStreamKind && t.coverKey == null && t.coverSource == 0;

  Future<void> _downloadInTurn(int id, String url, StreamCoverFetch fetch) async {
    if (_coverRunning >= maxCoverDownloads) {
      final turn = Completer<void>();
      _coverWaiting.add(turn);
      await turn.future;
    } else {
      _coverRunning++;
    }
    try {
      String? used; // the album key of the last answer: the file was saved under it
      Future<String?> albumNow() async {
        final row = await _tracks.getById(id); // by id: the key may have changed (import tags, rekey, edit)
        return used = row != null && _wantsCover(row) ? row.albumKey : null;
      }

      final got = await fetch(url, albumNow);
      final album = used;
      if (got == null || album == null) return;
      // Rows of that album still bare and automatic get the file; a hand-picked or existing cover stays.
      await (_db.update(_db.tracks)
            ..where((t) => t.albumKey.equals(album) & t.coverKey.isNull() & t.coverSource.equals(0)))
          .write(TracksCompanion(hasCover: Value(got.real), coverKey: Value(got.key)));
    } finally {
      if (_coverWaiting.isEmpty) {
        _coverRunning--;
      } else {
        _coverWaiting.removeFirst().complete(); // the slot passes on
      }
    }
  }

  /// The shadow rows (`kind = 2`) among [ids], as list rows; other ids are skipped.
  Future<List<Track>> streamRowsAmong(List<int> ids) => inChunks(
        ids,
        (c) => lightSelect(
          _db,
          _db.select(_db.tracks)
            // A streamed YouTube Music episode (kind 1) has the same kind of path.
            ..where(
              (t) =>
                  t.id.isIn(c) &
                  t.kind.isIn(const [kStreamKind, kEpisodeKind]) &
                  t.path.like('stream:%'),
            ),
        ).get(),
      );

  /// The shadow row (`kind = 2`) of the streamed track [key], if it has one. A podcast episode
  /// (kind 1) on the same path is not one: promote and merge never touch it.
  Future<Track?> streamRow(String key) async {
    final row = await _tracks.byPath(streamPathOf(key));
    return row != null && row.kind == kStreamKind ? row : null;
  }

  /// The saved shadow rows (`kind = 2`) among the streamed [keys], by key: one query for a whole shared page.
  Future<Map<String, Track>> savedStreamRows(List<String> keys) async {
    final rows = await inChunks(
      [for (final k in keys) streamPathOf(k)],
      (c) => lightSelect(_db, _db.select(_db.tracks)..where((t) => t.path.isIn(c) & t.kind.equals(kStreamKind))).get(),
    );
    return {for (final r in rows) if (r.saved) ?keyOfStreamPath(r.path): r};
  }

  /// Keys of the streamed tracks (shadow rows) marked as favourites: the cache evicts them last.
  Future<Set<String>> favoriteStreamKeys() async {
    final rows = await (_db.select(_db.tracks)
          ..where((t) => t.kind.equals(kStreamKind) & t.isFavorite.equals(true)))
        .get();
    return {for (final r in rows) ?keyOfStreamPath(r.path)};
  }

  /// Deletes the shadow rows with no plays, except the [keepKeys] ones (still
  /// in the cache). Rows with plays stay (D-81), and so do the ones in a playlist
  /// (D-524) and the hearted ones (their heart travels with a sync). Returns how many went.
  Future<int> deleteUnplayedStreamRows({Set<String> keepKeys = const {}}) =>
      (_db.delete(_db.tracks)..where(
            (t) =>
                t.kind.equals(kStreamKind) &
                t.saved.equals(false) &
                t.isFavorite.equals(false) &
                t.path.isNotIn([for (final k in keepKeys) streamPathOf(k)]) &
                notExistsQuery(
                  _db.select(_db.plays)
                    ..where((pl) => pl.trackId.equalsExp(t.id)),
                ) &
                // A row in a playlist is the playlist's track: deleting it would cascade (D-524).
                notExistsQuery(
                  _db.select(_db.playlistTracks)
                    ..where((pt) => pt.trackId.equalsExp(t.id)),
                ),
          ))
          .go();

  /// Turns the shadow row of [key] into a library track at [path] (R-10): `kind = 0`,
  /// real path and [folderId] (so the scan finds it by path and skips it), and the
  /// `albumKey` a scanned file there would get. Plays, text and cover stay (a thumbnail does not: it is no cover of a file).
  /// Returns the updated row, or null when there is no shadow row.
  Future<Track?> promoteStreamRow(
    String key,
    String path,
    int folderId,
    File file,
  ) async {
    final row = await streamRow(key);
    if (row == null) return null;
    final stat = await file.stat();
    await (_db.update(_db.tracks)..where((t) => t.id.equals(row.id))).write(
      TracksCompanion(
        path: Value(path),
        kind: const Value(kMusicKind),
        folderId: Value(folderId),
        format: Value(p.extension(path).replaceFirst('.', '').toLowerCase()),
        sizeBytes: Value(stat.size),
        mtimeMs: Value(stat.modified.millisecondsSinceEpoch),
        albumKey: Value(
          computeAlbumKey(
            albumArtist: row.albumArtist,
            artist: row.artist,
            album: row.album,
            directory: p.dirname(path),
          ),
        ),
        missing: const Value(false),
        saved: const Value(false),
        coverKey: row.hasCover || row.coverSource > 0 ? const Value.absent() : const Value(null),
      ),
    );
    return _tracks.getById(row.id);
  }

  /// «Libera spazio»: the file row [id] (downloaded from [key]) becomes a saved stream row, the inverse
  /// of [promoteStreamRow]. The id stays, so playlists, plays, favourite and lyrics stay. Returns the
  /// row as it was (for [restoreRow]), or null when [id] is not a file row. The CALLER deletes the file
  /// after this returns. [onMerged] gets (deleted shadow id, [id]) once committed, so queues can follow.
  Future<Track?> demoteToStream(int id, String key, {void Function(int gone, int keep)? onMerged}) async {
    int? gone;
    final before = await _db.transaction(() async {
    final row = await _tracks.getById(id);
    if (row == null || row.kind != kMusicKind) return null;
    // The track was streamed before: its shadow row (same path) would collide; its listens move here.
    gone = await mergeStreamRow(key, id);
    var albumKey = streamAlbumKey(albumArtist: row.albumArtist, artist: row.artist, album: row.album);
    // A generic album would lump unrelated tracks together; a hand-picked key is kept.
    if (row.userEdited) {
      albumKey = 'stream|${favoriteAlbumKey(row.albumKey)}';
    } else if (albumKey.startsWith('stream|unknown|')) {
      albumKey = 'stream|$key';
    }
    await (_db.update(_db.tracks)..where((t) => t.id.equals(id))).write(
      TracksCompanion(
        path: Value(streamPathOf(key)),
        kind: const Value(kStreamKind),
        saved: const Value(true),
        albumKey: Value(albumKey),
        folderId: const Value(null),
        format: const Value(''),
        sizeBytes: const Value(0),
        mtimeMs: const Value(0),
        missing: const Value(false),
      ),
    );
    await SyncTombstoneRepository(_db).clear(TombstoneKind.savedStream, key);
    if (row.isFavorite) await SyncTombstoneRepository(_db).clear(TombstoneKind.favoriteStream, key);
    await FavoriteCollectionsRepository(_db).followAlbumKey(row.albumKey, albumKey);
    await _covers.settleMovedCover(row, albumKey);
    return row;
    });
    if (gone != null) {
      try {
        onMerged?.call(gone!, id);
      } on Object catch (e, st) {
        AppLog.w('shadow merge callback failed', e, st); // the merge is committed: the caller goes on
      }
    }
    return before;
  }

  /// Puts [before] (as returned by [demoteToStream]) back, when the file could not be deleted.
  /// shortcut: the tombstones cleared by [demoteToStream] are not put back (a rare failed delete; the peer's copy wins next sync).
  Future<void> restoreRow(Track before) => _db.transaction(() async {
    final now = await _tracks.getById(before.id);
    await _db.update(_db.tracks).replace(before);
    if (now != null) await FavoriteCollectionsRepository(_db).followAlbumKey(now.albumKey, before.albumKey);
  });

  /// Keeps the YouTube video id of the download [indexKey] (`youtube:<id>`) on the file row [id] (D-713).
  /// Other sources and malformed ids leave the row alone.
  Future<void> setVideoId(int id, String indexKey) async {
    if (!indexKey.startsWith('youtube:')) return;
    final v = indexKey.substring('youtube:'.length);
    if (!ytIdRe.hasMatch(v)) return;
    await (_db.update(_db.tracks)..where((t) => t.id.equals(id))).write(TracksCompanion(videoId: Value(v)));
  }

  /// A fresh download [keepId] of the track [key] was streamed before: its listens,
  /// counts, lyrics and curiosities move to [keepId] (as in `DuplicateRepository.merge`)
  /// and the shadow row goes. Returns the id of the deleted shadow row (a queue may still
  /// hold it), or null when there was nothing to merge.
  Future<int?> mergeStreamRow(String key, int keepId) async {
    final shadow = await streamRow(key);
    if (shadow == null || shadow.id == keepId) return null;
    await DuplicateRepository(_db).merge(keepId, [shadow.id]);
    // The shadow's trim follows when the kept row has none and the points fit its length (R-395).
    final keep = await _tracks.getById(keepId);
    if (keep != null && keep.trimStartMs == null && keep.trimEndMs == null && (shadow.trimStartMs != null || shadow.trimEndMs != null)) {
      final fits = shadow.durationMs <= 0 || keep.durationMs <= 0 || (shadow.durationMs - keep.durationMs).abs() <= TrimPolicy.toleranceMs;
      if (fits && (keep.durationMs <= 0 || checkTrim(shadow.trimStartMs, shadow.trimEndMs, keep.durationMs) == null)) {
        await (_db.update(_db.tracks)..where((t) => t.id.equals(keepId))).write(
          TracksCompanion(trimStartMs: Value(shadow.trimStartMs), trimEndMs: Value(shadow.trimEndMs), trimUpdatedAt: Value(shadow.trimUpdatedAt)),
        );
      }
    }
    await NotDuplicateRepository(_db).moveInto(keepId, shadow.id); // the delete below would cascade them away
    // The album's YouTube Music id: the kept row's own value wins, the shadow's fills a gap.
    final id = shadow.albumBrowseId;
    if (id != null) {
      await (_db.update(_db.tracks)..where((t) => t.id.equals(keepId) & t.albumBrowseId.isNull() & t.userEdited.equals(false)))
          .write(TracksCompanion(albumBrowseId: Value(id)));
    }
    await (_db.delete(_db.tracks)..where((t) => t.id.equals(shadow.id))).go();
    return shadow.id;
  }

  /// A saved stream row whose video vanished: the SAME row (id, playlists, plays, favourite) moves to the
  /// replacement [newKey]. A shadow row already at [newKey] is merged into it ([mergeStreamRow]); an episode
  /// there makes this a no-op; when that row was edited by hand its title, artist, album and album key win.
  /// A replacement that is already a downloaded FILE is the caller's check (`VanishedTracks.hasFile`: skip + log).
  /// The old cache fields go; the old key's cache file stays and the LRU removes it. Returns true when the row moved.
  /// [onMerged] gets (deleted shadow id, [id]) once committed.
  Future<bool> rekeyStream(int id, String newKey, {void Function(int gone, int keep)? onMerged}) async {
    int? gone;
    final moved = await _db.transaction(() async {
    final row = await _tracks.getById(id);
    final oldKey = row == null || row.kind != kStreamKind ? null : keyOfStreamPath(row.path);
    if (oldKey == null || oldKey == newKey) return false;
    final other = await _tracks.byPath(streamPathOf(newKey));
    if (other != null && other.kind != kStreamKind) return false;
    gone = await mergeStreamRow(newKey, id);
    final hadTrim = row!.trimStartMs != null || row.trimEndMs != null;
    final keep = other != null && other.userEdited; // the existing row's hand-made metadata survives
    // Only the row's own key follows; a shared or hand-picked album key stays.
    final albumKey = keep ? other.albumKey : (row.albumKey == 'stream|$oldKey' ? 'stream|$newKey' : row.albumKey);
    await (_db.update(_db.tracks)..where((t) => t.id.equals(id))).write(
      TracksCompanion(
        path: Value(streamPathOf(newKey)),
        albumKey: Value(albumKey),
        title: keep ? Value(other.title) : const Value.absent(),
        artist: keep ? Value(other.artist) : const Value.absent(),
        album: keep ? Value(other.album) : const Value.absent(),
        albumArtist: keep ? Value(other.albumArtist) : const Value.absent(),
        userEdited: keep ? const Value(true) : const Value.absent(),
        format: const Value(''),
        sizeBytes: const Value(0),
        mtimeMs: const Value(0),
        missing: const Value(false),
        // Another video: the old points would cut the wrong part.
        trimStartMs: hadTrim ? const Value(null) : const Value.absent(),
        trimEndMs: hadTrim ? const Value(null) : const Value.absent(),
      ),
    );
    // The old key is gone from here (the peer must drop it), the new one is back.
    final tomb = SyncTombstoneRepository(_db);
    for (final (on, kind) in [(row.saved, TombstoneKind.savedStream), (row.isFavorite, TombstoneKind.favoriteStream)]) {
      if (!on) continue;
      await tomb.record(kind, oldKey);
      await tomb.clear(kind, newKey);
    }
    await _covers.settleMovedCover(row, albumKey);
    return true;
    });
    if (gone != null) {
      try {
        onMerged?.call(gone!, id);
      } on Object catch (e, st) {
        AppLog.w('shadow merge callback failed', e, st); // the merge is committed: the caller goes on
      }
    }
    return moved;
  }

  /// Creates or refreshes the shadow row (`kind = 2`) of the streamed track
  /// [key] whose cached [file] is ready; one row per key. Returns its id.
  Future<int> upsertStreamRow(String key, YtResult r, File file) async {
    final stat = await file.stat();
    final path = streamPathOf(key);
    final row = _streamRow(
      key,
      r,
      format: p.extension(file.path).replaceFirst('.', '').toLowerCase(),
      sizeBytes: stat.size,
      mtimeMs: stat.modified.millisecondsSinceEpoch,
    );
    return _db.transaction(() async {
      final existing = await _tracks.byPath(path);
      if (existing == null) return _db.into(_db.tracks).insert(row);
      // A podcast episode streamed from the same address: its size and format are its own.
      if (existing.kind != kStreamKind) return existing.id;
      await (_db.update(
        _db.tracks,
      )..where((t) => t.id.equals(existing.id))).write(
        TracksCompanion(
          sizeBytes: row.sizeBytes,
          mtimeMs: row.mtimeMs,
          format: row.format,
          missing: const Value(false),
        ),
      );
      return existing.id;
    });
  }

  /// The shadow row (`kind = 2`) of [r], created with no cached file when it has none
  /// (a playlist saved from a page, D-524); [upsertStreamRow] fills the file fields
  /// once the track is cached. Returns the row id.
  Future<int> ensureStreamRow(YtResult r) => _db.transaction(() async {
    final existing = await _tracks.byPath(streamPathOf(r.indexKey));
    if (existing != null) return existing.id;
    return _db.into(_db.tracks).insert(
      _streamRow(r.indexKey, r, format: '', sizeBytes: 0, mtimeMs: 0),
    );
  });

  /// Returns how many rows changed.
  /// Unsaving a saved row leaves a `savedStream` tombstone (same transaction); saving clears it.
  Future<int> setSaved(String key, bool saved) => _db.transaction(() async {
    final was = (await streamRow(key))?.saved;
    final n = await (_db.update(_db.tracks)
          ..where((t) => t.path.equals(streamPathOf(key)) & t.kind.equals(kStreamKind)))
        .write(TracksCompanion(saved: Value(saved)));
    if (n > 0) {
      final tomb = SyncTombstoneRepository(_db);
      if (saved) {
        await tomb.clear(TombstoneKind.savedStream, key);
      } else if (was == true) {
        await tomb.record(TombstoneKind.savedStream, key);
      }
    }
    return n;
  });

  /// [setSaved]\(false) of many rows in one transaction; returns how many changed.
  Future<int> unsaveMany(List<String> keys) => _db.transaction(() async {
    var n = 0;
    for (final k in keys) {
      n += await setSaved(k, false);
    }
    return n;
  });

  /// Cache keys (`<source>:<id>`) of the saved streamed tracks: «already in the library» for the online rows.
  Stream<Set<String>> watchSavedStreamKeys() =>
      (_db.selectOnly(_db.tracks)
            ..addColumns([_db.tracks.path])
            ..where(_db.tracks.kind.equals(kStreamKind) & _db.tracks.saved.equals(true)))
          .watch()
          .map((rows) => {
                for (final r in rows) ?keyOfStreamPath(r.read(_db.tracks.path)!),
              });

  /// Saves the streamed track [r] to the library: its shadow row (created when missing)
  /// becomes `saved`, grouped with the other saved tracks of its album (never a local one).
  /// Returns its id, or null when the row at that path is not a shadow row (an episode).
  Future<int?> saveStream(YtResult r) async {
    final id = await _db.transaction(() => _saveStreamIn(r));
    if (id != null) _fetchCover(r);
    return id;
  }

  Future<int?> _saveStreamIn(YtResult r) async {
    final id = await ensureStreamRow(r);
    final row = (await _tracks.getById(id))!;
    if (row.kind != kStreamKind) {
      AppLog.w('saveStream: ${row.path} is not a shadow row (kind ${row.kind}), not saved');
      return null;
    }
    // A row made without album or artist (radio, related) takes them from [r], unless edited by hand.
    final fill = !row.userEdited;
    final album = fill && (row.album ?? '').isEmpty ? r.album : row.album;
    // The shadow row holds the joined credits ("A, B"): the album groups by the first one.
    final artist = !fill
        ? row.artist
        : r.artists.isNotEmpty
        ? r.artists.first
        : ((row.artist ?? '').isEmpty ? r.channel : row.artist);
    var key = streamAlbumKey(albumArtist: row.albumArtist, artist: artist, album: album);
    // A generic album would lump unrelated tracks together: keep the row's own key.
    // A hand-picked album key (edited row) is never overwritten.
    if (key.startsWith('stream|unknown|') || row.userEdited) key = row.albumKey;
    await (_db.update(_db.tracks)..where((t) => t.id.equals(id))).write(
      TracksCompanion(
        saved: const Value(true),
        album: Value(album),
        artist: Value(artist),
        albumKey: Value(key),
        // Kept once known: the page it came from may differ next time (a single, a radio).
        albumBrowseId: (r.albumId ?? '').isEmpty || row.albumBrowseId != null || row.userEdited
            ? const Value.absent()
            : Value(r.albumId),
        // A track listened to before enters the library now: it is a recent addition.
        addedAt: row.saved ? const Value.absent() : Value(nowMs()),
      ),
    );
    await SyncTombstoneRepository(_db).clear(TombstoneKind.savedStream, r.indexKey);
    await _covers.settleMovedCover(row, key);
    return id;
  }

  /// The one door for a streamed track that arrives from outside (LAN sync, offer, backup merge): nothing
  /// is written when a file of it is already here ([hasFile], by key) or when what the user deleted here
  /// (the `savedStream` tombstone, or `favoriteStream` when not [save]) is at least as recent as the
  /// arrival [at] (epoch ms; 0 = unknown, older than any deletion; a tie keeps the arrival). With [save] the row is
  /// saved and, if it was not before, dated [date] (default [at]); otherwise it is only created (the caller hearts it).
  /// Returns the row id, or null when nothing was written. Limit: a stream that arrives from outside has no
  /// thumbnail (`streamResultOf` sets none) and sync and backup merge use a repository without [coverFetch]:
  /// its cover comes from the enrichment; only a caller that has both gets one downloaded.
  Future<int?> ingestStream(
    YtResult r, {
    required int at,
    int? date,
    bool save = true,
    bool Function(String key)? hasFile,
  }) async {
    final id = await _db.transaction(() => _ingestIn(r, at: at, date: date, save: save, hasFile: hasFile));
    if (id != null && save) _fetchCover(r);
    return id;
  }

  Future<int?> _ingestIn(YtResult r, {required int at, int? date, required bool save, bool Function(String key)? hasFile}) async {
    final key = r.indexKey;
    if (hasFile?.call(key) ?? false) return null;
    final gone = await SyncTombstoneRepository(_db).deletedAt(
      save ? TombstoneKind.savedStream : TombstoneKind.favoriteStream,
      key,
    );
    if (gone != null && at < gone) return null;
    if (!save) {
      final id = await ensureStreamRow(r);
      return (await _tracks.getById(id))?.kind == kStreamKind ? id : null;
    }
    final wasSaved = (await streamRow(key))?.saved ?? false;
    final id = await _saveStreamIn(r);
    final when = date ?? at;
    if (id != null && !wasSaved && when > 0) {
      await (_db.update(_db.tracks)..where((t) => t.id.equals(id))).write(
        TracksCompanion(addedAt: Value(when)),
      );
    }
    return id;
  }

  TracksCompanion _streamRow(
    String key,
    YtResult r, {
    required String format,
    required int sizeBytes,
    required int mtimeMs,
  }) => TracksCompanion.insert(
    path: streamPathOf(key),
    title: r.title,
    // Own key per stream: never shares (or overwrites) a library album's cover.
    albumKey: 'stream|$key',
    format: format,
    sizeBytes: sizeBytes,
    mtimeMs: mtimeMs,
    addedAt: DateTime.now().millisecondsSinceEpoch,
    artist: Value(displayArtist(r)),
    album: Value(r.album),
    durationMs: Value(r.duration?.inMilliseconds ?? 0),
    kind: const Value(kStreamKind),
  );
}
