import '../repositories/favorite_collections_repository.dart' show favoriteAlbumKey;
import '../../core/share/track_ref.dart' show kMaxKeyLength;
import 'track_trim_data.dart';

/// The backup's lists besides tracks, playlists and imports.
Map<String, Object?> nonNull(Map<String, Object?> m) =>
    {for (final e in m.entries) if (e.value != null) e.key: e.value};

/// A saved radio station («Le mie radio»); the backup lists them in order.
class RadioData {
  const RadioData({
    required this.stationId,
    required this.name,
    required this.streamUrl,
    this.homepage = '',
    this.faviconUrl = '',
    this.countryCode = '',
    this.state = '',
    this.tags = '',
    this.codec = '',
    this.bitrate = 0,
    this.hls = false,
    this.addedAt,
    this.lastPlayedAt,
  });

  final String stationId, name, streamUrl;
  final String homepage, faviconUrl, countryCode, state, tags, codec;
  final int bitrate;
  final bool hls;
  final int? addedAt, lastPlayedAt;

  bool get isManual => stationId.startsWith('manual:');

  Map<String, Object?> toJson() => nonNull({
        'stationId': stationId,
        'name': name,
        'streamUrl': streamUrl,
        'homepage': homepage.isEmpty ? null : homepage,
        'faviconUrl': faviconUrl.isEmpty ? null : faviconUrl,
        'countryCode': countryCode.isEmpty ? null : countryCode,
        'state': state.isEmpty ? null : state,
        'tags': tags.isEmpty ? null : tags,
        'codec': codec.isEmpty ? null : codec,
        'bitrate': bitrate == 0 ? null : bitrate,
        'hls': hls ? true : null,
        'addedAt': addedAt,
        'lastPlayedAt': lastPlayedAt,
      });

  factory RadioData.fromJson(Map<String, dynamic> j) => RadioData(
        stationId: j['stationId'] as String? ?? '',
        name: j['name'] as String? ?? '',
        streamUrl: j['streamUrl'] as String? ?? '',
        homepage: j['homepage'] as String? ?? '',
        faviconUrl: j['faviconUrl'] as String? ?? '',
        countryCode: j['countryCode'] as String? ?? '',
        state: j['state'] as String? ?? '',
        tags: j['tags'] as String? ?? '',
        codec: j['codec'] as String? ?? '',
        bitrate: (j['bitrate'] as num?)?.toInt() ?? 0,
        hls: j['hls'] as bool? ?? false,
        addedAt: (j['addedAt'] as num?)?.toInt(),
        lastPlayedAt: (j['lastPlayedAt'] as num?)?.toInt(),
      );
}

/// A followed artist of «Nuove uscite» (releases are not exported: after a
/// merge the first check stores them as seen).
class FollowedArtistData {
  const FollowedArtistData({
    required this.ytmId,
    required this.name,
    this.thumbUrl,
    this.origin = 0,
    this.excluded = false,
    this.muted = false,
  });

  /// `UC…` channel id of the YouTube Music artist page.
  final String ytmId, name;
  final String? thumbUrl;

  /// 0 followed by hand, 1 followed automatically (most listened).
  final int origin;
  final bool excluded, muted;

  Map<String, Object?> toJson() => nonNull({
        'ytmId': ytmId,
        'name': name,
        'thumbUrl': thumbUrl,
        'origin': origin == 0 ? null : origin,
        'excluded': excluded ? true : null,
        'muted': muted ? true : null,
      });

  factory FollowedArtistData.fromJson(Map<String, dynamic> j) => FollowedArtistData(
        ytmId: j['ytmId'] as String? ?? '',
        name: j['name'] as String? ?? '',
        thumbUrl: j['thumbUrl'] as String?,
        origin: (j['origin'] as num?)?.toInt() ?? 0,
        excluded: j['excluded'] as bool? ?? false,
        muted: j['muted'] as bool? ?? false,
      );
}

/// The country found for an artist (`artist_countries`); [country] null means
/// "searched, not found".
class ArtistCountryData {
  const ArtistCountryData({required this.artistKey, this.country, this.source, required this.checkedAt});

  final String artistKey;
  final String? country, source;
  final int checkedAt;

  Map<String, Object?> toJson() =>
      nonNull({'artistKey': artistKey, 'country': country, 'source': source, 'checkedAt': checkedAt});

  factory ArtistCountryData.fromJson(Map<String, dynamic> j) => ArtistCountryData(
        artistKey: j['artistKey'] as String? ?? '',
        country: j['country'] as String?,
        source: j['source'] as String?,
        checkedAt: (j['checkedAt'] as num?)?.toInt() ?? 0,
      );
}

/// A second profile of an artist: [aliasId] shows the page of [mainId] (`artist_aliases`).
class ArtistAliasData {
  const ArtistAliasData({required this.aliasId, required this.mainId, this.createdAt});

  final String aliasId, mainId;

  /// When the profiles were merged; null in backups without it.
  final int? createdAt;

  Map<String, Object?> toJson() => nonNull({'aliasId': aliasId, 'mainId': mainId, 'createdAt': createdAt});

  /// Null when the ids are not strings: the entry is dropped, the backup still reads.
  static ArtistAliasData? tryParse(Object? j) => j is Map && j['aliasId'] is String && j['mainId'] is String
      ? ArtistAliasData(
          aliasId: j['aliasId'] as String, mainId: j['mainId'] as String, createdAt: (j['createdAt'] as num?)?.toInt())
      : null;
}

/// An artist image picked by hand (D-566): [artistKey] is the library artist key,
/// [coverKey] the file in the covers folder.
class ArtistImageData {
  const ArtistImageData({required this.artistKey, required this.coverKey});

  final String artistKey, coverKey;

  Map<String, Object?> toJson() => {'artistKey': artistKey, 'coverKey': coverKey};

  static ArtistImageData? tryParse(Object? j) => j is Map && j['artistKey'] is String && j['coverKey'] is String
      ? ArtistImageData(artistKey: j['artistKey'] as String, coverKey: j['coverKey'] as String)
      : null;
}

/// A favourite album (`kind` 'album', [key] = album key), playlist ('playlist', uuid) or podcast ('podcast', feed address).
class FavoriteCollectionData {
  const FavoriteCollectionData({required this.kind, required this.key, this.addedAt});

  final String kind, key;
  final int? addedAt;

  Map<String, Object?> toJson() => nonNull({'kind': kind, 'key': key, 'addedAt': addedAt});

  /// Null for a malformed entry or an unknown kind: it is dropped, the backup still reads.
  /// An album key is the canonical one ([favoriteAlbumKey]: `stream|x` is `x`), so both forms are one favourite.
  static FavoriteCollectionData? tryParse(Object? j) {
    if (j is! Map || !const {'album', 'playlist', 'podcast'}.contains(j['kind'])) {
      return null;
    }
    final raw = j['key'], kind = j['kind'] as String;
    if (raw is! String || raw.length > kMaxKeyLength) return null;
    final key = kind == 'album' ? favoriteAlbumKey(raw) : raw;
    return key.isEmpty
        ? null
        : FavoriteCollectionData(
            kind: kind,
            key: key,
            addedAt: sanePastDate(j['addedAt']),
          );
  }
}
