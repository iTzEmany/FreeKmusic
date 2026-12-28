import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_info.dart' show kAppVersion;
import '../../core/app_log.dart';
import '../../data/backup/backup_db_reader.dart';
import '../../data/db/app_database.dart';
import '../../data/playlist_ref.dart';
import '../../data/repositories/backup_merge.dart';
import '../../data/repositories/backup_merge_helpers.dart';
import '../../data/repositories/backup_merge_tables.dart';
import '../../data/repositories/playlist_sync_repository.dart';
import '../../data/settings/list_sorts.dart';
import '../../data/settings/legacy_id_prefs_import.dart' show idPrefsImportedKey;
import '../../data/settings/pref_keys.dart';
import '../../core/theme/custom_theme.dart';
import '../shuffle_plus/dislike_store.dart';
import '../../data/backup/user_data.dart';
import '../../data/settings/settings_store.dart'
    show
        genreRereadAfterKey,
        genreRereadDoneKey,
        lastSeenVersionKey,
        recogPassAfterKey,
        recogPassDoneKey;
import 'backup_service.dart';
import '../../core/files/atomic_file.dart';

part 'restore_apply.dart';

/// Why a backup was refused: the UI shows a different message for each.
enum RestoreReason {
  /// Not a FreeKmusic backup (or unreadable): «non è un backup».
  notBackup,

  /// Made by a newer app than this one: «aggiorna l'app».
  newerApp,
}

class RestoreException implements Exception {
  const RestoreException(this.message, {this.reason = RestoreReason.notBackup});

  final String message;
  final RestoreReason reason;

  @override
  String toString() => 'RestoreException($message)';
}

/// What a backup file says about itself.
class RestorePlan {
  const RestorePlan({
    required this.createdAt,
    required this.appVersion,
    required this.platform,
    required this.schemaVersion,
    required this.trackCount,
    required this.playlistCount,
    required this.sameDevice,
  });

  final int createdAt, schemaVersion, trackCount, playlistCount;
  final String appVersion, platform;

  /// Same `deviceId`, or every folder of the backup exists here: «Sostituisci
  /// tutto» is offered only then.
  final bool sameDevice;
}

const _stagedDb = 'codecore.sqlite';
const _stagedDislikes = 'dislikes.json';
const _readyMarker = 'ready';
const _customThemesKey = PrefKeys.customThemes;

/// Settings «Unisci» never applies: they hold ids of this database or state
/// of this device's session, which mean nothing (or something wrong) here.
const kMergeSkippedKeys = {
  PrefKeys.playlistSorts, // playlist ids
  PrefKeys.playlistShuffles, // playlist ids
  PrefKeys.smartMixOff, // playlist ids
  PrefKeys.unsyncedLyrics, // track ids
  PrefKeys.manualRomanization, // track ids
  PrefKeys.handWrittenLyrics, // track ids
  PrefKeys.reviewDismissed, // track ids
  PrefKeys.reviewChecked, // track ids
  PrefKeys.lastQueueIds, // track ids of the saved queue
  PrefKeys.playbackSession, // the saved session (ids of this library)
  PrefKeys.lastQueueUser,
  PrefKeys.lastIndex,
  PrefKeys.lastPositionMs,
  PrefKeys.lastContextKind, // may name a playlist of the other database
  PrefKeys.lastContextName,
  PrefKeys.lastListKey, // the Home's lock goes with the queue above
  PrefKeys.notDuplicates, // DuplicateGroup keys built on track ids
  PrefKeys.jamAside, // saved queue (track ids) of a Jam in progress on that device
  // Timers of this device's own sessions: a copied one would skip or fire a run here.
  PrefKeys.jamLatencyMs, // audio output latency calibration of this device
  PrefKeys.releasesLastRunAt,
  PrefKeys.exportifyLastSyncAt,
};

/// Copies the `theme/` pictures of [archive] into [themeDir] (existing files win).
void _extractThemeImages(Archive archive, Directory themeDir) {
  for (final f in archive.files) {
    final leaf = f.isFile ? zipLeaf(f.name, 'theme/') : null;
    if (leaf == null) continue;
    final target = File(p.join(themeDir.path, leaf));
    if (target.existsSync()) continue;
    themeDir.createSync(recursive: true);
    _writeEntry(f, target);
  }
}

/// Streams one zip entry to [target] (F-133): a database or a cover is never held whole in memory. It goes to a
/// temporary name and is renamed on success, so a corrupt entry leaves no partial file.
void _writeEntry(ArchiveFile f, File target) {
  target.parent.createSync(recursive: true);
  final tmp = File('${target.path}.tmp');
  final out = OutputFileStream(tmp.path);
  try {
    try {
      f.writeContent(out);
    } finally {
      out.closeSync();
    }
    tmp.renameSync(target.path);
  } on Object {
    if (tmp.existsSync()) tmp.deleteSync();
    rethrow;
  }
}

/// Points each custom theme's picture at the same file name in [themeDir], when
/// it is there: the backup stored the path of the other device. A picture still
/// missing afterwards is cleared. Only themes in [ids] (all when null) are touched.
Future<void> _relinkThemeImages(SharedPreferences prefs, Directory themeDir, {Set<String>? ids}) async {
  final themes = CustomThemes.decode(prefs.getString(_customThemesKey));
  var out = themes;
  for (final t in themes.items) {
    final path = t.background.imagePath;
    if (path == null || (ids != null && !ids.contains(t.id))) continue;
    final local = p.join(themeDir.path, path.split(RegExp(r'[\\/]')).last);
    if (local != path && File(local).existsSync()) {
      out = out.put(t.copyWith(background: t.background.copyWith(imagePath: local)));
    } else if (!File(path).existsSync()) {
      out = out.put(t.copyWith(background: t.background.copyWith(clearImage: true)));
    }
  }
  if (out != themes) await prefs.setString(_customThemesKey, out.encode());
}

/// «Unisci» settings: the backup wins except for device-bound and id-bound keys;
/// custom themes are united by id (the backup's wins on the same id). Returns how many
/// themes did not fit (the list is full); a `theme` setting naming one of them is not applied.
Future<int> _applyMergedSettings(SharedPreferences prefs, Map<String, dynamic> json, Directory? themeDir) async {
  final rest = {...json}..removeWhere((k, _) => kMergeSkippedKeys.contains(k));
  var dropped = 0;
  final fromBackup = <String>{};
  final mine = rest[_customThemesKey];
  if (mine is Map && mine['v'] is String) {
    var themes = CustomThemes.decode(prefs.getString(_customThemesKey));
    for (final t in CustomThemes.decode(mine['v'] as String).items) {
      fromBackup.add(t.id);
      final next = themes.put(t);
      if (identical(next, themes)) dropped++;
      themes = next;
    }
    rest[_customThemesKey] = {'t': 'string', 'v': themes.encode()};
    final sel = rest[PrefKeys.theme];
    final id = sel is Map && sel['v'] is String ? customThemeIdOf(sel['v'] as String) : null;
    if (id != null && themes.byId(id) == null) rest.remove(PrefKeys.theme);
  }
  final marks = rest[PrefKeys.offlinePlaylists]; // `p:<uuid>` merge by uuid; `s:<id>` are ids of the other database (D-790)
  if (marks is Map && marks['v'] is List) {
    final mineS = prefs.getStringList(PrefKeys.offlinePlaylists)?.where((e) => e.startsWith(PlaylistRef.smartPrefix)) ?? const <String>[];
    final theirs = (marks['v'] as List).map((e) => '$e').where((e) => !e.startsWith(PlaylistRef.smartPrefix));
    rest[PrefKeys.offlinePlaylists] = {
      't': 'list',
      'v': [...theirs, ...mineS],
    };
  }
  final sorts = rest[PrefKeys.listSorts];
  if (sorts is Map && sorts['v'] is String) {
    final united = unitedListSorts(
      decodeListSorts(prefs.get(PrefKeys.listSorts)),
      decodeListSorts(sorts['v']),
      hasPair: rest.containsKey(PrefKeys.librarySort),
    );
    rest[PrefKeys.listSorts] = {'t': 'string', 'v': jsonEncode(united)};
  }
  await applySettingsJson(prefs, rest);
  if (themeDir != null) await _relinkThemeImages(prefs, themeDir, ids: fromBackup);
  return dropped;
}

/// Reads `manifest.json` of [zip] and judges it. Refuses a `backupFormat` this
/// app does not know and a database newer than itself.
Future<RestorePlan> inspectBackup(
  File zip, {
  required String deviceId,
  required int schemaVersion,
  bool Function(String folder)? folderExists,
}) async {
  final Map<String, dynamic> m;
  try {
    final input = InputFileStream(zip.path);
    try {
      final entry = ZipDecoder().decodeStream(input).findFile('manifest.json');
      if (entry == null) throw const RestoreException('manifest.json missing');
      m = jsonDecode(utf8.decode(entry.content as List<int>)) as Map<String, dynamic>;
    } finally {
      await input.close();
    }
  } on RestoreException {
    rethrow;
  } on Object catch (e) {
    throw RestoreException('not a FreeKmusic backup: $e');
  }
  final format = _num(m['backupFormat']);
  if (format < 1 || format > kBackupFormat) {
    throw RestoreException(
      'backupFormat $format not supported',
      reason: format > kBackupFormat ? RestoreReason.newerApp : RestoreReason.notBackup,
    );
  }
  final schema = _num(m['schemaVersion']);
  if (schema > schemaVersion) {
    throw RestoreException('backup from a newer app (schema $schema)', reason: RestoreReason.newerApp);
  }
  final exists = folderExists ?? (f) => Directory(f).existsSync();
  final folders = [for (final f in (m['folders'] is List ? m['folders'] as List : const [])) '$f'];
  return RestorePlan(
    createdAt: _num(m['createdAt']),
    appVersion: '${m['appVersion'] ?? ''}',
    platform: '${m['platform'] ?? ''}',
    schemaVersion: schema,
    trackCount: _num(m['trackCount']),
    playlistCount: _num(m['playlistCount']),
    sameDevice: m['deviceId'] == deviceId || (folders.isNotEmpty && folders.every(exists)),
  );
}

/// A number of the manifest; anything else (a wrong-typed field) counts as 0.
int _num(Object? v) => v is num ? v.toInt() : 0;

/// Extracts only the things a full restore needs into [staging]; the
/// `ready` marker is written last so a half-extracted folder is never applied.
/// Entry names are checked: nothing can leave [staging]. [beforeReady] may edit the
/// staged database (the Trasloco remaps paths); if it throws, nothing stays staged.
Future<void> stageFullRestore(File zip, Directory staging, {Future<void> Function(File stagedDb)? beforeReady}) async {
  if (staging.existsSync()) staging.deleteSync(recursive: true);
  staging.createSync(recursive: true);
  final zipPath = zip.path, dest = staging.path;
  final skipped = await Isolate.run(() {
    final skipped = <String>[];
    final input = InputFileStream(zipPath);
    try {
      final archive = ZipDecoder().decodeStream(input);
      for (final f in archive.files) {
        if (!f.isFile) continue;
        final String? target;
        final theme = zipLeaf(f.name, 'theme/'), cover = zipLeaf(f.name, 'covers/');
        if (theme != null) {
          target = p.join(dest, 'theme', theme);
        } else if (f.name == _stagedDb || f.name == 'settings.json' || f.name == _stagedDislikes) {
          target = p.join(dest, f.name);
        } else if (cover != null) {
          target = p.join(dest, 'covers', cover);
        } else {
          target = null;
        }
        if (target == null) continue;
        try {
          _writeEntry(f, File(target));
        } on FileSystemException {
          // A cover or picture whose name the file system refuses (over 255 bytes): left out, the rest restores.
          if (cover == null && theme == null) rethrow;
          skipped.add(f.name.length > 60 ? '${f.name.substring(0, 60)}…' : f.name);
        }
      }
    } finally {
      input.closeSync();
    }
    return skipped;
  });
  if (skipped.isNotEmpty) AppLog.w('restore: ${skipped.length} files of the backup could not be written, skipped: $skipped');
  if (!File(p.join(dest, _stagedDb)).existsSync()) {
    staging.deleteSync(recursive: true);
    throw const RestoreException('the backup has no database');
  }
  _emptyDeviceCaches(File(p.join(dest, _stagedDb)));
  if (beforeReady != null) {
    try {
      await beforeReady(File(p.join(dest, _stagedDb)));
    } on Object {
      _quietDelete(staging);
      rethrow;
    }
  }
  File(p.join(dest, _readyMarker)).writeAsStringSync('1');
}

/// Opens the staged copy and asks SQLite whether it is sound and not newer
/// than this app.
Future<void> _checkStagedDatabase(File f, int schemaVersion) async {
  // Read the version with plain sqlite first: drift's onUpgrade rewrites user_version on open.
  final raw = sqlite.sqlite3.open(f.path, mode: sqlite.OpenMode.readOnly);
  final int v;
  try {
    v = raw.select('PRAGMA user_version').single.values.first as int;
    // Before drift opens the file and runs migrations on a damaged one.
    final check = raw.select('PRAGMA quick_check');
    if (check.length != 1 || check.single.values.first != 'ok') {
      throw const RestoreException('the backup database is damaged');
    }
  } finally {
    raw.close();
  }
  if (v > schemaVersion) {
    throw RestoreException('the backup database is newer (schema $v)', reason: RestoreReason.newerApp);
  }
}

void _quietDelete(Directory d) {
  try {
    d.deleteSync(recursive: true);
  } on FileSystemException catch (e) {
    AppLog.w('could not remove ${d.path}', e);
  }
}

/// What [mergeBackup] reads out of the zip: the JSON texts and the extracted database.
typedef _MergeInput = ({String? userData, String? manifest, String? dislikes, String? settings, bool hasDb});

/// Unpacks the zip off the UI isolate (a separate function so the closure holds only these strings): the database goes to [tmp], theme pictures
/// and covers to their folders (existing files win); the small JSON files come back as text.
_MergeInput _extractForMerge(String zipPath, String tmp, String? themeDir, String coversDir, bool wantSettings) {
  final input = InputFileStream(zipPath);
  try {
    final archive = ZipDecoder().decodeStream(input);
    String? text(String name) {
      final e = archive.findFile(name);
      return e == null ? null : utf8.decode(e.content as List<int>);
    }

    final userData = text('user_data.json');
    final db = archive.findFile(_stagedDb);
    // An old backup (before user_data.json) merges from its database alone; one with neither holds nothing to merge.
    if (userData == null && db == null) throw const RestoreException('user_data.json missing');
    if (db != null) _writeEntry(db, File(p.join(tmp, _stagedDb)));
    if (themeDir != null) _extractThemeImages(archive, Directory(themeDir));
    Directory(coversDir).createSync(recursive: true);
    for (final f in archive.files) {
      final leaf = f.isFile ? zipLeaf(f.name, 'covers/') : null;
      if (leaf == null) continue;
      final target = File(p.join(coversDir, leaf));
      try {
        if (!target.existsSync()) _writeEntry(f, target);
      } on FileSystemException {
        continue; // a name the file system refuses: this cover is left out (the merge goes on)
      }
    }
    return (
      userData: userData,
      manifest: text('manifest.json'),
      dislikes: text(_stagedDislikes),
      settings: wantSettings ? text('settings.json') : null,
      hasDb: db != null,
    );
  } finally {
    input.closeSync();
  }
}

Future<_MergeInput> _extractOffThread(String zip, String tmp, String? theme, String covers, bool settings) =>
    Isolate.run(() => _extractForMerge(zip, tmp, theme, covers, settings));

/// «Unisci a questa libreria»: merges the user data of [zip] into [db] (see
/// [mergeUserData]) and copies its covers into [coversDir] without
/// overwriting any. The backup's database is read for history, smart
/// playlists and podcasts. With [prefs] the backup's settings are applied too
/// (see [kMergeSkippedKeys]).
Future<MergeReport> mergeBackup(
  File zip,
  AppDatabase db,
  Directory coversDir, {
  DislikeStore? dislikes,
  SharedPreferences? prefs,
  Directory? themeDir,
}) async {
  final tmp = Directory.systemTemp.createTempSync('merge');
  try {
    final tmpPath = tmp.path;
    final x = await _extractOffThread(zip.path, tmpPath, themeDir?.path, coversDir.path, prefs != null);
    final data = UserData.fromJson(x.userData == null ? {'format': 1} : jsonDecode(x.userData!) as Map<String, dynamic>);
    var windows = Platform.isWindows;
    if (x.manifest != null) {
      windows = windows || (jsonDecode(x.manifest!) as Map<String, dynamic>)['platform'] == 'windows';
    }
    // «Non mi piace» blocks are added to the current ones (union).
    if (dislikes != null && x.dislikes != null) {
      try {
        await dislikes.load();
        dislikes.mergeJson(jsonDecode(x.dislikes!));
      } on Object catch (e, st) {
        AppLog.w('dislikes.json of the backup unreadable, blocks skipped', e, st);
      }
    }
    Map<String, dynamic>? settings;
    if (x.settings != null) {
      try {
        settings = jsonDecode(x.settings!) as Map<String, dynamic>;
      } on Object catch (e, s) {
        AppLog.w('settings.json of the backup unreadable, settings skipped', e, s);
      }
    }
    final resolver = await PlaylistSyncRepository(db).resolver(caseInsensitive: windows);
    final staged = x.hasDb ? File(p.join(tmpPath, _stagedDb)) : null;
    final backup = staged == null ? null : await readBackupDbOffThread(staged);
    // One transaction: user data first (it creates the shadow rows of playlists).
    final report = await db.transaction(() async {
      final typed = await songsWithTypedGenre(db);
      final r = await mergeUserData(db, data, resolver, coversDir: coversDir, backup: backup);
      if (staged != null) {
        r.addTables(await mergeBackupTables(db, staged, resolver, coversDir: coversDir, read: backup, typedGenres: typed));
      }
      return r;
    });
    if (prefs != null && settings != null) {
      report.themesDropped = await _applyMergedSettings(prefs, settings, themeDir);
    }
    return report;
  } on FormatException catch (e) {
    throw RestoreException('unreadable backup: ${e.message}');
  } finally {
    _quietDelete(tmp);
  }
}
