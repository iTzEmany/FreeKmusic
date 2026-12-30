import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path/path.dart' as p;

import '../../core/clock.dart';
import '../../core/paths.dart';
import '../../core/uuid.dart';
import 'genre_triggers.dart';
import 'tables.dart';
import 'traits_triggers.dart';
import 'package:codecore/data/db/chunked.dart';

part 'app_database.g.dart';

/// Bump with every migration step below.
const kSchemaVersion = 34;

/// A tombstone older than this is dropped: longer than the time between two manual syncs of own devices.
const kTombstoneKeep = Duration(days: 180);

/// The database file was written by a newer app (schema [found] > [supported]). The app refuses to open it
/// and nothing is written to the file (D-892).
class NewerSchemaException implements Exception {
  const NewerSchemaException(this.found, this.supported);
  final int found;
  final int supported;

  @override
  String toString() => 'NewerSchemaException: database schema $found, this app knows up to $supported';
}

@DriftDatabase(
  tables: [
    Tracks,
    Folders,
    Playlists,
    PlaylistTracks,
    PlaylistImports,
    PlaylistImportItems,
    Plays,
    SmartPlaylists,
    Podcasts,
    PodcastEpisodes,
    ArtistInfos,
    RadioStations,
    FollowedArtists,
    ArtistReleases,
    ArtistLookups,
    TrackCredits,
    TrackEnrich,
    ActivityLogRows,
    TrackGenres,
    ArtistCountries,
    ArtistAliases,
    ArtistNotSame,
    FavoriteCollections,
    SyncTombstones,
    OfflineFiles,
    DeviceInventories,
    DeviceTracks,
    TrackUserMarks,
    NotDuplicatePairs,
    GenrePicks,
    GenreLabels,
    GenreRules,
    TrackTraitsTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Set when opening met a database of a newer app: every query then fails. Kept here because in the
  /// background-isolate connection of [AppDatabase.production] the exception reaches the caller wrapped.
  NewerSchemaException? newerSchema;

  /// The v29 step ran at this open (first upgrade, or again after a 1.9.0 put the version back): the per-track
  /// preferences may hold what the 1.9.0 wrote, so `LegacyIdPrefsImport` copies them again (§ 2.4).
  bool v29StepRan = false;

  AppDatabase.production() : super(driftDatabase(
      name: 'codecore',
      native: DriftNativeOptions(databaseDirectory: databaseDir),
    ));

  /// Drops the tombstones older than [kTombstoneKeep] (at start-up); returns how many.
  /// A tombstone with `deleted_at <= 0` is left alone (not a real date), and so are the marks of the history
  /// ([kLocalTombstoneKinds]): without them the listens would come back.
  Future<int> pruneSyncTombstones() => (delete(syncTombstones)
        ..where((t) =>
            t.kind.isNotIn(kLocalTombstoneKinds) &
            t.deletedAt.isSmallerThanValue(nowMs() - kTombstoneKeep.inMilliseconds) &
            t.deletedAt.isBiggerThanValue(0)))
      .go();

  @override
  int get schemaVersion => kSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createGenreTriggers();
      await _createTraitsTriggers();
    },
    onUpgrade: (m, from, to) async {
      // D-892: no step runs and nothing is written (user_version included); drift keeps the error.
      if (from > to) throw newerSchema = NewerSchemaException(from, to);
      // One transaction (F-309): a failure or a kill leaves the old schema and data as they were.
      await transaction(() async {
      if (from < 2) await m.addColumn(playlists, playlists.coverKey);
      if (from < 3) await m.addColumn(tracks, tracks.replayGainDb);
      if (from < 4) {
        // Created from the current definition, v5 columns included.
        await m.createTable(playlistImports);
        await m.createTable(playlistImportItems);
      } else if (from < 5) {
        await m.addColumn(playlistImports, playlistImports.sourceKind);
        await m.addColumn(playlistImports, playlistImports.folderPath);
        await m.addColumn(playlistImports, playlistImports.numberFiles);
        await m.addColumn(playlistImports, playlistImports.linkOnly);
        await m.addColumn(playlistImports, playlistImports.planFirst);
        await m.addColumn(playlistImports, playlistImports.fetchCovers);
        await m.addColumn(playlistImportItems, playlistImportItems.note);
        await m.addColumn(playlistImportItems, playlistImportItems.location);
      }
      if (from < 6) await m.addColumn(tracks, tracks.resumePositionMs);
      if (from < 7) {
        // History and smart playlists: new tables, nothing
        // existing is touched.
        await m.createTable(plays);
        await m.createIndex(playsTrack);
        await m.createIndex(playsAt);
        await m.createTable(smartPlaylists);
      }
      if (from < 8) await m.addColumn(tracks, tracks.ignored);
      if (from < 9) {
        // Podcasts: one column on tracks, two new tables; nothing existing
        // is touched and every existing track stays music (kind 0).
        await m.addColumn(tracks, tracks.kind);
        await m.createIndex(tracksKind);
        await m.createTable(podcasts);
        await m.createTable(podcastEpisodes);
        await m.createIndex(podcastEpisodesPodcast);
      }
      if (from < 10) {
        // Playlists get an identity that survives a sync, and a change
        // time (the creation time until the first change).
        await m.addColumn(playlists, playlists.uuid);
        await m.addColumn(playlists, playlists.updatedAt);
        await customStatement('UPDATE playlists SET updated_at = created_at');
        for (final row in await customSelect(
          'SELECT id FROM playlists',
        ).get()) {
          await customStatement('UPDATE playlists SET uuid = ? WHERE id = ?', [
            newUuid(),
            row.read<int>('id'),
          ]);
        }
        await m.createIndex(playlistsUuid);
      }
      if (from < 11) await m.createTable(artistInfos);
      if (from < 12) await m.createTable(radioStations);
      if (from < 13) {
        await m.createTable(followedArtists);
        await m.createTable(artistReleases);
        await m.createTable(artistLookups);
      }
      if (from < 14) {
        await m.addColumn(tracks, tracks.isrc);
        await m.createIndex(tracksIsrc);
        // Absent in a table just created from the current definition (from < 4).
        final itemCols = await customSelect(
          'PRAGMA table_info(playlist_import_items)',
        ).get();
        final names = itemCols.map((c) => c.read<String>('name')).toSet();
        if (names.isNotEmpty) {
          if (!names.contains('year')) {
            await m.addColumn(playlistImportItems, playlistImportItems.year);
          }
          // Temporary index: the correlated lookup below is by track_id.
          await customStatement(
            'CREATE INDEX IF NOT EXISTS tmp_items_track ON playlist_import_items (track_id)',
          );
          // The latest import row linked to a track wins.
          await customStatement(
            'UPDATE tracks SET isrc = (SELECT i.isrc FROM playlist_import_items i '
            'JOIN playlist_imports m ON m.id = i.import_id '
            "WHERE i.track_id = tracks.id AND i.isrc IS NOT NULL AND i.isrc <> '' "
            'ORDER BY m.created_at DESC, m.id DESC, i.row_index DESC LIMIT 1) '
            "WHERE (isrc IS NULL OR isrc = '') AND id IN (SELECT track_id "
            "FROM playlist_import_items WHERE isrc IS NOT NULL AND isrc <> '')",
          );
          await customStatement('DROP INDEX IF EXISTS tmp_items_track');
        }
      }
      if (from < 15) {
        await m.addColumn(tracks, tracks.coverSource);
        await m.createTable(trackCredits);
        await m.createIndex(trackCreditsNameKey);
        await m.createTable(trackEnrich);
        await m.createTable(activityLogRows);
        await m.createIndex(activityLogAt);
        // Old test fixtures have a bare tracks table.
        final cols = await customSelect('PRAGMA table_info(tracks)').get();
        final names = cols.map((c) => c.read<String>('name')).toSet();
        if (names.containsAll([
          'enrich_status',
          'user_edited',
          'lyrics_plain',
          'lyrics_synced',
        ])) {
          // "Not found" (status 2) becomes a dated mark (D-103).
          const noLyrics =
              "COALESCE(lyrics_plain, '') = '' AND COALESCE(lyrics_synced, '') = ''";
          final now = nowMs();
          await customStatement(
            'INSERT INTO track_enrich (track_id, meta_none_at, lyrics_none_at) '
            'SELECT id, ?, CASE WHEN $noLyrics THEN ? END '
            'FROM tracks WHERE enrich_status = 2',
            [now, now],
          );
          // Hand-edited lyrics are never overwritten by enrichment (D-121).
          await customStatement(
            'INSERT INTO track_enrich (track_id, lyrics_by_user) '
            'SELECT id, 1 FROM tracks WHERE user_edited = 1 AND NOT ($noLyrics) '
            'ON CONFLICT(track_id) DO UPDATE SET lyrics_by_user = 1',
          );
        }
      }
      if (from < 16) {
        await m.createTable(trackGenres);
        await customStatement(
          'CREATE INDEX IF NOT EXISTS track_genres_genre ON track_genres (genre)',
        );
        await m.createTable(artistCountries);
      }
      if (from < 17) {
        await m.createTable(artistAliases);
        await m.createTable(artistNotSame);
      }
      if (from < 18) {
        // Existing podcasts keep source 0 (RSS) through the column default.
        // A table made by the step for < 9 above already has them (created from today's definition).
        final cols = {
          for (final c in await customSelect(
            "PRAGMA table_info('podcasts')",
          ).get())
            c.read<String>('name'),
        };
        if (cols.isNotEmpty && !cols.contains('source')) {
          await m.addColumn(podcasts, podcasts.source);
          await m.addColumn(podcasts, podcasts.sourceId);
        }
      }
      if (from < 19) {
        // Existing podcasts stay followed (column default); a table just created above already has it.
        final cols = {
          for (final c in await customSelect(
            "PRAGMA table_info('podcasts')",
          ).get())
            c.read<String>('name'),
        };
        if (cols.isNotEmpty && !cols.contains('followed')) {
          await m.addColumn(podcasts, podcasts.followed);
        }
      }
      if (from < 20) {
        // Existing shadow rows stay hidden (default false); old test fixtures have a bare tracks table.
        final cols = {
          for (final c in await customSelect('PRAGMA table_info(tracks)').get())
            c.read<String>('name'),
        };
        if (cols.isNotEmpty && !cols.contains('saved')) {
          await m.addColumn(tracks, tracks.saved);
        }
      }
      if (from < 21) {
        // createTable (v15) already uses the current definition, so older databases have the column.
        final cols = {
          for (final c in await customSelect('PRAGMA table_info(track_enrich)').get())
            c.read<String>('name'),
        };
        if (cols.isNotEmpty && !cols.contains('instrumental')) {
          await m.addColumn(trackEnrich, trackEnrich.instrumental);
        }
      }
      if (from < 22) {
        // Nullable, no backfill: not a single row changes. Old test fixtures have a bare tracks table.
        final cols = {
          for (final c in await customSelect('PRAGMA table_info(tracks)').get())
            c.read<String>('name'),
        };
        if (cols.isNotEmpty && !cols.contains('album_browse_id')) {
          await m.addColumn(tracks, tracks.albumBrowseId);
        }
      }
      if (from < 23) await m.createTable(favoriteCollections);
      if (from < 24) {
        await m.createTable(syncTombstones);
        // Nullable, no backfill (D-708). Old fixtures have no tracks table; a table made by an older step is already current.
        final cols = {
          for (final c in await customSelect('PRAGMA table_info(tracks)').get())
            c.read<String>('name'),
        };
        if (cols.isNotEmpty && !cols.contains('favorited_at')) {
          await m.addColumn(tracks, tracks.favoritedAt);
        }
      }
      if (from < 25) {
        // Nullable, no backfill (D-713); same guard as v24.
        final cols = {
          for (final c in await customSelect('PRAGMA table_info(tracks)').get())
            c.read<String>('name'),
        };
        if (cols.isNotEmpty && !cols.contains('video_id')) {
          await m.addColumn(tracks, tracks.videoId);
        }
      }
      if (from < 26) {
        // Nullable, filled by the next feed refresh; same guard as v24.
        final cols = {
          for (final c in await customSelect('PRAGMA table_info(podcast_episodes)').get())
            c.read<String>('name'),
        };
        if (cols.isNotEmpty && !cols.contains('link')) {
          await m.addColumn(podcastEpisodes, podcastEpisodes.link);
        }
      }
      // Additive and empty (D-802); createTable is IF NOT EXISTS, so a table from a newer fixture is fine.
      if (from < 27) await m.createTable(offlineFiles);
      // Additive and empty (D-796): the inventories of my other devices, filled at the next sync.
      if (from < 28) {
        await m.createTable(deviceInventories);
        await m.createTable(deviceTracks);
        // IF NOT EXISTS: a database copied from a newer fixture may have it; without it the FK cascade from tracks scans the table.
        await customStatement('CREATE INDEX IF NOT EXISTS device_tracks_track ON device_tracks (track_id)');
      }
      // Repeatable (a 1.9.0 puts user_version back to 28 and leaves the rest): every change checks first.
      if (from < 29) await _stepV29(m);
      // Additive (D-1047), repeatable: the column is checked first (a 1.9.0 may put user_version back).
      if (from < 30) {
        final cols = await _columns('tracks');
        if (cols.isNotEmpty && !cols.contains('exclude_from_stats')) await m.addColumn(tracks, tracks.excludeFromStats);
        if (cols.isNotEmpty && !cols.contains('exclude_from_stats_at')) await m.addColumn(tracks, tracks.excludeFromStatsAt);
      }
      // Additive (D-1062), repeatable: each column is checked first.
      if (from < 31) {
        final cols = await _columns('tracks');
        if (cols.isNotEmpty && !cols.contains('trim_start_ms')) await m.addColumn(tracks, tracks.trimStartMs);
        if (cols.isNotEmpty && !cols.contains('trim_end_ms')) await m.addColumn(tracks, tracks.trimEndMs);
        if (cols.isNotEmpty && !cols.contains('trim_updated_at')) await m.addColumn(tracks, tracks.trimUpdatedAt);
      }
      // The labels are gone (F-1871): only these two tables are dropped, the links first (they reference the names).
      // IF EXISTS: a database from before v7 never had them, and the step is repeatable.
      if (from < 32) {
        await customStatement('DROP TABLE IF EXISTS track_tags');
        await customStatement('DROP TABLE IF EXISTS user_tags');
      }
      // Additive and empty (phase 273): the genres are computed after the start. Repeatable.
      if (from < 33) {
        await m.createTable(genrePicks);
        await m.createTable(genreLabels);
        await m.createTable(genreRules);
        await customStatement('CREATE INDEX IF NOT EXISTS genre_picks_shown ON genre_picks (shown_genre, shown_style)');
        await customStatement('CREATE INDEX IF NOT EXISTS genre_picks_artist ON genre_picks (artist_key)');
        await customStatement('CREATE INDEX IF NOT EXISTS genre_picks_version ON genre_picks (table_version)');
        await _createGenreTriggers();
      }
      // Additive and empty (phase 281): rows are made by the measure and the language refresh. Repeatable.
      if (from < 34) {
        await m.createTable(trackTraitsTable);
        await _createTraitsTriggers();
      }
      // In the same transaction, so a migrated schema is never left with the old version (drift sets it again later).
      await customStatement('PRAGMA user_version = $to');
      });
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // A v29 database from a build before F-306 (dev and test installs of phase 188) lacks part of the step:
      // one query checks every v29 artifact, and a missing one runs the repeatable step again.
      if (!details.wasCreated && !v29StepRan && !await _hasV29Schema()) {
        await transaction(() => _stepV29(createMigrator()));
      }
    },
  );

  /// Skipped on the partial schemas of old test fixtures.
  Future<void> _createGenreTriggers() async {
    final cols = await _columns('tracks');
    if (!cols.containsAll(['genre', 'artist', 'album', 'album_key', 'user_edited'])) return;
    if ((await _columns('track_genres')).isEmpty) return;
    for (final sql in kGenreTriggers) {
      await customStatement(sql);
    }
  }

  /// Skipped on the partial schemas of old test fixtures, like [_createGenreTriggers].
  Future<void> _createTraitsTriggers() async {
    if (!(await _columns('tracks')).containsAll(['lyrics_plain', 'lyrics_synced'])) return;
    for (final sql in kTraitsTriggers) {
      await customStatement(sql);
    }
  }

  Future<bool> _hasV29Schema() async {
    final r = await customSelect(
      "SELECT (SELECT COUNT(*) FROM sqlite_master WHERE name IN ('track_user_marks', 'not_duplicate_pairs', "
      "'not_duplicate_pairs_b', 'playlist_import_items_track', 'podcast_episodes_track')) "
      "+ (SELECT COUNT(*) FROM pragma_table_info('tracks') WHERE name = 'hidden_by_folder') "
      "+ (SELECT COUNT(*) FROM pragma_table_info('plays') WHERE name = 'context_uuid') AS n",
    ).getSingle();
    return r.read<int>('n') == 7;
  }

  Future<Set<String>> _columns(String table) async => {
    for (final c in await customSelect("PRAGMA table_info('$table')").get()) c.read<String>('name'),
  };

  /// v29: two FK indexes (F-305), `tracks.hidden_by_folder` (F-304), `plays.context_uuid` (F-313), then the
  /// orphan rows. A table missing here (old test fixtures) is skipped: a later createTable makes it current.
  Future<void> _stepV29(Migrator m) async {
    final trackCols = await _columns('tracks');
    if (trackCols.isNotEmpty && !trackCols.contains('hidden_by_folder')) {
      await m.addColumn(tracks, tracks.hiddenByFolder);
    }
    final playCols = await _columns('plays');
    if (playCols.isNotEmpty && !playCols.contains('context_uuid')) {
      await m.addColumn(plays, plays.contextUuid);
    }
    for (final table in ['playlist_import_items', 'podcast_episodes']) {
      if ((await _columns(table)).contains('track_id')) {
        await customStatement('CREATE INDEX IF NOT EXISTS ${table}_track ON $table (track_id)');
      }
    }
    if (trackCols.containsAll(['kind', 'folder_id']) && (await _columns('folders')).isNotEmpty) {
      // Hidden on v29, re-added and scanned by 1.9.0 (which does not know the flag): the row is back in its folder.
      await customStatement(
        'UPDATE tracks SET hidden_by_folder = 0 WHERE hidden_by_folder = 1 AND folder_id IN (SELECT id FROM folders)',
      );
      await adoptOrHideOrphanTracks();
    }
    // F-306: both IF NOT EXISTS (createTable is), so a rerun after a 1.9.0 keeps the rows.
    await m.createTable(trackUserMarks);
    await m.createTable(notDuplicatePairs);
    await customStatement('CREATE INDEX IF NOT EXISTS not_duplicate_pairs_b ON not_duplicate_pairs (track_b)');
    v29StepRan = true;
  }

  /// A music row with no folder, or with the id of a removed one (1.9.0 «Rimuovi cartella» left those), goes to
  /// the longest registered folder holding its path (whole segments: /music/a does not hold /music/ab).
  /// With none it is hidden like a removed folder's track (D-882). Repeatable; no row is deleted.
  /// [removedFolderId] limits it to the rows of a folder just deleted («Rimuovi cartella», nested folders).
  Future<void> adoptOrHideOrphanTracks({int? removedFolderId, bool hide = true}) async {
    final folders = [
      for (final r in await customSelect('SELECT id, path FROM folders').get())
        (id: r.read<int>('id'), path: r.read<String>('path')),
    ]..sort((a, b) => b.path.length.compareTo(a.path.length));
    final orphans = await customSelect(
      // kind 0 = kMusicKind (not imported: track_kinds.dart imports this file).
      'SELECT id, path FROM tracks WHERE kind = 0 AND '
      '${removedFolderId == null ? '(folder_id IS NULL OR folder_id NOT IN (SELECT id FROM folders))' : 'folder_id = ?'}',
      variables: [if (removedFolderId != null) Variable<int>(removedFolderId)],
    ).get();
    final byFolder = <int, List<int>>{};
    final hidden = <int>[];
    for (final r in orphans) {
      final path = r.read<String>('path');
      final home = folders.where((f) => p.isWithin(f.path, path)).firstOrNull;
      (home == null ? hidden : byFolder.putIfAbsent(home.id, () => [])).add(r.read<int>('id'));
    }
    Future<void> update(String set, List<int> ids, [List<int> args = const []]) async {
      for (final chunk in chunked(ids)) {
        // customUpdate, not customStatement: open library views must see the change.
        await customUpdate(
          'UPDATE tracks SET $set WHERE id IN (${List.filled(chunk.length, '?').join(',')})',
          variables: [for (final v in [...args, ...chunk]) Variable<int>(v)],
          updates: {tracks},
        );
      }
    }

    for (final MapEntry(key: folderId, value: ids) in byFolder.entries) {
      await update('folder_id = ?, hidden_by_folder = 0', ids, [folderId]);
    }
    // [hide] false (a folder just added): a row outside every folder is left as it is, not hidden.
    if (hide) await update('folder_id = NULL, hidden_by_folder = 1, missing = 1', hidden);
  }
}
