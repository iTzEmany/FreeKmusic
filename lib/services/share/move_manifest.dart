import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart';

/// First path segments that never travel: caches, offline copies, the trash and «better version» files.
const kMoveExcludedDirs = {'stream_cache', 'offline', 'trash', 'better'};

/// Whether [rel] (a manifest relPath) stays inside the folder it is joined to: not empty, not absolute,
/// no drive letter, no NUL and no `..` segment (checked with both separators).
bool isSafeRelPath(String rel) {
  if (rel.isEmpty || rel.contains('\u0000')) return false;
  if (rel.startsWith('/') || rel.startsWith('\\') || RegExp(r'^[A-Za-z]:').hasMatch(rel)) return false;
  final segs = rel.split(RegExp(r'[\\/]'));
  return !segs.contains('..') && segs.any((s) => s.isNotEmpty && s != '.');
}

/// One file of the move: [n] is its index, [folder] an index into [MoveManifest.folders].
class MoveFile {
  const MoveFile({
    required this.n,
    required this.folder,
    required this.relPath,
    required this.size,
    this.sha256,
    this.podcast = false,
  });

  final int n, folder, size;
  final String relPath;

  /// Known hash from the library; the one to trust is `/move/sha/<n>`.
  final String? sha256;
  final bool podcast;

  Map<String, Object?> toJson() => {
        'n': n,
        'folder': folder,
        'relPath': relPath,
        'size': size,
        'sha256': ?sha256,
        'podcast': podcast,
      };

  static MoveFile? fromJson(Object? j) {
    if (j is! Map) return null;
    final n = j['n'], folder = j['folder'], rel = j['relPath'], size = j['size'];
    if (n is! int || folder is! int || rel is! String || size is! int) return null;
    if (n < 0 || size < 0 || !isSafeRelPath(rel)) return null;
    return MoveFile(
      n: n,
      folder: folder,
      relPath: rel,
      size: size,
      sha256: j['sha256'] is String ? j['sha256'] as String : null,
      podcast: j['podcast'] == true,
    );
  }
}

class MoveManifest {
  const MoveManifest({
    required this.schemaVersion,
    required this.appVersion,
    required this.flavor,
    required this.folders,
    required this.files,
    this.playlists = 0,
  });

  final int schemaVersion;
  final String appVersion, flavor;

  /// Playlists of the old library, for the summary only.
  final int playlists;
  final List<String> folders;
  final List<MoveFile> files;

  int get totalBytes => files.fold(0, (a, f) => a + f.size);

  Map<String, Object?> toJson() => {
        'schemaVersion': schemaVersion,
        'appVersion': appVersion,
        'flavor': flavor,
        'folders': folders,
        'files': [for (final f in files) f.toJson()],
        if (playlists > 0) 'playlists': playlists,
      };

  static MoveManifest? fromJson(Object? j) {
    if (j is! Map) return null;
    final schema = j['schemaVersion'], app = j['appVersion'], flavor = j['flavor'];
    final folders = j['folders'], files = j['files'];
    if (schema is! int || app is! String || flavor is! String || folders is! List || files is! List) return null;
    final parsed = [for (final f in files) ?MoveFile.fromJson(f)];
    if (parsed.length != files.length || folders.any((f) => f is! String || f.isEmpty || f.contains('\u0000'))) return null;
    if (parsed.any((f) => f.folder < 0 || f.folder >= folders.length)) return null;
    if (folders.any((f) => (f as String).split(RegExp(r'[\\/]')).contains('..'))) return null;
    return MoveManifest(
      schemaVersion: schema,
      appVersion: app,
      flavor: flavor,
      folders: [for (final f in folders) f as String],
      files: parsed,
      playlists: j['playlists'] is int ? j['playlists'] as int : 0,
    );
  }
}

/// A manifest and, on the old device only, the absolute path behind each `n`.
class MoveSnapshot {
  const MoveSnapshot(this.manifest, this.paths);

  final MoveManifest manifest;
  final List<String> paths;
}

/// Lists what a move copies: the present, not hidden music tracks (kind 0) and the downloaded
/// podcast episode files (kind 1). Every path is inside its music folder or [podcastsDir]
/// and never in [kMoveExcludedDirs]; anything else is left out. Reads only.
Future<MoveSnapshot> buildMoveSnapshot(
  AppDatabase db, {
  required String? podcastsDir,
  required String appVersion,
  required String flavor,
}) async {
  final folders = [for (final f in await db.select(db.folders).get()) f.path];
  final podcastIndex = podcastsDir == null ? -1 : folders.length;
  final roots = [...folders, ?podcastsDir];
  final rows = await (db.select(db.tracks)
        ..where((t) => t.kind.isIn(const [kMusicKind, kEpisodeKind]) & t.missing.equals(false) & t.ignored.equals(false))
        ..orderBy([(t) => OrderingTerm.asc(t.id)]))
      .get();
  final files = <MoveFile>[];
  final paths = <String>[];
  for (final t in rows) {
    final podcast = t.kind == kEpisodeKind;
    final candidates = podcast ? [if (podcastIndex >= 0) podcastIndex] : [for (var i = 0; i < folders.length; i++) i];
    int? folder;
    for (final i in candidates) {
      if (p.isWithin(roots[i], t.path)) {
        // The longest root wins when music folders are nested.
        if (folder == null || roots[i].length > roots[folder].length) folder = i;
      }
    }
    if (folder == null) continue;
    final rel = p.relative(t.path, from: roots[folder]);
    final segments = p.split(rel);
    if (segments.contains('..') || kMoveExcludedDirs.contains(segments.first)) continue;
    final f = File(t.path);
    final int size;
    try {
      if (!await f.exists()) continue;
      size = await f.length();
    } on FileSystemException catch (e) {
      AppLog.w('move: ${t.path} not readable, left out', e);
      continue;
    }
    files.add(MoveFile(
      n: files.length,
      folder: folder,
      relPath: p.posix.joinAll(segments),
      size: size,
      sha256: t.sha256,
      podcast: podcast,
    ));
    paths.add(t.path);
  }
  return MoveSnapshot(
    MoveManifest(
      schemaVersion: db.schemaVersion,
      appVersion: appVersion,
      flavor: flavor,
      // The podcasts folder is listed only when an episode file travels.
      folders: files.any((f) => f.podcast) ? roots : folders,
      files: files,
      playlists: (await db.select(db.playlists).get()).length,
    ),
    paths,
  );
}
