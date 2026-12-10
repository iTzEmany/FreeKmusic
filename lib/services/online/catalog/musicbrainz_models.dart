/// One recording of MusicBrainz (a performance of a song, with its credit).
class MbRecording {
  const MbRecording({
    required this.id,
    required this.title,
    required this.artistId,
    required this.artistName,
    this.length,
  });

  final String id, title, artistId, artistName;

  /// Milliseconds, when MusicBrainz knows them.
  final int? length;
}

/// A recording read by id: enough to say who sings it, when it first came
/// out, and which works (songs) it performs.
class MbRecordingDetail {
  const MbRecordingDetail({
    required this.id,
    required this.title,
    required this.artist,
    this.length,
    this.isrcs = const [],
    this.year,
    this.works = const [],
  });

  final String id, title, artist;
  final int? length;
  final List<String> isrcs;

  /// The earliest year among its releases.
  final int? year;
  final List<MbWorkLink> works;
}

/// A link recording <-> work; [cover] is set when MusicBrainz marks that
/// performance as a cover (not the original song).
class MbWorkLink {
  const MbWorkLink(this.id, {this.cover = false});

  final String id;
  final bool cover;
}

/// Where an artist comes from per MusicBrainz: an ISO [country], else the
/// [wikidata] item (`Q…`) to ask; both null when it has neither.
class MbArtistOrigin {
  const MbArtistOrigin({this.country, this.wikidata});

  final String? country, wikidata;
}

/// MusicBrainz refused (503, 429, 403), or the client is resting after a 503.
class MusicBrainzUnavailable implements Exception {
  const MusicBrainzUnavailable(this.what);

  final String what;

  @override
  String toString() => 'MusicBrainzUnavailable($what)';
}
