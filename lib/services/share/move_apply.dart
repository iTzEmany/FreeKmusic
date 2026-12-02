import 'dart:io';
import 'dart:isolate';

import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../../data/db/app_database.dart';
import '../../data/repositories/backup_merge.dart' show MergeReport;
import '../backup/restore_service.dart';
import '../shuffle_plus/dislike_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// «Sostituisci» stages the whole backup (applied at the next start, D-680); «Unisci»
/// merges it into the live library and deletes nothing (R136).
enum MoveMode { replace, merge }

/// Pure remap used on the staged copy: `old prefix -> new prefix` for folders and
/// tracks, `<podcastsDir>/<podcastId>/<file>` for downloaded episodes, and the
/// Offline list is emptied (no `offline/` file travels, R-372). Runs off the UI isolate.
Future<void> remapStagedDatabase(File db, {required Map<String, String> folderMap, required String podcastsDir}) {
  final path = db.path;
  final map = Map<String, String>.of(folderMap);
  return Isolate.run(() => _remap(path, map, podcastsDir));
}

String _trim(String s) => s.length > 1 && (s.endsWith('/') || s.endsWith(r'\')) ? s.substring(0, s.length - 1) : s;

bool _windowsLike(String s) => s.contains(r'\') || RegExp(r'^[A-Za-z]:').hasMatch(s);

/// [path] under [old] at a segment boundary, rebuilt under [neu] with the new separator; null if not under it.
String? remapPath(String path, String old, String neu) {
  final o = _trim(old), n = _trim(neu);
  final ci = _windowsLike(o);
  final head = path.length >= o.length ? path.substring(0, o.length) : '';
  if (ci ? head.toLowerCase() != o.toLowerCase() : head != o) return null;
  final rest = path.substring(o.length);
  if (rest.isNotEmpty && rest[0] != '/' && rest[0] != r'\') return null;
  final sep = _windowsLike(n) ? r'\' : '/';
  final parts = rest.split(RegExp(r'[\\/]')).where((e) => e.isNotEmpty);
  return [n, ...parts].join(n.endsWith(sep) ? '' : sep).replaceAll(RegExp(r'[\\/]{2,}'), sep);
}

void _remap(String dbPath, Map<String, String> folderMap, String podcastsDir) {
  // Longest prefix first: a nested old folder must win over its parent.
  final pairs = folderMap.entries.toList()..sort((a, b) => b.key.length.compareTo(a.key.length));
  String? mapped(String path) {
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
          final neu = r['kind'] == 1 ? _episode(old, podcastsDir) : mapped(old);
          if (neu != null && neu != old) st.execute([neu, id]);
        }
      } finally {
        st.close();
      }
    }

    update('folders', 'SELECT id, path, 0 AS kind FROM folders');
    update('tracks', 'SELECT id, path, kind FROM tracks WHERE kind IN (0, 1)');
    final hasOffline = raw.select("SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'offline_files'");
    if (hasOffline.isNotEmpty) raw.execute('DELETE FROM offline_files');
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
  final parts = old.split(RegExp(r'[\\/]')).where((e) => e.isNotEmpty).toList();
  if (parts.length < 2) return null;
  final n = _trim(podcastsDir), sep = _windowsLike(n) ? r'\' : '/';
  return '$n$sep${parts[parts.length - 2]}$sep${parts.last}';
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

  /// No music row (kind 0): nothing to ask, everything is replaced.
  Future<bool> isEmptyLibrary() async =>
      (await db.customSelect('SELECT COUNT(*) AS n FROM tracks WHERE kind = 0').getSingle()).read<int>('n') == 0;

  Future<MergeReport?> apply({
    required File backupZip,
    required Map<String, String> folderMap,
    required String podcastsDir,
    required MoveMode mode,
  }) async {
    if (mode == MoveMode.replace || await isEmptyLibrary()) {
      await stageFullRestore(
        backupZip,
        staging,
        beforeReady: (f) => remapStagedDatabase(f, folderMap: folderMap, podcastsDir: podcastsDir),
      );
      return null;
    }
    final known = {for (final f in await db.select(db.folders).get()) f.path: f};
    for (final path in folderMap.values) {
      var folder = known[path];
      if (folder == null) {
        final id = await db.into(db.folders).insert(FoldersCompanion.insert(path: path, addedAt: DateTime.now().millisecondsSinceEpoch));
        folder = await (db.select(db.folders)..where((t) => t.id.equals(id))).getSingle();
      }
      await scanFolder(folder);
    }
    return mergeBackup(backupZip, db, coversDir, dislikes: dislikes, prefs: prefs, themeDir: themeDir);
  }
}
