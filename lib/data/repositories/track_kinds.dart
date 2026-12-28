import 'package:drift/drift.dart';

import '../../core/text_utils.dart' show computeAlbumKey;
import '../db/app_database.dart';

export '../../core/audio/queue_id.dart' show QueueId, TrackId;
import 'track_kinds.dart';

/// `tracks.kind` values. Library views filter [libraryRowSql] (files, and saved streams); history and stats
/// use [listenKinds]; a shadow row (a streamed track cached for playback) is
/// never shown in the library.
/// The column stays INTEGER: these values are stored, never change them (pinned by test/data/track_kind_values_test.dart).
const kMusicKind = 0;
const kEpisodeKind = 1;
const kStreamKind = 2;
const listenKinds = [kMusicKind, kStreamKind];

/// A file opened with «Apri con» from outside the library: [kEpisodeKind] too, told apart by its album key.
const kExternalAlbumPrefix = 'external|';

/// A podcast episode's row, not a file opened with «Apri con». No album key (an old backup): an episode.
bool isEpisodeRow(Object? kind, Object? albumKey) =>
    kind == kEpisodeKind && !(albumKey is String && albumKey.startsWith(kExternalAlbumPrefix));

extension TrackQueueId on Track {
  /// This track's id as a play-queue id (negative for an online entry, radio station or LAN source).
  QueueId get queueId => QueueId(id);
}

/// The library row of a podcast episode (the episode player, its skips and its notification).
bool isEpisodeTrack(Track? t) => t != null && t.id > 0 && isEpisodeRow(t.kind, t.albumKey);

/// A track that plays from the stream cache: a registry entry or a shadow row.
bool isStreamTrack(Track t) => t.queueId.isOnline || t.kind == kStreamKind;

/// An episode row (kind 1) with no file yet plays as a stream: its path is the
/// audio address (`http(s)://`), or `stream:<key>` for a YouTube Music one.
/// Downloading it later rewrites the path to the local file.
bool isRemoteEpisodePath(String path) =>
    isHttpAddress(path) || path.startsWith('stream:');

/// An `http://` or `https://` address, in any letter case (as `Uri.scheme` reads it).
bool isHttpAddress(String s) =>
    RegExp(r'^https?://', caseSensitive: false).hasMatch(s);

/// A row the library shows: a file on the device, or a streamed track the user saved (D-607).
/// [alias] is the table alias in the query, when it has one.
String libraryRowSql([String? alias, LibraryFilter filter = LibraryFilter.all]) {
  final a = alias == null ? '' : '$alias.';
  final device = '${a}kind = $kMusicKind';
  final stream = '(${a}kind = $kStreamKind AND ${a}saved = 1)';
  return switch (filter) {
    LibraryFilter.all => '($device OR $stream)',
    LibraryFilter.device => '($device)',
    LibraryFilter.stream => stream,
  };
}

/// Every distinct artist credit of the visible library, as column `a` (what `LibraryCredits` is built from).
String libraryCreditsSql() =>
    "SELECT DISTINCT COALESCE(artist, '') AS a FROM tracks WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql()}";

/// The filter on top of Brani, Album and Artisti (D-596): every library row, only the files, only the saved streams.
enum LibraryFilter { all, device, stream }

/// [libraryRowSql] on a loaded row.
bool isLibraryTrack(Track t) => t.kind == kMusicKind || (t.kind == kStreamKind && t.saved);

/// The drift form of [libraryRowSql].
Expression<bool> isLibraryRow($TracksTable t, [LibraryFilter filter = LibraryFilter.all]) {
  final device = t.kind.equals(kMusicKind);
  final stream = t.kind.equals(kStreamKind) & t.saved.equals(true);
  return switch (filter) {
    LibraryFilter.all => device | stream,
    LibraryFilter.device => device,
    LibraryFilter.stream => stream,
  };
}

/// The album key of a stream row (saved or shadow): the `stream|` prefix and no folder,
/// so it never joins a local album.
String streamAlbumKey({String? albumArtist, String? artist, String? album}) =>
    'stream|${computeAlbumKey(albumArtist: albumArtist, artist: artist, album: album, directory: '')}';

/// The one condition that keeps tracks excluded from the statistics (D-1047)
/// out of Statistics and Highlights. Not for «Riprendi» nor the Daylist.
const statsIncludedBareSql = 'exclude_from_stats = 0';
String statsIncludedSql([String? alias]) =>
    alias == null ? statsIncludedBareSql : '$alias.$statsIncludedBareSql';
