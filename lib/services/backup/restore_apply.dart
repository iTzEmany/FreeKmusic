part of 'restore_service.dart';

// The apply side of a full restore (start-up, before the database opens) and the life of the pre-restore copy.

/// Written in the staging just before the staged database takes the place of the current one: from then on the
/// restore is «half done» and a failed later step is retried at the next start (F-308). It holds the failed tries.
const _dbAppliedMarker = 'db-applied';
const _maxFinishTries = 3;

/// Keys of [kMergeSkippedKeys] that are timers of this device's own sessions, not ids of the replaced database.
const _deviceTimerKeys = {PrefKeys.jamLatencyMs, PrefKeys.releasesLastRunAt, PrefKeys.exportifyLastSyncAt};

/// Everything «Sostituisci» removes before the backup's settings arrive: ids of the replaced database (F-307).
final _idBoundKeys = {...kMergeSkippedKeys.difference(_deviceTimerKeys), ...kIdKeyedKeys};

/// The device caches (v28) describe other devices at the time of the backup: emptied in the staged copy so that
/// the restored library does not claim what they no longer hold (F-314). A copy that is no database is left to the
/// check at apply time.
void _emptyDeviceCaches(File stagedDb) {
  try {
    final raw = sqlite.sqlite3.open(stagedDb.path);
    try {
      for (final t in ['device_tracks', 'device_inventories']) {
        final has = raw.select("SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?", [t]);
        if (has.isNotEmpty) raw.execute('DELETE FROM $t');
      }
    } finally {
      raw.close();
    }
  } on Object catch (e, st) {
    AppLog.w('device caches of the staged database not emptied', e, st);
  }
}

/// Run at start-up **before** the database is opened. If a staged restore is
/// waiting: the current database is renamed `*.before-restore` (kept for a few
/// starts, see [countStartForBeforeRestore]), the staged one takes its place, settings are applied and covers
/// are merged (existing files win). Any error before the swap leaves the original database
/// where it was. An error after it keeps the staging and the remaining steps run again at the next
/// start (at most [_maxFinishTries] times). Returns true if a restore was applied.
Future<bool> applyPendingRestore({
  required File dbFile,
  required Directory staging,
  required SharedPreferences prefs,
  required Directory coversDir,
  required int schemaVersion,
  Directory? themeDir,
  File? dislikesFile,
  File? daylistFile,
  File? romanizationCacheFile,
}) async {
  final stagedDb = File(p.join(staging.path, _stagedDb));
  final applied = File(p.join(staging.path, _dbAppliedMarker));
  final swapped = applied.existsSync() && !stagedDb.existsSync();
  if (!File(p.join(staging.path, _readyMarker)).existsSync() || (!stagedDb.existsSync() && !swapped)) {
    if (staging.existsSync()) _quietDelete(staging); // half-extracted leftovers
    return false;
  }
  final backup = File('${dbFile.path}.before-restore');
  var movedOriginal = false;
  var dbReplaced = swapped;
  try {
    if (!swapped) {
      await _checkStagedDatabase(stagedDb, schemaVersion);
      if (backup.existsSync()) backup.deleteSync();
      if (_startsFile(dbFile).existsSync()) _startsFile(dbFile).deleteSync();
      if (dbFile.existsSync()) {
        dbFile.renameSync(backup.path);
        movedOriginal = true;
      }
      // A hot -journal left by a killed process would be replayed onto the restored
      // database by SQLite: it travels with the old one instead.
      for (final ext in ['-journal', '-wal', '-shm']) {
        final side = File('${dbFile.path}$ext');
        final kept = File('${backup.path}$ext');
        // Also when there is nothing to move: a stale one must not come back with a rollback.
        if (kept.existsSync()) kept.deleteSync();
        if (!side.existsSync()) continue;
        side.renameSync(kept.path);
      }
      applied.writeAsStringSync('0');
      stagedDb.renameSync(dbFile.path);
      dbReplaced = true;
    }
    await _finishRestore(
      prefs: prefs,
      staging: staging,
      coversDir: coversDir,
      themeDir: themeDir,
      dislikesFile: dislikesFile,
      daylistFile: daylistFile,
      romanizationCacheFile: romanizationCacheFile,
    );
    _quietDelete(staging);
    AppLog.i('restore applied; the previous database is in ${backup.path}');
    return true;
  } on Object catch (e, st) {
    if (dbReplaced) {
      // The database is the restored one: keep the staging (settings, covers…) and try the rest at the next start.
      final tries = (int.tryParse(applied.existsSync() ? applied.readAsStringSync() : '') ?? 0) + 1;
      if (tries >= _maxFinishTries) {
        AppLog.e('restore: the last steps failed $tries times, giving up', e, st);
        _quietDelete(staging);
      } else {
        AppLog.w('restore applied partially: database restored, a later step failed (try $tries); retrying at the next start', e, st);
        try {
          applied.writeAsStringSync('$tries');
        } on Object catch (e2, st2) {
          AppLog.w('restore try counter not saved', e2, st2);
        }
      }
      return false;
    }
    AppLog.e('restore failed, keeping the current database', e, st);
    try {
      if (movedOriginal && !dbFile.existsSync() && backup.existsSync()) {
        backup.renameSync(dbFile.path);
        for (final ext in ['-journal', '-wal', '-shm']) {
          final kept = File('${backup.path}$ext');
          if (kept.existsSync()) kept.renameSync('${dbFile.path}$ext');
        }
      }
    } on Object catch (e2, st2) {
      AppLog.e('rollback failed, the original database is in ${backup.path}', e2, st2);
    }
    _quietDelete(staging);
    return false;
  }
}

/// The steps after the database swap; each one can be run again (F-308).
Future<void> _finishRestore({
  required SharedPreferences prefs,
  required Directory staging,
  required Directory coversDir,
  Directory? themeDir,
  File? dislikesFile,
  File? daylistFile,
  File? romanizationCacheFile,
}) async {
  // A restore is not an update: no «Aggiornata alla X» page for it.
  await prefs.setString(lastSeenVersionKey, kAppVersion);
  // The restored rows may be older: the recognition pass must run again.
  await prefs.remove(recogPassAfterKey);
  await prefs.remove(recogPassDoneKey);
  // Same for the genre re-read: the restored database may lack track_genres rows.
  await prefs.remove(genreRereadAfterKey);
  await prefs.remove(genreRereadDoneKey);
  // Ids of the replaced database (playlists, tracks, the saved queue and session, the Jam aside): an older backup
  // without the key must not leave them on unrelated restored rows (D-424, D-472, F-306, F-307). One in the
  // backup comes back with the settings below.
  for (final k in _idBoundKeys) {
    await prefs.remove(k);
  }
  final marks = prefs.getStringList(PrefKeys.offlinePlaylists);
  if (marks != null && marks.any((e) => e.startsWith(PlaylistRef.smartPrefix))) {
    await prefs.setStringList(PrefKeys.offlinePlaylists, [
      for (final e in marks)
        if (!e.startsWith(PlaylistRef.smartPrefix)) e,
    ]);
  }
  // The per-track preferences that arrive are copied into the restored database at this start (F-306).
  await prefs.remove(idPrefsImportedKey);

  final settings = File(p.join(staging.path, 'settings.json'));
  if (settings.existsSync()) {
    await applySettingsJson(prefs, jsonDecode(settings.readAsStringSync()) as Map<String, dynamic>);
  }
  // «Non mi piace» choices replace the current ones; a backup without the
  // file (older than fase 101) leaves them as they are, like downloads.json.
  final dislikes = File(p.join(staging.path, _stagedDislikes));
  if (dislikesFile != null && dislikes.existsSync()) {
    dislikesFile.parent.createSync(recursive: true);
    final tmp = dislikes.copySync('${dislikesFile.path}.tmp');
    tmp.renameSync(dislikesFile.path);
  }
  // It holds ids of the replaced database's tracks (a wrong list otherwise).
  if (daylistFile != null && daylistFile.existsSync()) {
    try {
      daylistFile.deleteSync();
    } on FileSystemException catch (e, st) {
      AppLog.w('daylist file not removed', e, st);
    }
  }
  // Keyed by track id, and ids are reassigned by the restored database.
  if (romanizationCacheFile != null && romanizationCacheFile.existsSync()) {
    try {
      romanizationCacheFile.deleteSync();
    } on FileSystemException catch (e, st) {
      AppLog.w('romanization cache not removed', e, st);
    }
  }
  final covers = Directory(p.join(staging.path, 'covers'));
  if (covers.existsSync()) {
    coversDir.createSync(recursive: true);
    for (final f in covers.listSync().whereType<File>()) {
      final target = File(p.join(coversDir.path, p.basename(f.path)));
      if (!target.existsSync()) f.copySync(target.path);
    }
  }
  final themes = Directory(p.join(staging.path, 'theme'));
  if (themeDir != null) {
    if (themes.existsSync()) {
      themeDir.createSync(recursive: true);
      for (final f in themes.listSync().whereType<File>()) {
        final target = File(p.join(themeDir.path, p.basename(f.path)));
        if (!target.existsSync()) f.copySync(target.path);
      }
    }
    await _relinkThemeImages(prefs, themeDir);
  }
}

/// Counts of the starts since the restore, next to the copy.
File _startsFile(File dbFile) => File('${dbFile.path}.before-restore.starts');

/// How many successful starts the `*.before-restore` copy survives (F-316).
const kBeforeRestoreKeepStarts = 3;

/// Call once per successful start (the database opened): the copy of the database a restore replaced is deleted at
/// the [kBeforeRestoreKeepStarts]th (it is also listed, with a delete button, in Memoria). Returns true if deleted.
bool countStartForBeforeRestore(File dbFile) {
  final backup = File('${dbFile.path}.before-restore');
  final starts = _startsFile(dbFile);
  try {
    if (!backup.existsSync()) {
      if (starts.existsSync()) starts.deleteSync();
      return false;
    }
    final n = (int.tryParse(starts.existsSync() ? starts.readAsStringSync() : '') ?? 0) + 1;
    if (n < kBeforeRestoreKeepStarts) {
      starts.writeAsStringSync('$n');
      return false;
    }
    deleteBeforeRestoreCopy(dbFile);
    return true;
  } on FileSystemException catch (e, st) {
    AppLog.w('before-restore copy not aged', e, st);
    return false;
  }
}

/// Deletes the `*.before-restore` copy, its side files and its start counter.
void deleteBeforeRestoreCopy(File dbFile) {
  final base = '${dbFile.path}.before-restore';
  for (final path in [base, '$base-journal', '$base-wal', '$base-shm', _startsFile(dbFile).path]) {
    final f = File(path);
    if (f.existsSync()) f.deleteSync();
  }
}
