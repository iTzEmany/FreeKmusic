import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../core/genres/genre_table.dart';
import '../../core/app_log.dart';
import '../backup/backup_db_reader.dart';
import '../backup/track_resolver.dart';
import '../db/app_database.dart';
import 'backup_merge_helpers.dart';
import '../db/chunked.dart';
import '../db/tables.dart' show TombstoneKind;
import 'genre_pick_repository.dart';
import 'podcast_repository.dart';
import './stream_row_repository.dart';
import 'track_kinds.dart';
import 'track_write_repository.dart';

class TablesMergeReport {
  int playsAdded = 0;

  /// Instants of the backup's listens that are here after the merge.
  final playsHere = <int>{};

  /// Plays whose track is not on this device: skipped (D-546).
  int playsUnlinked = 0;
  int smartPlaylistsAdded = 0;
  int podcastsAdded = 0;
  int episodesAdded = 0;
  int coversLinked = 0;

  /// (title, artist) of the backup's episodes whose heart is here after the merge.
  final restoredHearts = <(String, String?)>{};

  /// The backup's database could not be read: none of the above was merged.
  bool backupDbUnreadable = false;
}

/// Adds the listening history, smart playlists and podcasts of the
/// backup's database to [db]. Safe to run twice: nothing already there is added.
Future<TablesMergeReport> mergeBackupTables(
  AppDatabase db,
  File backupDb,
  TrackResolver resolver, {
  Directory? coversDir,
  BackupDbData? read,
  Set<int> typedGenres = const {},
}) async {
  // Synchronous sqlite I/O: off the UI isolate. The data is plain maps and TrackRefs.
  final data = read ?? await readBackupDbOffThread(backupDb);
  if (data.error != null) AppLog.e('backup db unreadable: ${data.error}');
  // Which cover files exist, listed once off the UI isolate.
  final covers = coversDir == null ? const <String>{} : await _coverNames(coversDir);
  // «Unisci» asks for the data back: listens removed here come back and lose their mark. Only here: a sync, which
  // goes through [mergeTablesData] too, never drops one.
  return db.transaction(() async {
    final report = await mergeTablesData(db, data, resolver, covers: covers, typedGenres: typedGenres);
    for (final chunk in chunked([for (final at in report.playsHere) '$at'])) {
      await (db.delete(db.syncTombstones)..where((t) => t.kind.equals(TombstoneKind.play) & t.key.isIn(chunk))).go();
    }
    return report;
  });
}

/// The merge of [mergeBackupTables] over rows already read: the backup's file, or what a device of the user
/// sends in a sync (plays), so both follow the same rules. [covers]: the cover files that exist.
Future<TablesMergeReport> mergeTablesData(
  AppDatabase db,
  BackupDbData data,
  TrackResolver resolver, {
  Set<String> covers = const {},
  Set<int> typedGenres = const {},
}) async {
  final report = TablesMergeReport()..backupDbUnreadable = data.unreadable;
  final repo = StreamRowRepository(db);
  return db.transaction(() async {
    // Backup track id -> local id; unresolved ones are left out. A streamed track
    // maps to its existing shadow row only: none is created here (D-546).
    // An episode's row is never matched to a song: its link and heart go by feed and guid.
    final episodes = {
      for (final t in data.tracks)
        if (isEpisodeRow(t['kind'], t['album_key'])) t['id'],
    };
    final tracks = <int, int>{};
    for (final e in data.refs.entries) {
      if (episodes.contains(e.key)) continue;
      final key = e.value.streamKey;
      final local = key == null ? resolver.resolve(e.value) : (await repo.streamRow(key))?.id;
      if (local != null) tracks[e.key] = local;
    }
    await _plays(db, data, tracks, report);
    await _smartPlaylists(db, data, report);
    await _podcasts(db, data, tracks, report);
    await _episodeHearts(db, data, report);
    await _covers(db, data, tracks, covers, report);
    await _genres(db, data, tracks, typedGenres);
    return report;
  });
}

Future<void> _plays(AppDatabase db, BackupDbData data, Map<int, int> tracks, TablesMergeReport report) async {
  final seen = {
    for (final r in await db.select(db.plays).get()) (r.trackId, r.playedAt),
  };
  final rows = <PlaysCompanion>[];
  for (final r in data.plays) {
    final local = tracks[r['track_id']];
    final at = r['played_at'] as int?;
    if (local == null) {
      report.playsUnlinked++;
      continue;
    }
    if (at == null) continue;
    report.playsHere.add(at);
    if (!seen.add((local, at))) continue;
    rows.add(PlaysCompanion.insert(
      trackId: local,
      playedAt: at,
      msPlayed: Value((r['ms_played'] as int?) ?? 0),
      context: Value(r['context'] as int?),
      contextName: Value(r['context_name'] as String?),
      contextUuid: Value(r['context_uuid'] as String?),
    ));
  }
  await db.batch((b) => b.insertAll(db.plays, rows));
  report.playsAdded += rows.length;
}

/// Songs whose genre was typed by hand (a bare «Pop» does not count, as in `pickGenre`). Read before a merge
/// writes the backup's edits.
Future<Set<int>> songsWithTypedGenre(AppDatabase db) async => {
  for (final r in await db
      .customSelect("SELECT id FROM tracks WHERE user_edited = 1 AND lower(trim(genre)) NOT IN ('', 'pop')")
      .get())
    r.read<int>('id'),
};

/// The genres chosen by hand, the renames and the merges (phase 273), with the user's own styles inside them.
/// What is chosen here wins; only what the backup has and this library does not is taken.
Future<void> _genres(AppDatabase db, BackupDbData data, Map<int, int> tracks, Set<int> typed) async {
  // Ids come from a file: one whose big genre is not in the table would make a tile of its own.
  bool known(Object? id) => id is String && kBigGenres.containsKey(genreOfStyle(id));
  final repo = GenrePickRepository(db);
  final here = {
    ...typed,
    for (final p in await (db.select(db.genrePicks)..where((p) => p.source.equals(GenrePickRepository.byHandSource))).get())
      p.trackId,
  };
  final picks = <(String, String?), List<int>>{};
  for (final r in data.genrePicks) {
    final id = tracks[r['track_id']], genre = r['genre'], style = r['style'];
    if (id == null || genre is! String || !known(genre) || (style != null && !known(style)) || r['source'] != GenrePickRepository.byHandSource || here.contains(id)) continue;
    (picks[(genre, style is String ? style : null)] ??= []).add(id);
  }
  for (final e in picks.entries) {
    await repo.setManual(e.value, e.key.$1, e.key.$2);
  }
  final rules = {for (final r in await db.select(db.genreRules).get()) r.id: r};
  for (final r in data.genreRules) {
    final id = r['id'], name = r['name'], into = r['merged_into'];
    if (id is! String || !known(id)) continue;
    if (name is String && rules[id]?.name == null) await repo.rename(id, name);
    if (into is String && known(into) && rules[id]?.mergedInto == null) await repo.merge(id, into);
  }
}

Future<void> _smartPlaylists(AppDatabase db, BackupDbData data, TablesMergeReport report) async {
  final local = [for (final s in await db.select(db.smartPlaylists).get()) (s.name, s.rules)];
  final names = {for (final s in local) s.$1};
  for (final r in data.smartPlaylists) {
    final name = r['name'] as String?, rules = r['rules'] as String?;
    if (name == null || rules == null) continue;
    // A renamed copy («name (ripristinata N)») of the same rules counts as the same one.
    if (local.any((s) => s.$2 == rules && isRestoredCopyOf(s.$1, name))) continue;
    final unique = restoredName(name, names);
    names.add(unique);
    await db.into(db.smartPlaylists).insert(SmartPlaylistsCompanion.insert(
          name: unique,
          rules: rules,
          sort: Value(r['sort'] as String?),
          limitCount: Value(r['limit_count'] as int?),
          createdAt: (r['created_at'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
        ));
    local.add((unique, rules));
    report.smartPlaylistsAdded++;
  }
}

Future<void> _podcasts(AppDatabase db, BackupDbData data, Map<int, int> tracks, TablesMergeReport report) async {
  final byFeed = {for (final r in await db.select(db.podcasts).get()) r.feedUrl: r.id};
  final ids = <int, int>{}; // backup podcast id -> local id
  for (final r in data.podcasts) {
    final feed = r['feed_url'] as String?;
    if (feed == null) continue;
    var id = byFeed[feed];
    if (id == null) {
      id = await db.into(db.podcasts).insert(PodcastsCompanion.insert(
            feedUrl: feed,
            title: (r['title'] as String?) ?? feed,
            author: Value(r['author'] as String?),
            imageUrl: Value(r['image_url'] as String?),
            coverKey: Value(r['cover_key'] as String?),
            lastCheckedAt: Value(r['last_checked_at'] as int?),
            autoDeleteDays: Value(r['auto_delete_days'] as int?),
            addedAt: (r['added_at'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
            source: Value((r['source'] as int?) ?? 0),
            sourceId: Value(r['source_id'] as String?),
            followed: Value((r['followed'] as int?) != 0),
          ));
      byFeed[feed] = id;
      report.podcastsAdded++;
    }
    ids[r['id'] as int] = id;
  }

  final local = {
    for (final e in await db.select(db.podcastEpisodes).get()) (e.podcastId, e.guid): e,
  };
  final fresh = <PodcastEpisodesCompanion>[];
  final queued = <(int, String)>{};
  for (final r in data.podcastEpisodes) {
    final podcast = ids[r['podcast_id']], guid = r['guid'] as String?, audio = r['audio_url'] as String?;
    if (podcast == null || guid == null || audio == null) continue;
    final played = (r['played'] as int?) == 1, playedAt = r['played_at'] as int?;
    final track = tracks[r['track_id']];
    final here = local[(podcast, guid)];
    if (here == null && !queued.add((podcast, guid))) continue; // twice in the backup
    if (here != null) {
      // The furthest progress wins: played stays played, the latest date is kept.
      final nowPlayed = here.played || played;
      final nowAt = [here.playedAt, playedAt].whereType<int>().fold<int?>(null, (m, v) => m == null || v > m ? v : m);
      final nowTrack = here.trackId ?? track;
      if (nowPlayed != here.played || nowAt != here.playedAt || nowTrack != here.trackId) {
        await (db.update(db.podcastEpisodes)..where((e) => e.id.equals(here.id))).write(PodcastEpisodesCompanion(
          played: Value(nowPlayed),
          playedAt: Value(nowAt),
          trackId: Value(nowTrack),
        ));
      }
      continue;
    }
    fresh.add(PodcastEpisodesCompanion.insert(
      podcastId: podcast,
      guid: guid,
      title: (r['title'] as String?) ?? guid,
      audioUrl: audio,
      publishedAt: Value(r['published_at'] as int?),
      durationMs: Value(r['duration_ms'] as int?),
      mimeType: Value(r['mime_type'] as String?),
      sizeBytes: Value(r['size_bytes'] as int?),
      description: Value(r['description'] as String?),
      trackId: Value(track),
      played: Value(played),
      playedAt: Value(playedAt),
    ));
  }
  await db.batch((b) => b.insertAll(db.podcastEpisodes, fresh));
  report.episodesAdded += fresh.length;
}

/// The hearts of the backup's episodes (F-1695), matched by feed address and guid (both unique). An episode known
/// here but never opened gets its row as a heart in the app would make it; an unknown one is skipped. A new heart
/// takes the backup's date; a merge never removes one nor moves its date.
Future<void> _episodeHearts(AppDatabase db, BackupDbData data, TablesMergeReport report) async {
  final hearted = {
    for (final t in data.tracks)
      if (isEpisodeRow(t['kind'], t['album_key']) && t['is_favorite'] == 1) t['id']: t,
  };
  if (hearted.isEmpty) return;
  final feeds = {for (final r in data.podcasts) r['id']: r['feed_url']};
  final podcasts = PodcastRepository(db);
  var restored = 0;
  for (final r in data.podcastEpisodes) {
    final backup = hearted[r['track_id']];
    final feed = feeds[r['podcast_id']], guid = r['guid'];
    if (backup == null || feed is! String || guid is! String) continue;
    final podcast = await podcasts.byFeedUrl(feed);
    final episode = podcast == null ? null : await podcasts.episodeByGuid(podcast.id, guid);
    final track = episode == null ? null : await podcasts.playableTrack(episode.id);
    if (track == null || track.kind != kEpisodeKind) continue;
    restored++;
    report.restoredHearts.add(((backup['title'] as String?) ?? '', backup['artist'] as String?));
    if (track.isFavorite) continue;
    await TrackWriteRepository(db).setFavorite(track.id, true);
    if (backup['favorited_at'] case final int at) {
      await (db.update(db.tracks)..where((t) => t.id.equals(track.id))).write(TracksCompanion(favoritedAt: Value(at)));
    }
  }
  if (restored < hearted.length) {
    AppLog.w('backup: ${hearted.length - restored} episode hearts skipped (episode unknown here)');
  }
}

Future<Set<String>> _coverNames(Directory dir) =>
    Isolate.run(() => dir.existsSync() ? {for (final f in dir.listSync()) p.basename(f.path)} : <String>{});

/// Old backups carry no portable cover list: the automatic cover is found by
/// the key the backup's row had, when its file came along.
Future<void> _covers(
  AppDatabase db,
  BackupDbData data,
  Map<int, int> tracks,
  Set<String> coverFiles,
  TablesMergeReport report,
) async {
  final wanted = <int, Map<String, Object?>>{}; // local id -> backup row
  for (final r in data.tracks) {
    final key = r['cover_key'] as String?;
    final local = tracks[r['id']];
    if (key != null && local != null && hasCoverFile(key, coverFiles.contains)) wanted[local] = r;
  }
  if (wanted.isEmpty) return;
  // Chunks: SQLite caps the variables of one statement (32766).
  final ids = wanted.keys.toList();
  final rows = await inChunks(ids, (c) => (db.select(db.tracks)..where((t) => t.id.isIn(c))).get());
  for (final t in rows) {
    if (t.hasCover || t.coverKey != null) continue;
    final r = wanted[t.id]!;
    await (db.update(db.tracks)..where((x) => x.id.equals(t.id))).write(TracksCompanion(
      coverKey: Value(r['cover_key'] as String?),
      hasCover: Value((r['has_cover'] as int? ?? 1) != 0), // a stream's thumbnail stays one
      coverSource: Value((r['cover_source'] as int?) ?? 0),
    ));
    report.coversLinked++;
  }
}
