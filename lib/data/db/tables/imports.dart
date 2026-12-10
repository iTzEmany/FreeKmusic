import 'package:drift/drift.dart';

import 'library.dart';

/// One CSV import (Exportify) into a playlist. See `docs/storico/fasi/fase-12-import-csv.md`.
class PlaylistImports extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get playlistId =>
      integer().references(Playlists, #id, onDelete: KeyAction.cascade)();
  TextColumn get sourceName => text()();
  IntColumn get createdAt => integer()();

  /// 0 running · 1 paused · 2 finished · 3 cancelled.
  IntColumn get status => integer().withDefault(const Constant(0))();

  /// Where the rows came from: `exportify` · `tunemymusic` · `soundiiz` ·
  /// `lastfm` · `csv` · `m3u` · `xspf`.
  TextColumn get sourceKind =>
      text().withDefault(const Constant('exportify'))();

  /// Sub-folder of the download folder for this import (null = none).
  TextColumn get folderPath => text().nullable()();

  /// Prefix downloaded files with their position (`007 - Artist - Title`).
  BoolColumn get numberFiles => boolean().withDefault(const Constant(false))();

  /// Link what the library has and download nothing.
  BoolColumn get linkOnly => boolean().withDefault(const Constant(false))();

  /// Search everything first and wait for the user before downloading.
  BoolColumn get planFirst => boolean().withDefault(const Constant(false))();

  /// Look the album cover up after each download.
  BoolColumn get fetchCovers => boolean().withDefault(const Constant(false))();
}

/// One row of the CSV, in playlist order.
// v29 (F-305): without it, deleting a track scans the whole table for the ON DELETE SET NULL.
@TableIndex(name: 'playlist_import_items_track', columns: {#trackId})
class PlaylistImportItems extends Table {
  IntColumn get importId =>
      integer().references(PlaylistImports, #id, onDelete: KeyAction.cascade)();
  IntColumn get rowIndex => integer()();
  TextColumn get title => text()();

  /// Artists joined with `;` (the CSV separator, so never inside a name).
  TextColumn get artists => text()();
  TextColumn get album => text().nullable()();
  IntColumn get durationMs => integer().nullable()();
  TextColumn get isrc => text().nullable()();
  IntColumn get year => integer().nullable()();

  /// 0 to search · 1 queued · 2 downloaded · 3 linked (already in library)
  /// · 4 to review · 5 not found · 6 failed · 7 skipped by the user
  /// · 8 planned (chosen, waiting for «Download») · 9 removed from the source.
  IntColumn get status => integer().withDefault(const Constant(0))();
  TextColumn get videoId => text().nullable()();

  /// JSON list of the best candidates, kept while status is 4 (to review).
  TextColumn get candidates => text().nullable()();
  IntColumn get trackId => integer().nullable().references(
    Tracks,
    #id,
    onDelete: KeyAction.setNull,
  )();
  RealColumn get score => real().nullable()();

  /// Why a row is «not found» or «to review» (shown and exported).
  TextColumn get note => text().nullable()();

  /// Path or URL of a local M3U/XSPF entry.
  TextColumn get location => text().nullable()();

  @override
  Set<Column> get primaryKey => {importId, rowIndex};
}

