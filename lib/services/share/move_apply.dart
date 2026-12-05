import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../../core/app_log.dart';

import '../../data/db/app_database.dart';
import '../../data/settings/legacy_id_prefs_import.dart' show idPrefsImportedKey;
import '../../data/repositories/backup_merge.dart' show MergeReport;
import '../backup/restore_service.dart';
import '../shuffle_plus/dislike_store.dart';

import 'package:shared_preferences/shared_preferences.dart';

/// «Sostituisci» stages the whole backup (applied at the next start, D-680); «Unisci»
/// merges it into the live library and deletes nothing (R136).
enum MoveMode { replace, merge }

/// Pure remap used on the staged copy: each copied file goes to the path the copy really wrote
/// ([fileMap], old path to new path: «a (2).mp3», a sanitized name, a published path), the rest by
/// `old prefix -> new prefix` ([folderMap]); `<podcastsDir>/<podcastId>/<file>` for episodes that were
/// not copied; the Offline list is emptied (no `offline/` file travels, R-372). Runs off the UI isolate.
Future<void> remapStagedDatabase(
  File db, {
  required Map<String, String> folderMap,
  required String podcastsDir,
  Map<String, String> fileMap = const {},
}) {
  final path = db.path;
  final folders = Map<String, String>.of(folderMap),
      files = Map<String, String>.of(fileMap);
  return Isolate.run(() => _remap(path, folders, files, podcastsDir));
}

/// A Windows path has a drive or UNC head, or only backslashes; a Linux name may contain a backslash.
bool _windowsLike(String s) =>
    RegExp(r'^[A-Za-z]:|^\\\\').hasMatch(s) ||
    (s.contains(r'\') && !s.contains('/'));

/// Non-empty segments; '\' separates only when [windows] (the old side decides).
List<String> _segments(String s, bool windows) => s
    .split(windows ? RegExp(r'[\\/]') : '/')
    .where((e) => e.isNotEmpty)
    .toList();

/// Key of [s] for [fileMap]: separators and case do not matter on a Windows path.
String _key(String s) =>
    _windowsLike(s) ? s.replaceAll(r'\', '/').toLowerCase() : s;

/// [path] under [old] at a segment boundary, rebuilt under [neu] with the new separator; null if not under it.
String? remapPath(String path, String old, String neu) {
  final windows = _windowsLike(old);
  final o = _segments(old, windows), q = _segments(path, windows);
  if (q.length < o.length) return null;
  for (var i = 0; i < o.length; i++) {
    if (windows ? o[i].toLowerCase() != q[i].toLowerCase() : o[i] != q[i]) {
      return null;
    }
  }
  return _under(neu, q.sublist(o.length));
}

String _under(String root, List<String> rest) {
  final sep = _windowsLike(root) ? r'\' : '/';
  final head = root.length > 1 && (root.endsWith('/') || root.endsWith(r'\'))
      ? root.substring(0, root.length - 1)
      : root;
  if (rest.isEmpty) return head;
  return '${head.endsWith(sep) ? head.substring(0, head.length - 1) : head}$sep${rest.join(sep)}';
}

/// The old device's absolute path of a manifest file (`<folder>` + `relPath`), the key of the `fileMap`.
String oldPathOf(String folder, String relPath) =>
    _under(folder, relPath.split('/').where((e) => e.isNotEmpty).toList());

void _remap(
  String dbPath,
  Map<String, String> folderMap,
  Map<String, String> fileMap,
  String podcastsDir,
) {
  // Longest prefix first: a nested old folder must win over its parent.
  final pairs = folderMap.entries.toList()
    ..sort((a, b) => b.key.length.compareTo(a.key.length));
  final byFile = {for (final e in fileMap.entries) _key(e.key): e.value};
  String? mapped(String path) {
    final exact = byFile[_key(path)];
    if (exact != null) return exact;
    for (final e in pairs) {
      final r = remapPath(path, e.key, e.value);
      if (r != null) return r;
    }
    return null;
  }

  final raw = sqlite.sqlite3.open(dbPath);
  try {
    raw.execute('BEGIN');
    void update(String table, String sql) {
      final rows = raw.select(sql);
      final st = raw.prepare('UPDATE $table SET path = ? WHERE id = ?');
      try {
        for (final r in rows) {
          final id = r['id'] as int, old = r['path'] as String;
          final neu = r['kind'] == 1
              ? (byFile[_key(old)] ?? _episode(old, podcastsDir))
              : mapped(old);
          if (neu != null && neu != old) st.execute([neu, id]);
        }
      } finally {
        st.close();
      }
    }

    update('folders', 'SELECT id, path, 0 AS kind FROM folders');
    update('tracks', 'SELECT id, path, kind FROM tracks WHERE kind IN (0, 1)');
    for (final t in ['offline_files', 'device_inventories', 'device_tracks']) {
      final has = raw.select(
        "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?",
        [t],
      );
      if (has.isNotEmpty) raw.execute('DELETE FROM $t');
    }
    raw.execute('COMMIT');
  } on Object {
    raw.execute('ROLLBACK');
    rethrow;
  } finally {
    raw.close();
  }
}

/// `<podcastsDir>/<podcastId>/<file>`: the last two segments of the old path.
String? _episode(String old, String podcastsDir) {
  final parts = _segments(old, _windowsLike(old));
  if (parts.length < 2) return null;
  return _under(podcastsDir, parts.sublist(parts.length - 2));
}

/// Puts the data of a Trasloco backup on this device, after the files were copied.
/// The new device keeps its own trusted devices and has no secret keys: both are
/// device-bound and never in the zip (D-255). The caller restarts after [MoveMode.replace].
class MoveApply {
  MoveApply({
    required this.db,
    required this.staging,
    required this.coversDir,
    required this.scanFolder,
    this.prefs,
    this.dislikes,
    this.themeDir,
  });

  final AppDatabase db;
  final Directory staging, coversDir;
  final Directory? themeDir;
  final SharedPreferences? prefs;
  final DislikeStore? dislikes;

  /// Scans a copied folder so `TrackResolver` finds its files («Unisci»).
  final Future<void> Function(Folder folder) scanFolder;

  /// Nothing of the user's here (no track of any kind, playlist, play or podcast): nothing to ask.
  Future<bool> isEmptyLibrary() async {
    final r = await db
        .customSelect(
          'SELECT (SELECT COUNT(*) FROM tracks) + (SELECT COUNT(*) FROM playlists) + (SELECT COUNT(*) FROM plays) + (SELECT COUNT(*) FROM podcasts) AS n',
        )
        .getSingle();
    return r.read<int>('n') == 0;
  }

  /// A download folder of the old device means nothing here: the staged settings keep this device's.
  Future<void> _dropDevicePaths(File stagedDb) async {
    final f = File(p.join(stagedDb.parent.path, 'settings.json'));
    if (!f.existsSync()) return;
    try {
      final json = jsonDecode(await f.readAsString()) as Map<String, dynamic>
        ..remove(_downloadLocationKey);
      await f.writeAsString(jsonEncode(json));
    } on FormatException catch (e, st) {
      AppLog.w('move: staged settings unreadable, dropped', e, st);
      f.deleteSync();
    }
  }

  Future<MergeReport?> apply({
    required File backupZip,
    required Map<String, String> folderMap,
    Map<String, String> fileMap = const {},
    required String podcastsDir,
    required MoveMode mode,
  }) async {
    if (mode == MoveMode.replace || await isEmptyLibrary()) {
      await stageFullRestore(
        backupZip,
        staging,
        beforeReady: (f) async {
          await remapStagedDatabase(
            f,
            folderMap: folderMap,
            fileMap: fileMap,
            podcastsDir: podcastsDir,
          );
          await _dropDevicePaths(f);
        },
      );
      // The staged database gets the per-track preferences copied again at the restart (F-306).
      await prefs?.remove(idPrefsImportedKey);
      return null;
    }
    final known = {
      for (final f in await db.select(db.folders).get()) f.path: f,
    };
    for (final path in folderMap.values.toSet()) {
      if (_under(podcastsDir, const []) == _under(path, const [])) {
        continue; // episodes are not music
      }
      var folder = known[path];
      if (folder == null) {
        final id = await db
            .into(db.folders)
            .insert(
              FoldersCompanion.insert(
                path: path,
                addedAt: DateTime.now().millisecondsSinceEpoch,
              ),
            );
        folder = await (db.select(
          db.folders,
        )..where((t) => t.id.equals(id))).getSingle();
      }
      await scanFolder(folder);
    }
    final download = prefs?.getString(_downloadLocationKey);
    final report = await mergeBackup(
      backupZip,
      db,
      coversDir,
      dislikes: dislikes,
      prefs: prefs,
      themeDir: themeDir,
    );
    if (prefs != null) {
      if (download == null) {
        await prefs!.remove(_downloadLocationKey);
      } else {
        await prefs!.setString(_downloadLocationKey, download);
      }
    }
    return report;
  }
}

const _downloadLocationKey = 'downloadLocation';
