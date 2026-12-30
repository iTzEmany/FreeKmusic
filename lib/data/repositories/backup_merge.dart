import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/clock.dart';
import '../../core/text_utils.dart';
import '../../core/tags/tag_reader.dart' show splitGenres;
import '../backup/backup_db_reader.dart';
import '../backup/track_resolver.dart';
import '../backup/user_data.dart';
import 'stream_key.dart';
import '../db/app_database.dart';
import '../db/tables.dart' show TombstoneKind;
import 'artist_country_repository.dart';
import 'backup_merge_helpers.dart';
import 'backup_merge_tables.dart';
import 'artist_alias_repository.dart';
import 'artist_info_repository.dart';
import 'credits_repository.dart';
import 'favorite_collections_repository.dart';
import 'genre_pick_repository.dart';
import 'sync_tombstone_repository.dart';
import 'track_genre_repository.dart';
import 'track_kinds.dart';
import 'track_traits_repository.dart';
import 'track_trim.dart';
import 'trim_policy.dart';
import './stream_row_repository.dart';
import './cover_rows_repository.dart';
import './track_write_repository.dart';

class MergeReport {
  MergeReport();

  int recognized = 0;
  int favoritesAdded = 0;
  int playlistsCreated = 0;
  int playlistItemsSkipped = 0;
  int radiosAdded = 0;
  int followedArtistsAdded = 0;

  /// Custom themes of the backup left out because the list was full (set by the settings step).
  int themesDropped = 0;

  /// What came from the backup's database (history, smart playlists, podcasts).
  TablesMergeReport tables = TablesMergeReport();
  bool get backupDbUnreadable => tables.backupDbUnreadable;

  /// Takes the report of the database merge: a heart it restored is not «not found», unless a playlist
  /// still lacks that track.
  void addTables(TablesMergeReport t) {
    tables = t;
    notFound.removeWhere((m) {
      final key = (m.title, m.artist);
      return t.restoredHearts.contains(key) && !_skippedFromPlaylists.contains(key);
    });
  }

  /// (title, artist) of the playlist items left out.
  final _skippedFromPlaylists = <(String, String?)>{};

  /// Transliterations typed by hand in the backup, by id of the track here, for
  /// tracks whose lyrics are the backup's; the caller keeps the ones it has none for.
  final Map<int, String> romanizations = {};

  /// Ids here whose lyrics the backup marks as typed by hand, under the same
  /// condition as [romanizations].
  final Set<int> handWritten = {};

  /// The tracks the backup mentions that this library does not have.
  final List<MissingTrack> notFound = [];

  @override
  String toString() => 'MergeReport($recognized recognized, ${notFound.length} not found, '
      '$favoritesAdded favourites, $playlistsCreated playlists)';
}

/// A track of the backup this library lacks.
class MissingTrack {
  const MissingTrack({required this.title, this.artist});
  final String title;
  final String? artist;

  @override
  String toString() => 'MissingTrack($title, $artist)';
}

bool _blank(String? s) => s == null || s.trim().isEmpty;

/// Merges [data] into this library in one transaction and deletes nothing:
/// a favourite is added (never removed), a hand edit applies only to a track
/// the user has not edited here, lyrics fill only empty fields, plays keep the
/// highest count and the latest date. A playlist already here (same uuid, or same
/// name and tracks) gets the missing tracks appended; a saved radio station
/// already here (same id, or for a hand-typed address the same stream URL) is kept
/// as it is, the others are added at the end in the backup's order; another one with a taken
/// name is created as «(ripristinata)». A followed artist is matched by its YouTube Music id: new ones are
/// added (never checked, so the first round stores their releases as seen), the ones here stay as they are, except
/// that an artist followed by hand in the backup becomes followed by hand here too. Imports are not merged (they depend
/// on the other device's downloads).
/// A hand-set cover (`coverSource`/`coverKey`) is taken only if its file is in
/// [coversDir] and the track has no hand-set cover of its own (source 1 or 2).
/// [backup], the rows of the backup's database, tells which entries are episodes: they are never matched
/// to a song (their hearts are [mergeBackupTables]').
Future<MergeReport> mergeUserData(AppDatabase db, UserData data, TrackResolver resolver,
    {Directory? coversDir, BackupDbData? backup}) {
  final report = MergeReport();
  final streamRows = StreamRowRepository(db);
  final coverRows = CoverRowsRepository(db);
  final trackWrites = TrackWriteRepository(db);
  // One entry per missing track, whether it comes from the tracks or from a playlist.
  final missingSeen = <String>{};
  void missing(TrackRef r) {
    final rel = r.relPath ?? '';
    var title = r.title;
    if (title.trim().isEmpty && (r.artist ?? '').trim().isEmpty) {
      if (rel.isEmpty) return;
      title = p.basenameWithoutExtension(rel);
    }
    final key = rel.isNotEmpty ? rel : '${r.title}|${r.artist ?? ''}'.toLowerCase();
    if (missingSeen.add(key)) report.notFound.add(MissingTrack(title: title, artist: r.artist));
  }

  final episodes = backup?.episodePlaces ?? const <(String?, String?)>{};
  bool isEpisode(TrackRef r) => r.streamKey == null && episodes.contains((r.folder, r.relPath));

  return db.transaction(() async {
    final traits = TrackTraitsRepository(db);
    final genreRepo = TrackGenreRepository(db);
    final newFavorites = <int>[]; // hearts go through setFavoriteMany: dated, and the favoriteStream tombstone goes
    for (final u in data.tracks) {
      final key = u.ref.streamKey;
      if (u.saved && key != null && isStreamKey(key)) {
        // A streamed track has no file to find. The one door for streamed rows groups it with the saved tracks of its
        // album and dates it with the backup's date (out of «recent»). A merge is a gesture of the user: it counts
        // as now, so it brings back what was removed here. Only a deletion from a clock ahead of this one stops it,
        // and then no row is made nor counted.
        final done = await streamRows.ingestStream(
          streamResultOf(
            key,
            title: u.ref.title,
            artist: u.ref.artist,
            album: u.album,
            durationMs: u.ref.durationMs,
            albumId: u.albumBrowseId,
          ),
          at: nowMs(),
          date: u.addedAt,
        );
        if (done == null) continue;
      }
      // A streamed track that is only hearted: its shadow row is made here.
      final id = isEpisode(u.ref)
          ? null
          : key == null
          ? resolver.resolve(u.ref)
          : await _resolveItem(streamRows, resolver, u.ref);
      if (id == null) {
        if (!u.measureOnly) missing(u.ref);
        continue;
      }
      final t = await (db.select(db.tracks)..where((r) => r.id.equals(id))).getSingleOrNull();
      if (t == null) continue;
      if (!u.measureOnly) report.recognized++;
      if (u.measure case final measure?) await _takeMeasure(db, traits, t, measure);
      // Newest wins, «back to automatic» included.
      if (u.manual case final manual?) await traits.applyManual(id, manual);
      var upd = const TracksCompanion();
      if (u.favorite && !t.isFavorite) {
        newFavorites.add(id);
        report.favoritesAdded++;
      }
      final e = u.edit;
      if (e != null && !t.userEdited) {
        final artist = _blankToNullTrim(e.artist), album = _blankToNullTrim(e.album);
        final albumArtist = _blankToNullTrim(e.albumArtist);
        final isStream = t.kind == kStreamKind;
        final newKey = isStream
            ? streamAlbumKey(albumArtist: albumArtist, artist: artist, album: album)
            : computeAlbumKey(albumArtist: albumArtist, artist: artist, album: album, directory: p.dirname(t.path));
        // A row with an album pick leaves it behind when the edit moves it to another album.
        await coverRows.settleMovedCover(t, newKey);
        upd = upd.copyWith(
          title: Value(e.title.trim()),
          artist: Value(artist),
          album: Value(album),
          albumArtist: Value(albumArtist),
          year: Value(e.year),
          trackNumber: Value(e.trackNumber),
          genre: Value(_blankToNullTrim(e.genre)),
          albumKey: Value(newKey),
          userEdited: const Value(true),
        );
        if (e.title.trim() != t.title || artist != t.artist || album != t.album) {
          await GenrePickRepository(db).forgetSongs([id]);
        }
      }
      if (_blank(t.lyricsPlain) && !_blank(u.lyricsPlain)) upd = upd.copyWith(lyricsPlain: Value(u.lyricsPlain));
      if (_blank(t.lyricsSynced) && !_blank(u.lyricsSynced)) upd = upd.copyWith(lyricsSynced: Value(u.lyricsSynced));
      if (_blank(t.curiosities) && !_blank(u.curiosities)) upd = upd.copyWith(curiosities: Value(u.curiosities));
      // Only for the text it was written for: the one here equals the backup's, or came from it just now.
      final plainHere = upd.lyricsPlain.present ? upd.lyricsPlain.value : t.lyricsPlain;
      final syncedHere = upd.lyricsSynced.present ? upd.lyricsSynced.value : t.lyricsSynced;
      final sameText =
          (plainHere ?? '') == (u.lyricsPlain ?? '') &&
          (syncedHere ?? '') == (u.lyricsSynced ?? '');
      if (!_blank(u.romanization) && sameText) {
        report.romanizations[id] = u.romanization!;
      }
      if (u.handWritten && sameText) report.handWritten.add(id);
      // Conflict rule (also used by the sync, D-1077): last write wins. The side with the newer `excludeFromStatsAt`
      // decides, a re-admit included; a missing date is older than any (a v29 backup has none and reads as «not excluded»
      // without a date: it changes nothing; an excluded entry without a date only fills a track never dated here).
      if (u.excludeFromStats || u.excludeFromStatsAt != null) {
        final incoming = u.excludeFromStatsAt ?? 0, here = t.excludeFromStatsAt ?? -1;
        // A tie with different flags: «excluded» wins, so two devices that changed it in the same ms converge.
        if ((incoming > here || (incoming == here && u.excludeFromStats)) && u.excludeFromStats != t.excludeFromStats) {
          upd = upd.copyWith(
            excludeFromStats: Value(u.excludeFromStats),
            excludeFromStatsAt: u.excludeFromStatsAt == null ? const Value.absent() : Value(u.excludeFromStatsAt),
          );
        }
      }
      // Trim: same last-write-wins as above; a removal is a trim with no points. Equal dates change nothing.
      final tr = u.trim;
      if (tr != null && tr.updatedAt > (t.trimUpdatedAt ?? -1)) {
        final removal = tr.startMs == null && tr.endMs == null;
        // Another file (the backup's ref lasted another time): the points would cut the wrong part (R-395).
        final other = u.ref.durationMs > 0 && t.durationMs > 0 && (u.ref.durationMs - t.durationMs).abs() > TrimPolicy.toleranceMs;
        final err = removal
            ? null
            : t.kind == kEpisodeKind
                ? TrimError.episode
                : other
                    ? 'another file'
                    : checkTrim(tr.startMs, tr.endMs, t.durationMs);
        if (removal && tr.updatedAt == 0) {
          // An undated removal says nothing.
        } else if (err != null) {
          AppLog.w('backup: trim of "${t.title}" skipped ($err)');
        } else {
          upd = upd.copyWith(trimStartMs: Value(tr.startMs), trimEndMs: Value(tr.endMs), trimUpdatedAt: Value(tr.updatedAt));
        }
      }
      if (u.playCount > t.playCount) upd = upd.copyWith(playCount: Value(u.playCount));
      final last = u.lastPlayedAt;
      if (last != null && (t.lastPlayedAt == null || last > t.lastPlayedAt!)) {
        upd = upd.copyWith(lastPlayedAt: Value(last));
      }
      final ck = u.coverKey;
      if (ck != null && t.coverSource == 0 && _coverFileExists(coversDir, ck)) {
        // An automatic cover (source 0) only fills a track that has none; a hand one replaces the automatic.
        if (u.coverSource > 0) {
          upd = upd.copyWith(coverSource: Value(u.coverSource), coverKey: Value(ck), hasCover: const Value(true));
        } else if (t.coverKey == null && !t.hasCover) {
          // A stream's automatic key may be a thumbnail: only the backup's own word makes it real (old backups: no).
          upd = upd.copyWith(coverKey: Value(ck), hasCover: Value(t.kind != kStreamKind || u.hasCover));
        }
      }
      await (db.update(db.tracks)..where((r) => r.id.equals(id))).write(upd);
      // A hand edit here sets the genres from its text; otherwise the backup's only fill a track that has none.
      if (upd.userEdited.present) {
        // The backup's own list wins when it starts with the genre written by hand.
        final text = splitGenres([e!.genre]);
        final same = u.genres.isNotEmpty && text.isNotEmpty && u.genres.first.toLowerCase() == text.first.toLowerCase();
        await genreRepo.replace(id, same ? u.genres : text);
      } else if (u.genres.isNotEmpty && (await genreRepo.of(id)).isEmpty) {
        await genreRepo.replace(id, u.genres);
      }
      if (u.credits.isNotEmpty || u.details != null) {
        await CreditsRepository(db).saveIfNone(id, u.credits, u.details);
      }
    }

    await trackWrites.setFavoriteMany(newFavorites, true);

    final local = await db.select(db.playlists).get();
    final names = {for (final p in local) p.name};
    final uuids = {for (final p in local) if (p.uuid != null) p.uuid!};
    final byUuid = {for (final p in local) if (p.uuid != null) p.uuid!: p};
    final links = await db.select(db.playlistTracks).get();
    final tracksOf = <int, List<PlaylistTrack>>{};
    for (final l in links) {
      (tracksOf[l.playlistId] ??= []).add(l);
    }
    for (final pl in data.playlists) {
      final ids = <int>[];
      final seen = <int>{};
      for (final ref in pl.items) {
        final id = isEpisode(ref) ? null : await _resolveItem(streamRows, resolver, ref);
        if (id == null) {
          report.playlistItemsSkipped++;
          report._skippedFromPlaylists.add((ref.title, ref.artist));
          missing(ref);
        } else if (seen.add(id)) {
          ids.add(id);
        }
      }

      // Same playlist = same uuid; without a uuid, same name and same tracks.
      Playlist? same = pl.uuid == null ? null : byUuid[pl.uuid];
      if (same == null && pl.uuid == null) {
        for (final c in local) {
          final have = {for (final l in tracksOf[c.id] ?? const <PlaylistTrack>[]) l.trackId};
          // A copy made by an earlier merge of this backup is «name (ripristinata N)».
          final sameName = isRestoredCopyOf(c.name, pl.name);
          if (sameName && have.length == seen.length && have.containsAll(seen)) {
            same = c;
            break;
          }
        }
      }
      if (same != null) {
        final existing = tracksOf[same.id] ?? const <PlaylistTrack>[];
        final have = {for (final l in existing) l.trackId};
        var position = existing.fold<int>(-1, (m, l) => l.position > m ? l.position : m) + 1;
        for (final id in ids) {
          if (have.add(id)) {
            await db.into(db.playlistTracks).insert(
                PlaylistTracksCompanion.insert(playlistId: same.id, trackId: id, position: position++));
          }
        }
        continue;
      }

      final name = restoredName(pl.name, names);
      names.add(name);
      // A copy keeps the backup's uuid only when it is free, so the next merge
      // of the same backup recognises it instead of copying again.
      final keepUuid = pl.uuid != null && !uuids.contains(pl.uuid);
      final playlistId = await db.into(db.playlists).insert(PlaylistsCompanion.insert(
          name: name,
          createdAt: pl.createdAt,
          coverKey: Value(pl.coverKey),
          uuid: keepUuid ? Value(pl.uuid) : const Value.absent()));
      if (keepUuid) {
        uuids.add(pl.uuid!);
        await SyncTombstoneRepository(db).clear(TombstoneKind.playlist, pl.uuid!);
      }
      var position = 0;
      for (final id in ids) {
        await db.into(db.playlistTracks).insert(
            PlaylistTracksCompanion.insert(playlistId: playlistId, trackId: id, position: position++));
      }
      report.playlistsCreated++;
    }
    await _mergeRadios(db, data.radios, report);
    await _mergeFollowedArtists(db, data.followedArtists, report);
    await _mergeArtistCountries(db, data.artistCountries);
    await _mergeArtistAliases(db, data);
    await _mergeArtistImages(db, data.artistImages, coversDir);
    await _mergeFavoriteCollections(db, data.favoriteCollections);
    return report;
  });
}

/// The measure belongs to one file: taken only for a library song with the same size and date, by the current
/// measure, and never over a measure here that is still valid.
Future<void> _takeMeasure(AppDatabase db, TrackTraitsRepository traits, Track t, TrackMeasureData m) async {
  if (t.kind != kMusicKind || m.version != kMeasureVersion || m.size != t.sizeBytes || m.mtime != t.mtimeMs) return;
  final here = await (db.select(db.trackTraitsTable)..where((r) => r.trackId.equals(t.id))).getSingleOrNull();
  if (here != null &&
      here.measuredSize == t.sizeBytes &&
      here.measuredMtime == t.mtimeMs &&
      (here.measureVersion ?? 0) >= kMeasureVersion) {
    return;
  }
  final song = (id: t.id, path: t.path, sizeBytes: t.sizeBytes, mtimeMs: t.mtimeMs);
  if (m.error case final error?) {
    await traits.saveMeasureError(song, error);
  } else {
    await traits.saveMeasure(song, bpm: m.bpm, intensity: m.intensity!);
  }
}

/// The local track of a playlist item. A streamed one (D-524) has no file to find: its
/// shadow row is created here when it is missing.
Future<int?> _resolveItem(StreamRowRepository tracks, TrackResolver resolver, TrackRef ref) async {
  final key = ref.streamKey;
  if (key == null) return resolver.resolve(ref);
  if (!isStreamKey(key)) {
    AppLog.w('backup: playlist item with a malformed stream key skipped: $key');
    return null;
  }
  await tracks.ensureStreamRow(
    streamResultOf(key, title: ref.title, artist: ref.artist, durationMs: ref.durationMs),
  );
  // Null when an episode already has that path: it is not a track for a playlist.
  return (await tracks.streamRow(key))?.id;
}

bool _coverFileExists(Directory? dir, String key) =>
    dir != null &&
    hasCoverFile(key, (n) => File(p.join(dir.path, n)).existsSync());

String? _blankToNullTrim(String? s) => _blank(s) ? null : s!.trim();

Future<void> _mergeRadios(AppDatabase db, List<RadioData> radios, MergeReport report) async {
  if (radios.isEmpty) return;
  final have = await db.select(db.radioStations).get();
  final ids = {for (final r in have) r.stationId};
  final urls = {for (final r in have) r.streamUrl};
  var position = have.fold<int>(-1, (m, r) => r.position > m ? r.position : m) + 1;
  for (final r in radios) {
    if (r.stationId.isEmpty || r.streamUrl.isEmpty) continue;
    if (ids.contains(r.stationId) || (r.isManual && urls.contains(r.streamUrl))) continue;
    ids.add(r.stationId);
    urls.add(r.streamUrl);
    await db.into(db.radioStations).insert(RadioStationsCompanion.insert(
          stationId: r.stationId,
          name: r.name,
          streamUrl: r.streamUrl,
          homepage: Value(r.homepage),
          faviconUrl: Value(r.faviconUrl),
          countryCode: Value(r.countryCode),
          state: Value(r.state),
          tags: Value(r.tags),
          codec: Value(r.codec),
          bitrate: Value(r.bitrate),
          hls: Value(r.hls),
          position: position++,
          addedAt: r.addedAt == null ? const Value.absent() : Value(r.addedAt!),
          lastPlayedAt: Value(r.lastPlayedAt),
        ));
    report.radiosAdded++;
  }
}

Future<void> _mergeFollowedArtists(
    AppDatabase db, List<FollowedArtistData> artists, MergeReport report) async {
  if (artists.isEmpty) return;
  final have = {for (final a in await db.select(db.followedArtists).get()) a.ytmId: a};
  final added = <String>{};
  for (final a in artists) {
    if (a.ytmId.isEmpty || a.name.isEmpty) continue;
    final local = have[a.ytmId];
    if (local == null) {
      if (added.contains(a.ytmId)) continue;
      await db.into(db.followedArtists).insert(FollowedArtistsCompanion.insert(
            ytmId: a.ytmId,
            name: a.name,
            thumbUrl: Value(a.thumbUrl),
            origin: Value(a.origin),
            excluded: Value(a.excluded),
            muted: Value(a.muted),
          ));
      added.add(a.ytmId);
      report.followedArtistsAdded++;
    } else if (a.origin == 0 && !a.excluded && (local.origin != 0 || local.excluded)) {
      await (db.update(db.followedArtists)..where((r) => r.ytmId.equals(a.ytmId)))
          .write(const FollowedArtistsCompanion(origin: Value(0), excluded: Value(false)));
    }
  }
}

/// New artists are added; for one already here a found country beats «not found», else the more recent check wins.
Future<void> _mergeArtistCountries(AppDatabase db, List<ArtistCountryData> items) async {
  if (items.isEmpty) return;
  final have = {for (final c in await db.select(db.artistCountries).get()) c.artistKey: c};
  final repo = ArtistCountryRepository(db);
  for (final c in items) {
    if (c.artistKey.isEmpty) continue;
    final local = have[c.artistKey];
    // Not an ISO alpha-2 code: counts as «not found».
    final up = c.country?.toUpperCase();
    final country = up != null && RegExp(r'^[A-Z]{2}$').hasMatch(up) ? up : null;
    // A found country beats «not found» whatever the dates; between equals the more recent wins.
    if (local != null) {
      final localFound = local.country != null;
      if (localFound != (country != null) ? localFound : local.checkedAt >= c.checkedAt) continue;
    }
    await repo.upsert(c.artistKey, country: country, source: c.source, checkedAtMs: c.checkedAt);
    have[c.artistKey] = ArtistCountry(artistKey: c.artistKey, country: country, source: c.source, checkedAt: c.checkedAt);
  }
}

/// A backup alias is applied through the repository, so it resolves to the main profile
/// and never makes a chain; a profile already in a group here keeps the local choice.
/// A "different" pair is kept unless both profiles are in the same group here.
Future<void> _mergeArtistAliases(AppDatabase db, UserData data) async {
  if (data.artistAliases.isEmpty && data.artistNotSame.isEmpty) return;
  final repo = ArtistAliasRepository(db);
  for (final a in data.artistAliases) {
    if (a.aliasId.isEmpty || a.mainId.isEmpty || a.aliasId == a.mainId) continue;
    // The local choice wins: the alias is applied only if its profile is alone here and
    // no profile of the target group was said to be different from it.
    if ((await repo.groupOf(a.aliasId)).length > 1) continue;
    var different = false;
    for (final x in await repo.groupOf(a.mainId)) {
      different = different || await repo.isNotSame(x, a.aliasId);
    }
    if (different) continue;
    await repo.merge(a.mainId, a.aliasId, createdAt: a.createdAt);
  }
  for (final pair in data.artistNotSame) {
    if (pair[0].isEmpty || pair[1].isEmpty || await repo.mainOf(pair[0]) == await repo.mainOf(pair[1])) continue;
    try {
      await repo.markNotSame(pair[0], pair[1]);
    } on Object catch (e, st) {
      AppLog.w('backup: "different" pair skipped', e, st);
    }
  }
}

/// Union by (kind, key): a favourite already here is left alone. A playlist favourite is
/// kept only if that uuid exists here (the playlist merge keeps the backup's uuid when free).
Future<void> _mergeFavoriteCollections(AppDatabase db, List<FavoriteCollectionData> items) async {
  if (items.isEmpty) return;
  final repo = FavoriteCollectionsRepository(db);
  final uuids = {for (final p in await db.select(db.playlists).get()) ?p.uuid};
  for (final f in items) {
    if (f.kind == 'playlist' && !uuids.contains(f.key)) continue;
    await repo.add(f.kind, f.key, addedAt: f.addedAt);
  }
}

/// A hand-set artist image is taken only if its file came with the backup and the
/// artist has none here (idempotent: a second merge finds it already set).
Future<void> _mergeArtistImages(AppDatabase db, List<ArtistImageData> items, Directory? coversDir) async {
  if (items.isEmpty) return;
  final repo = ArtistInfoRepository(db);
  final have = await repo.images();
  for (final a in items) {
    if (a.artistKey.isEmpty || have.containsKey(a.artistKey) || !_coverFileExists(coversDir, a.coverKey)) continue;
    await repo.setImage(a.artistKey, a.coverKey);
  }
}
