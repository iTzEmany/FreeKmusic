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
  File? translationCacheFile,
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
      // A kill between the two renames left the original only in the copy: it comes back before anything else.
      if (!dbFile.existsSync() && backup.existsSync()) {
        backup.renameSync(dbFile.path);
        for (final ext in ['-journal', '-wal', '-shm']) {
          final kept = File('${backup.path}$ext');
          if (kept.existsSync()) kept.renameSync('${dbFile.path}$ext');
        }
      }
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
      translationCacheFile: translationCacheFile,
    );
    _quietDelete(staging);
    AppLog.i('restore applied; the previous database is in ${backup.path}');
    return true;
  } on Object catch (e, st) {
    if (dbReplaced) {
      // The database is the restored one: keep the staging (settings, covers…) and try the rest at the next start.
      final tries = (int.tryParse(applied.existsSync() ? applied.readAsStringSync() : '') ?? 0) + 1;
      if (tries >= _maxFinishTries) {
        AppLog.e('restore: the last steps failed $tries times, giving up; the previous database stays in ${backup.path}', e, st);
        _quietDelete(staging);
        // This start must not age the copy: it is the only way back from a half restore.
        try {
          if (_startsFile(dbFile).existsSync()) _startsFile(dbFile).deleteSync();
        } on FileSystemException catch (e2, st2) {
          AppLog.w('start counter not reset', e2, st2);
        }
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

/// The steps after the database swap; each one runs once (its name goes to `finish-done` in the staging) and a
/// failed one is run again at the next start (F-308). What is stored with a wrong type counts as absent.
Future<void> _finishRestore({
  required SharedPreferences prefs,
  required Directory staging,
  required Directory coversDir,
  Directory? themeDir,
  File? dislikesFile,
  File? daylistFile,
  File? romanizationCacheFile,
  File? translationCacheFile,
}) async {
  final doneFile = File(p.join(staging.path, 'finish-done'));
  final done = <String>{if (doneFile.existsSync()) ...doneFile.readAsLinesSync()};
  Object? failure;
  StackTrace? failureTrace;
  // A failing step does not hold back the independent ones; the first error is thrown at the end (a retry runs only
  // what is not done). [after] names a step this one needs.
  Future<void> step(String name, FutureOr<void> Function() body, {String? after}) async {
    if (done.contains(name) || (after != null && !done.contains(after))) return;
    try {
      await body();
      done.add(name);
      doneFile.writeAsStringSync(done.join('\n'));
    } on Object catch (e, st) {
      failure ??= e;
      failureTrace ??= st;
      AppLog.w('restore: step $name failed', e, st);
    }
  }

  await step('prefs', () async {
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
    final raw = prefs.get(PrefKeys.offlinePlaylists);
    final marks = raw is List ? raw.whereType<String>().toList() : const <String>[];
    if (marks.any((e) => e.startsWith(PlaylistRef.smartPrefix))) {
      await prefs.setStringList(PrefKeys.offlinePlaylists, [
        for (final e in marks)
          if (!e.startsWith(PlaylistRef.smartPrefix)) e,
      ]);
    }
    // The per-track preferences that arrive are copied into the restored database at this start (F-306).
    await prefs.remove(idPrefsImportedKey);
  });

  await step('settings', () async {
    final settings = File(p.join(staging.path, 'settings.json'));
    if (!settings.existsSync()) return;
    final json = jsonDecode(settings.readAsStringSync());
    if (json is Map<String, dynamic>) await applySettingsJson(prefs, json); // anything else counts as absent
  }, after: 'prefs');
  // «Non mi piace» choices replace the current ones; a backup without the
  // file (older than fase 101) leaves them as they are, like downloads.json.
  await step('dislikes', () async {
    final dislikes = File(p.join(staging.path, _stagedDislikes));
    if (dislikesFile != null && dislikes.existsSync()) {
      dislikesFile.parent.createSync(recursive: true);
      await writeAtomic(dislikesFile, await dislikes.readAsBytes());
    }
  });
  // Both are keyed by track id, and ids are reassigned by the restored database.
  await step('id-caches', () {
    for (final f in [daylistFile, romanizationCacheFile, translationCacheFile]) {
      if (f == null || !f.existsSync()) continue;
      try {
        f.deleteSync();
      } on FileSystemException catch (e, st) {
        AppLog.w('${p.basename(f.path)} not removed', e, st);
      }
    }
  });
  await step('covers', () {
    final covers = Directory(p.join(staging.path, 'covers'));
    if (!covers.existsSync()) return;
    coversDir.createSync(recursive: true);
    for (final f in covers.listSync().whereType<File>()) {
      final target = File(p.join(coversDir.path, p.basename(f.path)));
      if (!target.existsSync()) f.copySync(target.path);
    }
  });
  if (themeDir != null) {
    await step('themes', () async {
      final themes = Directory(p.join(staging.path, 'theme'));
      if (themes.existsSync()) {
        themeDir.createSync(recursive: true);
        for (final f in themes.listSync().whereType<File>()) {
          final target = File(p.join(themeDir.path, p.basename(f.path)));
          if (!target.existsSync()) f.copySync(target.path);
        }
      }
      await _relinkThemeImages(prefs, themeDir);
    });
  }
  if (failure != null) Error.throwWithStackTrace(failure!, failureTrace!);
}

/// Counts of the starts since the restore, next to the copy.
File _startsFile(File dbFile) => File('${dbFile.path}.before-restore.starts');

/// How many successful starts the `*.before-restore` copy survives (F-316).
const kBeforeRestoreKeepStarts = 3;

/// Call once per successful start (the database opened; [staging] is the restore staging folder): the copy of the database a restore replaced is deleted at
/// the [kBeforeRestoreKeepStarts]th (it is also listed, with a delete button, in Memoria). Returns true if deleted.
bool countStartForBeforeRestore(File dbFile, {Directory? staging}) {
  // A restore waiting for its last steps: the copy is the way back, it does not age yet.
  if (staging != null && File(p.join(staging.path, _dbAppliedMarker)).existsSync()) return false;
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
