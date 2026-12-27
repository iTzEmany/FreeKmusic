import 'dart:io';
import 'dart:isolate';

import 'package:sqlite3/sqlite3.dart';

import '../repositories/backup_queries.dart' show trackRefOf;
import '../repositories/track_kinds.dart' show isEpisodeRow;
import 'user_data.dart';

typedef BackupRow = Map<String, Object?>;

/// Plain rows of the tables a backup's `codecore.sqlite` carries, read once.
/// The file may come from an older schema: a missing table is an empty list
/// and a missing column is simply absent from the row (reads as null).
class BackupDbData {
  BackupDbData({
    this.tracks = const [],
    this.plays = const [],
    this.smartPlaylists = const [],
    this.podcasts = const [],
    this.podcastEpisodes = const [],
    this.genrePicks = const [],
    this.genreRules = const [],
    this.refs = const {},
    this.error,
  });

  /// Rows with `id`, `kind`, `is_favorite`, `favorited_at`, `title`, `artist`, `cover_key`, `cover_source`, `has_cover`.
  final List<BackupRow> tracks;
  final List<BackupRow> plays;
  final List<BackupRow> smartPlaylists;
  final List<BackupRow> podcasts;
  final List<BackupRow> podcastEpisodes;
  final List<BackupRow> genrePicks;
  final List<BackupRow> genreRules;

  /// Portable reference of every backup track, by the backup's track id.
  final Map<int, TrackRef> refs;

  /// The place (folder, path inside it) of every episode's row: user_data.json carries no kind.
  Set<(String?, String?)> get episodePlaces => {
    for (final t in tracks)
      if (isEpisodeRow(t['kind'], t['album_key'])) (refs[t['id']]?.folder, refs[t['id']]?.relPath),
  };

  /// Why the file could not be opened or read (the lists are then empty); logged by
  /// the caller, since this runs in another isolate.
  final String? error;
  bool get unreadable => error != null;
}

const _columns = <String, List<String>>{
  'plays': ['track_id', 'played_at', 'ms_played', 'context', 'context_name', 'context_uuid'],
  'smart_playlists': ['name', 'rules', 'sort', 'limit_count', 'created_at'],
  'podcasts': [
    'id', 'feed_url', 'title', 'author', 'image_url', 'cover_key',
    'last_checked_at', 'auto_delete_days', 'added_at', 'source', 'source_id', 'followed',
  ],
  'podcast_episodes': [
    'podcast_id', 'guid', 'title', 'published_at', 'duration_ms', 'audio_url', 'mime_type',
    'size_bytes', 'description', 'track_id', 'played', 'played_at',
  ],
  'tracks': [
    'id', 'path', 'folder_id', 'title', 'artist', 'duration_ms', 'sha256', 'kind', 'album_key',
    'cover_key', 'cover_source', 'has_cover', 'is_favorite', 'favorited_at',
  ],
  'folders': ['id', 'path'],
  'genre_picks': ['track_id', 'genre', 'style', 'source'],
  'genre_rules': ['id', 'name', 'merged_into'],
};

/// [readBackupDb] off the UI isolate (here, so the closure captures only [file]).
Future<BackupDbData> readBackupDbOffThread(File file) => Isolate.run(() => readBackupDb(file));

BackupDbData readBackupDb(File file) {
  Database? db;
  try {
    db = sqlite3.open(file.path, mode: OpenMode.readOnly);
    List<BackupRow> rows(String table) => _rows(db!, table, _columns[table]!);
    final folders = {for (final f in rows('folders')) f['id'] as int: f['path'] as String};
    final tracks = rows('tracks');
    return BackupDbData(
      tracks: tracks,
      plays: rows('plays'),
      smartPlaylists: rows('smart_playlists'),
      podcasts: rows('podcasts'),
      podcastEpisodes: rows('podcast_episodes'),
      genrePicks: rows('genre_picks'),
      genreRules: rows('genre_rules'),
      refs: {for (final t in tracks) t['id'] as int: _refOf(t, folders)},
    );
  } catch (e, st) {
    return BackupDbData(error: '$e\n$st');
  } finally {
    db?.close();
  }
}

List<BackupRow> _rows(Database db, String table, List<String> wanted) {
  final have = {for (final c in db.select('PRAGMA table_info($table)')) c['name'] as String};
  final cols = [for (final c in wanted) if (have.contains(c)) c];
  if (cols.isEmpty) return const [];
  return [for (final r in db.select('SELECT ${cols.join(', ')} FROM $table')) {...r}];
}

TrackRef _refOf(BackupRow t, Map<int, String> folders) => trackRefOf(
  path: (t['path'] as String?) ?? '',
  kind: t['kind'] as int?,
  folderRoot: folders[t['folder_id']],
  title: (t['title'] as String?) ?? '',
  artist: t['artist'] as String?,
  durationMs: (t['duration_ms'] as int?) ?? 0,
  sha256: t['sha256'] as String?,
);
