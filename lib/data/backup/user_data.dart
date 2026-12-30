import '../../core/app_log.dart';
import '../../core/share/track_ref.dart';
import '../manual_traits.dart';
import 'collection_data.dart';
import '../../core/online/credits.dart';

export '../../core/share/track_ref.dart' show TrackRef, kMaxKeyLength;
import 'track_trim_data.dart';
export 'track_trim_data.dart';
import 'track_traits_data.dart';
export '../manual_traits.dart' show ManualTraits;
export 'collection_data.dart' hide nonNull;
export 'track_traits_data.dart';

/// A backup restore never fails for one bad entry: a malformed ref is skipped and logged (no length caps: the
/// app wrote the backup from uncapped tags).
TrackRef? _refOrLog(Object? j) {
  final r = TrackRef.tryParse(j, capped: false);
  if (r == null) AppLog.w('backup: malformed track ref skipped');
  return r;
}

/// One backup track entry, or null (logged) when it is not a map, its ref is bad or a nested field breaks.
TrackUserData? _trackOrLog(Object? t) {
  if (t is! Map<String, dynamic>) {
    AppLog.w('backup: track entry is not a map, skipped');
    return null;
  }
  if (_refOrLog(t['ref']) == null) return null;
  try {
    return TrackUserData.fromJson(t);
  } on Object catch (e) {
    AppLog.w('backup: malformed track entry skipped: $e');
    return null;
  }
}

/// Portable user data: everything the user created, with tracks referenced by
/// relative path + title/artist/duration instead of the local DB id.
const kUserDataFormat = 1;

/// Title and tags the user changed by hand (`userEdited`).
class TrackEditData {
  const TrackEditData({
    required this.title,
    this.artist,
    this.album,
    this.albumArtist,
    this.year,
    this.trackNumber,
    this.genre,
  });

  final String title;
  final String? artist, album, albumArtist, genre;
  final int? year, trackNumber;

  Map<String, Object?> toJson() => nonNull({
        'title': title,
        'artist': artist,
        'album': album,
        'albumArtist': albumArtist,
        'year': year,
        'trackNumber': trackNumber,
        'genre': genre,
      });

  factory TrackEditData.fromJson(Map<String, dynamic> j) => TrackEditData(
        title: j['title'] as String? ?? '',
        artist: j['artist'] as String?,
        album: j['album'] as String?,
        albumArtist: j['albumArtist'] as String?,
        year: (j['year'] as num?)?.toInt(),
        trackNumber: (j['trackNumber'] as num?)?.toInt(),
        genre: j['genre'] as String?,
      );
}

class TrackUserData {
  const TrackUserData({
    required this.ref,
    this.favorite = false,
    this.saved = false,
    this.album,
    this.addedAt,
    this.albumBrowseId,
    this.edit,
    this.lyricsPlain,
    this.lyricsSynced,
    this.curiosities,
    this.romanization,
    this.handWritten = false,
    this.playCount = 0,
    this.lastPlayedAt,
    this.credits = const [],
    this.details,
    this.genres = const [],
    this.coverSource = 0,
    this.hasCover = false,
    this.coverKey,
    this.excludeFromStats = false,
    this.excludeFromStatsAt,
    this.trim,
    this.measure,
    this.manual,
  });

  final TrackRef ref;
  final bool favorite;

  /// A streamed track the user saved to the library (absent in older backups = false).
  final bool saved;

  /// Album and date added of a saved stream row (absent otherwise and in older backups).
  final String? album;
  final int? addedAt;

  /// The online album page of a saved stream row (absent otherwise and in older backups).
  final String? albumBrowseId;
  final TrackEditData? edit;
  final String? lyricsPlain, lyricsSynced, curiosities;

  /// Transliteration typed by hand (absent in older backups).
  final String? romanization;

  /// The lyrics were typed by the user (absent in older backups = false).
  final bool handWritten;
  final int playCount;
  final int? lastPlayedAt;

  /// Enrichment: written only when the track has them.
  final List<TrackCredit> credits;
  final TrackDetails? details;

  /// `track_genres` in order (absent in older backups = none).
  final List<String> genres;

  /// Cover source (0 automatic, 1 album, 2 by hand) and its file key in the covers folder (absent = automatic).
  final int coverSource;
  final bool hasCover; // [coverKey] is a real cover, not a stream thumbnail; absent in old backups
  final String? coverKey;

  /// Out of the statistics (v30; absent in older backups = false), and when it last changed (epoch ms, also on re-admit).
  final bool excludeFromStats;
  final int? excludeFromStatsAt;

  /// The trim (v31), or its removal when both points are null; absent in older backups = nothing to say.
  final TrackTrimData? trim;

  /// The measure of the file and the hand corrections (v34); absent in older backups.
  final TrackMeasureData? measure;
  final ManualTraits? manual;

  /// Only the measure of a file: nothing the user made, so a track missing here is no loss to report.
  bool get measureOnly => measure != null && toJson().keys.every((k) => k == 'ref' || k == 'measure');

  Map<String, Object?> toJson() => nonNull({
        'ref': ref.toJson(),
        'favorite': favorite ? true : null,
        'saved': saved ? true : null,
        'album': album,
        'addedAt': addedAt,
        'albumBrowseId': albumBrowseId,
        'edit': edit?.toJson(),
        'lyricsPlain': lyricsPlain,
        'lyricsSynced': lyricsSynced,
        'curiosities': curiosities,
        'romanization': romanization,
        'handWritten': handWritten ? true : null,
        'playCount': playCount == 0 ? null : playCount,
        'lastPlayedAt': lastPlayedAt,
        'credits': credits.isEmpty ? null : [for (final c in credits) c.toJson()],
        'details': details?.toJson(),
        'genres': genres.isEmpty ? null : genres,
        'coverSource': coverSource == 0 ? null : coverSource,
        'hasCover': hasCover ? true : null,
        'coverKey': coverKey,
        'excludeFromStats': excludeFromStats ? true : null,
        'excludeFromStatsAt': excludeFromStatsAt,
        'trim': trim?.toJson(),
        'measure': measure?.toJson(),
        'manual': manual == null ? null : manualToJson(manual!),
      });

  factory TrackUserData.fromJson(Map<String, dynamic> j) => TrackUserData(
        ref: TrackRef.fromJson(j['ref'] as Map<String, dynamic>, capped: false),
        favorite: j['favorite'] == true,
        saved: j['saved'] == true,
        album: j['album'] is String ? j['album'] as String : null,
        addedAt: (j['addedAt'] is num) ? (j['addedAt'] as num).toInt() : null,
        albumBrowseId: j['albumBrowseId'] is String && _browseIdRe.hasMatch(j['albumBrowseId'] as String) ? j['albumBrowseId'] as String : null,
        edit: j['edit'] is Map<String, dynamic> ? TrackEditData.fromJson(j['edit'] as Map<String, dynamic>) : null,
        lyricsPlain: j['lyricsPlain'] is String ? j['lyricsPlain'] as String : null,
        lyricsSynced: j['lyricsSynced'] is String ? j['lyricsSynced'] as String : null,
        curiosities: j['curiosities'] is String ? j['curiosities'] as String : null,
        romanization: j['romanization'] is String ? j['romanization'] as String : null,
        handWritten: j['handWritten'] == true,
        playCount: j['playCount'] is num ? (j['playCount'] as num).toInt() : 0,
        lastPlayedAt: j['lastPlayedAt'] is num ? (j['lastPlayedAt'] as num).toInt() : null,
        credits: parseCreditList(j['credits'], max: 2000),
        details: j['details'] is Map ? TrackDetails.fromJson(j['details'] as Map) : null,
        genres: [for (final g in (j['genres'] as List? ?? const [])) if (g is String && g.trim().isNotEmpty) g],
        coverSource: switch (j['coverSource']) { final num n when n == 1 || n == 2 => n.toInt(), _ => 0 },
        coverKey: j['coverKey'] is String ? j['coverKey'] as String : null,
        hasCover: j['hasCover'] == true,
        excludeFromStats: j['excludeFromStats'] == true,
        excludeFromStatsAt: sanePastDate(j['excludeFromStatsAt']),
        trim: TrackTrimData.tryParse(j['trim']),
        measure: TrackMeasureData.tryParse(j['measure']),
        manual: parseManual(j['manual'], keepFuture: true),
      );
}

/// What an album page id looks like; a backup is untrusted, the id ends up in a request.
final _browseIdRe = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

bool isBrowseId(String s) => _browseIdRe.hasMatch(s);

class PlaylistData {
  const PlaylistData({
    required this.name,
    required this.createdAt,
    this.coverKey,
    this.uuid,
    this.items = const [],
  });

  final String name;
  final int createdAt;
  final String? coverKey;

  /// Stable identity of the playlist (absent in older backups).
  final String? uuid;

  /// In playlist order.
  final List<TrackRef> items;

  Map<String, Object?> toJson() => nonNull({
        'name': name,
        'createdAt': createdAt,
        'coverKey': coverKey,
        'uuid': uuid,
        'items': [for (final i in items) i.toJson()],
      });

  factory PlaylistData.fromJson(Map<String, dynamic> j) => PlaylistData(
        name: j['name'] as String? ?? '',
        createdAt: (j['createdAt'] as num?)?.toInt() ?? 0,
        coverKey: j['coverKey'] as String?,
        uuid: j['uuid'] as String?,
        items: [
          for (final i in (j['items'] as List? ?? const []))
            ?_refOrLog(i),
        ],
      );
}

/// A CSV import and its rows. Kept for reference only: imports depend on the
/// downloads of the device that made them, so a restore never merges them.
class ImportData {
  const ImportData({
    required this.playlistName,
    required this.sourceName,
    required this.createdAt,
    required this.status,
    this.rows = const [],
  });

  final String playlistName, sourceName;
  final int createdAt, status;
  final List<ImportRowData> rows;

  Map<String, Object?> toJson() => {
        'playlistName': playlistName,
        'sourceName': sourceName,
        'createdAt': createdAt,
        'status': status,
        'rows': [for (final r in rows) r.toJson()],
      };

  factory ImportData.fromJson(Map<String, dynamic> j) => ImportData(
        playlistName: j['playlistName'] as String? ?? '',
        sourceName: j['sourceName'] as String? ?? '',
        createdAt: (j['createdAt'] as num?)?.toInt() ?? 0,
        status: (j['status'] as num?)?.toInt() ?? 0,
        rows: [
          for (final r in (j['rows'] as List? ?? const []))
            ImportRowData.fromJson(r as Map<String, dynamic>),
        ],
      );
}

class ImportRowData {
  const ImportRowData({
    required this.rowIndex,
    required this.title,
    required this.artists,
    required this.status,
    this.album,
    this.durationMs,
    this.isrc,
    this.videoId,
  });

  final int rowIndex, status;
  final String title, artists;
  final String? album, isrc, videoId;
  final int? durationMs;

  Map<String, Object?> toJson() => nonNull({
        'rowIndex': rowIndex,
        'title': title,
        'artists': artists,
        'status': status,
        'album': album,
        'durationMs': durationMs,
        'isrc': isrc,
        'videoId': videoId,
      });

  factory ImportRowData.fromJson(Map<String, dynamic> j) => ImportRowData(
        rowIndex: (j['rowIndex'] as num?)?.toInt() ?? 0,
        title: j['title'] as String? ?? '',
        artists: j['artists'] as String? ?? '',
        status: (j['status'] as num?)?.toInt() ?? 0,
        album: j['album'] as String?,
        durationMs: (j['durationMs'] as num?)?.toInt(),
        isrc: j['isrc'] as String?,
        videoId: j['videoId'] as String?,
      );
}

class UserData {
  const UserData({
    required this.createdAt,
    this.tracks = const [],
    this.playlists = const [],
    this.imports = const [],
    this.radios = const [],
    this.followedArtists = const [],
    this.artistCountries = const [],
    this.artistAliases = const [],
    this.artistNotSame = const [],
    this.artistImages = const [],
    this.favoriteCollections = const [],
  });

  final int createdAt;
  final List<TrackUserData> tracks;
  final List<PlaylistData> playlists;
  final List<ImportData> imports;

  /// «Le mie radio» in their order (absent in older backups = none).
  final List<RadioData> radios;

  /// Artists followed for new releases (absent in older backups = none).
  final List<FollowedArtistData> followedArtists;

  /// Where artists come from (absent in older backups = none).
  final List<ArtistCountryData> artistCountries;

  /// Second profiles of an artist, and pairs of profiles said to be different
  /// (`[a, b]` ids); absent in older backups = none.
  final List<ArtistAliasData> artistAliases;
  final List<List<String>> artistNotSame;

  /// Artist images picked by hand (absent in older backups = none).
  final List<ArtistImageData> artistImages;

  /// Favourite albums and playlists (absent in older backups = none).
  final List<FavoriteCollectionData> favoriteCollections;

  Map<String, Object?> toJson() => {
        'format': kUserDataFormat,
        'createdAt': createdAt,
        'tracks': [for (final t in tracks) t.toJson()],
        'playlists': [for (final p in playlists) p.toJson()],
        'imports': [for (final i in imports) i.toJson()],
        if (radios.isNotEmpty) 'radios': [for (final r in radios) r.toJson()],
        if (followedArtists.isNotEmpty)
          'followedArtists': [for (final a in followedArtists) a.toJson()],
        if (artistCountries.isNotEmpty) 'artistCountries': [for (final a in artistCountries) a.toJson()],
        if (artistAliases.isNotEmpty) 'artistAliases': [for (final a in artistAliases) a.toJson()],
        if (artistNotSame.isNotEmpty) 'artistNotSame': artistNotSame,
        if (artistImages.isNotEmpty) 'artistImages': [for (final a in artistImages) a.toJson()],
        if (favoriteCollections.isNotEmpty) 'favoriteCollections': [for (final f in favoriteCollections) f.toJson()],
      };

  /// Unknown fields are ignored; a newer `format` is refused.
  factory UserData.fromJson(Map<String, dynamic> j) {
    final format = (j['format'] as num?)?.toInt() ?? 0;
    if (format < 1 || format > kUserDataFormat) {
      throw FormatException('user_data format $format not supported');
    }
    return UserData(
      createdAt: (j['createdAt'] as num?)?.toInt() ?? 0,
      tracks: [
        for (final t in (j['tracks'] as List? ?? const []))
          ?_trackOrLog(t),
      ],
      playlists: [
        for (final p in (j['playlists'] as List? ?? const []))
          PlaylistData.fromJson(p as Map<String, dynamic>),
      ],
      imports: [
        for (final i in (j['imports'] as List? ?? const []))
          ImportData.fromJson(i as Map<String, dynamic>),
      ],
      radios: [
        for (final r in (j['radios'] as List? ?? const []))
          RadioData.fromJson(r as Map<String, dynamic>),
      ],
      followedArtists: [
        for (final a in (j['followedArtists'] as List? ?? const []))
          FollowedArtistData.fromJson(a as Map<String, dynamic>),
      ],
      artistCountries: [
        for (final a in (j['artistCountries'] as List? ?? const []))
          ArtistCountryData.fromJson(a as Map<String, dynamic>),
      ],
      artistAliases: [
        for (final a in (j['artistAliases'] as List? ?? const [])) ?ArtistAliasData.tryParse(a),
      ],
      artistNotSame: [
        for (final a in (j['artistNotSame'] as List? ?? const []))
          if (a is List && a.length == 2 && a[0] is String && a[1] is String) [a[0] as String, a[1] as String],
      ],
      artistImages: [
        for (final a in (j['artistImages'] as List? ?? const [])) ?ArtistImageData.tryParse(a),
      ],
      favoriteCollections: [
        for (final f in (j['favoriteCollections'] as List? ?? const [])) ?FavoriteCollectionData.tryParse(f),
      ],
    );
  }
}
