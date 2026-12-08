import 'package:drift/drift.dart' show Value;

import '../../core/app_log.dart';
import '../../core/import_row.dart';
import '../../core/online/yt_types.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/hidden_playlists.dart' show ytmAlbumSourceKind;
import '../../data/repositories/import_repository.dart';
import '../../data/repositories/playlist_repository.dart';
import 'import_events.dart';
import 'import_flags_store.dart';
import 'import_options.dart';

/// What happens to a row once its video is chosen: linked to a file the
/// library has, saved as a stream, or put in the download queue; and what a
/// finished download gets (CSV tags, place in the playlist, length check, cover).
class ImportDownloads {
  ImportDownloads({
    required this.imports,
    required this.playlists,
    required this.flags,
    required this.enqueue,
    required this.trackIdForPath,
    required this.pathForVideo,
    required this.applyTags,
    required this.setStep,
    required this.onLinked,
    this.saveNow,
    this.trackDurationMs,
    this.fetchCover,
    this.enrichLater,
  });

  final ImportRepository imports;
  final PlaylistRepository playlists;
  final ImportFlagsStore flags;
  final void Function(YtResult result, String tag) enqueue;
  final Future<int?> Function(String path) trackIdForPath;
  final Future<String?> Function(YtResult video) pathForVideo;
  final Future<void> Function(int trackId, ImportRow row) applyTags;

  /// Marks (or clears, with null) what the engine does on a row.
  final void Function(int importId, int rowIndex, ImportStepKind? kind) setStep;

  /// A row was linked to a track the library already had.
  final void Function(int importId) onLinked;
  final Future<int?> Function(YtResult r)? saveNow;
  final Future<int?> Function(int trackId)? trackDurationMs;
  final Future<void> Function(int trackId, ImportRow row)? fetchCover;
  final void Function(int trackId)? enrichLater;

  /// A row whose track is already in the library: linked and put in its place.
  Future<void> link(int importId, ImportRow row, int trackId) async {
    onLinked(importId);
    await imports.setItem(
      importId,
      row.index,
      status: ImportItemStatus.linked,
      trackId: Value(trackId),
    );
    final imp = await imports.get(importId);
    if (imp != null) {
      await playlists.placeImported(
        imp.playlistId,
        importId,
        row.index,
        trackId,
      );
    }
  }

  /// A streaming-mode import saved the row [trackId] instead of downloading: it gets what a
  /// finished download gets (CSV tags, place in the playlist, cover, enrichment).
  Future<void> _tagSaved(int importId, ImportRow row, int trackId) async {
    final imp = await imports.get(importId);
    try {
      await applyTags(
        trackId,
        imp?.sourceKind == ytmAlbumSourceKind ? row.withTrackNumber(row.index + 1) : row,
      );
    } on Object catch (e, st) {
      AppLog.w('import: could not apply CSV tags to saved track $trackId', e, st);
    }
    await link(importId, row, trackId);
    if (imp != null) await _coverFor(imp, row, trackId);
    enrichLater?.call(trackId);
  }

  Future<void> queue(
    ImportRow row,
    int importId,
    YtResult r, {
    double? score,
  }) async {
    final existing = await pathForVideo(r);
    if (existing != null) {
      final id = await trackIdForPath(existing);
      if (id != null) {
        await link(importId, row, id);
        return;
      }
    }
    // Without «scarica anche» the row is saved (streaming), with it the file is downloaded as always. A file
    // the index has but no row (scan pending) cannot be saved as a stream: the download path links it.
    final downloadToo = existing != null || await flags.wantsDownloadToo(importId);
    final saved = downloadToo ? null : await saveNow?.call(r);
    if (saved != null) {
      await _tagSaved(importId, row, saved);
      return;
    }
    if (!downloadToo && saveNow != null) {
      AppLog.w('import: ${r.indexKey} could not be saved in streaming mode, item failed');
      await imports.setItem(importId, row.index, status: ImportItemStatus.failed);
      return;
    }
    final imp = await imports.get(importId);
    final total = imp == null || !imp.numberFiles
        ? 0
        : await imports.maxRowIndexForPlaylist(imp.playlistId) + 1;
    await imports.setItem(
      importId,
      row.index,
      status: ImportItemStatus.queued,
      videoId: Value(r.id),
      candidates: const Value(null),
      score: Value(score),
    );
    enqueue(
      YtResult(
        id: r.id,
        title: r.title,
        channel: r.channel,
        duration: r.duration,
        thumbnailUrl: r.thumbnailUrl,
        artists: r.artists,
        album: r.album,
        source: r.source,
        webpageUrl: r.webpageUrl,
        downloadName: importDownloadName(
          row,
          number: imp?.numberFiles ?? false,
          total: total,
        ),
        subdir: imp?.folderPath,
      ),
      importTag(importId, row.index),
    );
  }

  /// A download of the import finished at [path]: tags, place, cover.
  Future<void> finish(
    PlaylistImport imp,
    PlaylistImportItem it,
    String? path,
  ) async {
    final trackId = path == null ? null : await trackIdForPath(path);
    if (trackId == null) {
      await imports.setItem(
        imp.id,
        it.rowIndex,
        status: ImportItemStatus.failed,
      );
      return;
    }
    setStep(imp.id, it.rowIndex, ImportStepKind.enriching);
    try {
      await _tagAndPlace(imp, it, trackId);
    } finally {
      setStep(imp.id, it.rowIndex, null);
    }
    enrichLater?.call(trackId);
  }

  /// The CSV tags, the place in the playlist, the length check and the cover.
  Future<void> _tagAndPlace(
    PlaylistImport imp,
    PlaylistImportItem it,
    int trackId,
  ) async {
    try {
      // The rows of an album import are in the album's order: that is the track number.
      await applyTags(
        trackId,
        imp.sourceKind == ytmAlbumSourceKind
            ? it.toRow().withTrackNumber(it.rowIndex + 1)
            : it.toRow(),
      );
    } on Object catch (e, st) {
      AppLog.w('import: could not apply CSV tags to track $trackId', e, st);
    }
    await playlists.placeImported(imp.playlistId, imp.id, it.rowIndex, trackId);
    // The file stays and the track stays in the playlist; a very different
    // length just asks the user to confirm it was the right version.
    final off = await _lengthIsOff(it, trackId);
    await imports.setItem(
      imp.id,
      it.rowIndex,
      status: off ? ImportItemStatus.review : ImportItemStatus.downloaded,
      trackId: Value(trackId),
      note: off ? const Value(ImportNote.lengthOff) : const Value.absent(),
    );
    await _coverFor(imp, it.toRow(), trackId);
  }

  Future<void> _coverFor(PlaylistImport imp, ImportRow row, int trackId) async {
    if (imp.fetchCovers && fetchCover != null && row.album != null) {
      try {
        await fetchCover!(trackId, row);
      } on Object catch (e, st) {
        // A missing cover must never fail the import.
        AppLog.w('import: cover lookup failed for "${row.title}"', e, st);
      }
    }
  }

  Future<bool> _lengthIsOff(PlaylistImportItem it, int trackId) async {
    final want = it.durationMs;
    final read = trackDurationMs;
    if (want == null || want <= 0 || read == null) return false;
    final got = await read(trackId);
    return got != null && got > 0 && (got - want).abs() > durationMismatchMs;
  }
}
