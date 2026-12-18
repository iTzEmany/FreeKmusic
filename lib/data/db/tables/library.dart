import 'package:drift/drift.dart';

import '../../../core/clock.dart';
import '../../../core/uuid.dart';

@TableIndex(name: 'tracks_album_key', columns: {#albumKey})
@TableIndex(name: 'tracks_artist', columns: {#artist})
@TableIndex(name: 'tracks_favorite', columns: {#isFavorite})
@TableIndex(name: 'tracks_isrc', columns: {#isrc})
@TableIndex(name: 'tracks_kind', columns: {#kind})
@TableIndex(name: 'tracks_missing', columns: {#missing})
@TableIndex(name: 'tracks_title', columns: {#title})
class Tracks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get path => text().unique()();
  IntColumn get folderId => integer().nullable()();
  TextColumn get title => text()();
  TextColumn get artist => text().nullable()();
  TextColumn get albumArtist => text().nullable()();
  TextColumn get album => text().nullable()();
  TextColumn get albumKey => text()();
  IntColumn get trackNumber => integer().nullable()();
  IntColumn get discNumber => integer().nullable()();
  IntColumn get year => integer().nullable()();
  TextColumn get genre => text().nullable()();
  IntColumn get durationMs => integer().withDefault(const Constant(0))();
  TextColumn get format => text()();
  IntColumn get sampleRateHz => integer().nullable()();
  IntColumn get bitDepth => integer().nullable()();
  IntColumn get bitrateKbps => integer().nullable()();
  IntColumn get channels => integer().nullable()();
  IntColumn get sizeBytes => integer()();
  IntColumn get mtimeMs => integer()();
  BoolColumn get hasCover => boolean().withDefault(const Constant(false))();
  TextColumn get coverKey => text().nullable()();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  TextColumn get lyricsPlain => text().nullable()();
  TextColumn get lyricsSynced => text().nullable()();
  TextColumn get curiosities => text().nullable()();
  IntColumn get enrichStatus => integer().withDefault(const Constant(0))();
  BoolColumn get userEdited => boolean().withDefault(const Constant(false))();
  BoolColumn get missing => boolean().withDefault(const Constant(false))();

  /// Hidden by the user (a duplicate that was merged away). Unlike `missing`
  /// the scanner never clears it; «Brani nascosti» does.
  BoolColumn get ignored => boolean().withDefault(const Constant(false))();

  /// 0 music · 1 a downloaded podcast episode. 2 a shadow row (streamed track). Library views
  /// filter `libraryRowSql` (kind 0, or kind 2 with `saved`): episodes and unsaved shadow rows never show
  /// up in the library. Playlists hold kind 0 and 2.
  IntColumn get kind => integer().withDefault(const Constant(0))();

  /// A shadow row (kind 2) the user saved to the library: it shows in the library views (D-607).
  BoolColumn get saved => boolean().withDefault(const Constant(false))();
  TextColumn get sha256 => text().nullable()();
  IntColumn get addedAt => integer()();
  IntColumn get playCount => integer().withDefault(const Constant(0))();
  RealColumn get replayGainDb => real().nullable()();

  /// «Riprendi da qui»: where a long track (≥ 20 min) was left; null = none.
  IntColumn get resumePositionMs => integer().nullable()();
  IntColumn get lastPlayedAt => integer().nullable()();

  /// International Standard Recording Code; never overwritten once set.
  TextColumn get isrc => text().nullable()();

  /// 0 automatic · 1 chosen by hand for the album · 2 chosen by hand for the track.
  IntColumn get coverSource => integer().withDefault(const Constant(0))();

  /// YouTube Music `browseId` of the album a saved stream row came from (D-675): opens the whole
  /// album from the library page. Null on local rows and on rows saved without an album page.
  TextColumn get albumBrowseId => text().nullable()();

  /// When the heart was put on (ms; v24, D-708); null = never set. Lets «latest wins» apply to the heart in a sync.
  IntColumn get favoritedAt => integer().nullable()();

  /// YouTube video id kept when the file came from a download (v25, D-713): lets a shared link point at the video.
  /// Null on files that came from elsewhere and on rows downloaded before v25; not part of the sync.
  TextColumn get videoId => text().nullable()();

  /// «Rimuovi cartella» hid it (v29, D-882): out of the library views until its folder is added again.
  /// Distinct from `missing` (file not found); the removal also sets `missing` so a 1.9.0 shows it as missing.
  BoolColumn get hiddenByFolder => boolean().withDefault(const Constant(false))();

  /// Out of the statistics and Highlights (v30, D-1047); the listens stay recorded. Travels in backups and syncs.
  BoolColumn get excludeFromStats => boolean().withDefault(const Constant(false))();

  /// When the flag was last changed by the user (epoch ms, also a re-admit); null = never. Last write wins in a
  /// backup merge and a sync (D-1077).
  IntColumn get excludeFromStatsAt => integer().nullable()();

  /// Play only from here (v31, D-1062; ms of the file); null = from the start. The file is never touched.
  IntColumn get trimStartMs => integer().nullable()();

  /// Play only up to here (ms of the file); null = to the end of the file.
  IntColumn get trimEndMs => integer().nullable()();

  /// When the user last changed the trim (epoch ms, also a clear); null = never.
  IntColumn get trimUpdatedAt => integer().nullable()();
}

class Folders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get path => text().unique()();
  IntColumn get addedAt => integer()();
  TextColumn get label => text().nullable()();
}

@TableIndex(name: 'playlists_uuid', columns: {#uuid}, unique: true)
class Playlists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get createdAt => integer()();

  /// Identity of the playlist across devices (schema v10): the same on every
  /// device it is synced to. Nullable only because the migration adds the
  /// column before filling it; every new row gets one.
  TextColumn get uuid => text().nullable().clientDefault(newUuid)();

  /// Epoch ms of the last change to its name, cover, tracks or order: «last
  /// change wins» when playlists are synced.
  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).clientDefault(nowMs)();

  /// File name inside the covers folder; null = use the first track's cover.
  TextColumn get coverKey => text().nullable()();
}

@TableIndex(name: 'playlist_tracks_track', columns: {#trackId})
class PlaylistTracks extends Table {
  IntColumn get playlistId =>
      integer().references(Playlists, #id, onDelete: KeyAction.cascade)();
  IntColumn get trackId =>
      integer().references(Tracks, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();

  @override
  Set<Column> get primaryKey => {playlistId, trackId};
}

/// One listen: a track that played past the «counts as played» threshold.
/// The history starts empty (nothing is invented from `play_count`).
// Covering: a recap can group a year of listens by track from the index alone.
@TableIndex(name: 'plays_track', columns: {#trackId, #playedAt, #msPlayed})
@TableIndex(name: 'plays_at', columns: {#playedAt})
class Plays extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get trackId =>
      integer().references(Tracks, #id, onDelete: KeyAction.cascade)();

  /// Epoch ms of the moment it counted as played.
  IntColumn get playedAt => integer()();

  /// Time really spent playing it (seeks do not count); grows until the
  /// track changes.
  IntColumn get msPlayed => integer().withDefault(const Constant(0))();

  /// `PlayContextKind.index` of where it was started from, if known.
  IntColumn get context => integer().nullable()();
  TextColumn get contextName => text().nullable()();

  /// Uuid of the playlist it was started from (v29, F-313): «Riprendi» survives a rename. Null on older plays.
  TextColumn get contextUuid => text().nullable()();
}

/// A playlist defined by rules (text in the rule language), computed live.
class SmartPlaylists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get rules => text()();

  /// `SortOption` name, or `random`; null = the default order.
  TextColumn get sort => text().nullable()();
  IntColumn get limitCount => integer().nullable()();
  IntColumn get createdAt => integer()();
}

/// The user's own labels for tracks (distinct from the file tags).
class UserTags extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name =>
      text().customConstraint('NOT NULL UNIQUE COLLATE NOCASE')();

  /// Index of one of the eight accent tokens; null = none.
  IntColumn get color => integer().nullable()();
}

class TrackTags extends Table {
  IntColumn get trackId =>
      integer().references(Tracks, #id, onDelete: KeyAction.cascade)();
  IntColumn get tagId =>
      integer().references(UserTags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {trackId, tagId};
}

/// A credit (writer, producer, ...) of a track, from an online source.
@TableIndex(name: 'track_credits_name_key', columns: {#nameKey})
@DataClassName('TrackCreditRow')
class TrackCredits extends Table {
  IntColumn get trackId =>
      integer().references(Tracks, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  TextColumn get nameKey => text()();
  TextColumn get role => text()();
  TextColumn get source => text()();

  @override
  Set<Column> get primaryKey => {trackId, nameKey, role};
}

/// Every genre of a track (D-390), in tag order; `tracks.genre` stays the first.
@TableIndex(name: 'track_genres_genre', columns: {#genre})
@DataClassName('TrackGenreRow')
class TrackGenres extends Table {
  IntColumn get trackId =>
      integer().references(Tracks, #id, onDelete: KeyAction.cascade)();

  /// Trimmed, as in the tag; compared ignoring case (the index too).
  TextColumn get genre => text().customConstraint('NOT NULL COLLATE NOCASE')();
  IntColumn get position => integer()();

  @override
  Set<Column> get primaryKey => {trackId, position};
}

/// Enrichment state of a track; the *_none_at columns hold when a part was
/// searched and not found (retried after 30 days).
class TrackEnrich extends Table {
  IntColumn get trackId =>
      integer().references(Tracks, #id, onDelete: KeyAction.cascade)();
  TextColumn get details => text().nullable()();
  IntColumn get deezerId => integer().nullable()();
  TextColumn get mbid => text().nullable()();
  IntColumn get metaNoneAt => integer().nullable()();
  IntColumn get lyricsNoneAt => integer().nullable()();
  IntColumn get syncedNoneAt => integer().nullable()();
  IntColumn get curioNoneAt => integer().nullable()();
  IntColumn get creditsNoneAt => integer().nullable()();
  BoolColumn get lyricsByUser => boolean().withDefault(const Constant(false))();

  /// Null = unknown; true = instrumental (no lyrics to look for).
  BoolColumn get instrumental => boolean().nullable()();

  @override
  Set<Column> get primaryKey => {trackId};
}

/// The user's own decisions about a track (v29, F-306): before in the preferences, keyed by id, so they did not follow
/// merges, downloads or deletions. Gone with the track.
@DataClassName('TrackUserMark')
class TrackUserMarks extends Table {
  @override
  String get tableName => 'track_user_marks';

  IntColumn get trackId => integer().references(Tracks, #id, onDelete: KeyAction.cascade)();

  /// Transliteration typed by hand, one line per lyrics line (`manualRomanization`).
  TextColumn get romanization => text().nullable()();
  BoolColumn get lyricsHandWritten => boolean().withDefault(const Constant(false))();
  BoolColumn get lyricsUnsynced => boolean().withDefault(const Constant(false))();
  BoolColumn get reviewDismissed => boolean().withDefault(const Constant(false))();
  BoolColumn get reviewChecked => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {trackId};
}

/// «Non sono duplicati» by pair (v29, F-306): a group is dismissed while all its pairs are here. [trackA] < [trackB].
@TableIndex(name: 'not_duplicate_pairs_b', columns: {#trackB})
@DataClassName('NotDuplicatePair')
class NotDuplicatePairs extends Table {
  @override
  String get tableName => 'not_duplicate_pairs';

  IntColumn get trackA => integer().references(Tracks, #id, onDelete: KeyAction.cascade)();
  IntColumn get trackB => integer().references(Tracks, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {trackA, trackB};

  @override
  List<String> get customConstraints => ['CHECK (track_a < track_b)'];
}
