part of 'musicbrainz_client.dart';

/// Genre labels with their votes, name → count.
typedef MbLabels = Map<String, int>;

/// What one recording says (phase 273): its own labels, its release groups' (by title) and its first artist's.
class MbRecordingGenres {
  const MbRecordingGenres(this.song, this.albums, this.artistName, this.artist);

  final MbLabels song;
  final Map<String, MbLabels> albums;
  final String? artistName;
  final MbLabels artist;
}

/// The curated `genres` of an entity, plus the free `tags` our table knows («seen live» and the like are not genres).
MbLabels mbLabels(Object? entity) {
  final out = <String, int>{};
  void add(Object? list, {required bool knownOnly}) {
    for (final g in list is List ? list : const []) {
      if (g is! Map || g['name'] is! String || g['count'] is! num) continue;
      final name = g['name'] as String;
      final count = (g['count'] as num).toInt();
      if (count <= 0 || (knownOnly && lookupGenre(name).every((r) => r.genre == kOtherGenre))) continue;
      if (count > (out[name] ?? 0)) out[name] = count;
    }
  }

  if (entity is Map) {
    add(entity['genres'], knownOnly: false);
    add(entity['tags'], knownOnly: true);
  }
  return out;
}

final _discogsMaster = RegExp(r'discogs\.com/master/(\d+)');

extension MusicBrainzGenres on MusicBrainzClient {
  /// One request for recording [mbid]: recording, release groups and artist. Null when unknown.
  Future<MbRecordingGenres?> recordingGenres(String mbid, {CancelToken? cancel}) async {
    final r = await _get('recording/$mbid', {'inc': 'genres+tags+releases+release-groups+artist-credits'}, cancel);
    if (r == null) return null;
    final albums = <String, MbLabels>{};
    for (final rel in r['releases'] is List ? r['releases'] as List : const []) {
      final g = rel is Map ? rel['release-group'] : null;
      if (g is! Map || g['title'] is! String) continue;
      final labels = mbLabels(g);
      if (labels.isNotEmpty) albums[g['title'] as String] = labels;
    }
    final credit = r['artist-credit'];
    final a = credit is List && credit.isNotEmpty && credit.first is Map ? (credit.first as Map)['artist'] : null;
    return MbRecordingGenres(mbLabels(r), albums, a is Map && a['name'] is String ? a['name'] as String : null, mbLabels(a));
  }

  /// The labels of the artist called [name], from one search. Null when nobody is surely that name; empty when
  /// found with no genre, or when more than one artist is: a homonym gives nothing.
  Future<MbLabels?> artistLabels(String name, {CancelToken? cancel}) async {
    final n = name.replaceAll('"', ' ').trim();
    if (n.isEmpty) return null;
    final data = await _get('artist', {'query': 'artist:"$n"', 'limit': '5'}, cancel);
    final list = data?['artists'];
    if (list is! List) return null;
    final want = matchKey(n);
    final sure = [
      for (final a in list)
        if (MusicBrainzClient._artistHit({'artists': [a]}, n) != null) a,
    ];
    if (sure.isEmpty || want.isEmpty) return null;
    return sure.length == 1 ? mbLabels(sure.single) : const {};
  }

  /// The Discogs master id linked from the release-group (the album) a
  /// recording appears on, or null. Two requests; the link sits on the
  /// release-group, not on the release.
  Future<int?> discogsMasterOf(
    String recordingId, {
    CancelToken? cancel,
  }) async {
    final rec = await _get('recording/$recordingId', {
      'inc': 'releases+release-groups',
    }, cancel);
    final releases = rec?['releases'];
    if (releases is! List) return null;
    var tried = 0;
    final seen = <String>{};
    for (final r in releases) {
      final rg = r is Map ? r['release-group'] : null;
      if (rg is! Map || rg['id'] is! String) continue;
      // Plain albums only: a single, compilation or live master speaks of another thing.
      if (rg['primary-type'] != 'Album') continue;
      final secondary = rg['secondary-types'];
      if (secondary is List && secondary.isNotEmpty) continue;
      if (!seen.add(rg['id'] as String)) continue;
      if (++tried > 3) break;
      final data = await _get('release-group/${rg['id']}', {
        'inc': 'url-rels',
      }, cancel);
      final rels = data?['relations'];
      if (rels is! List) continue;
      for (final rel in rels) {
        if (rel is! Map || rel['type'] != 'discogs') continue;
        final url = rel['url'];
        final res = url is Map ? url['resource'] : null;
        final m = res is String ? _discogsMaster.firstMatch(res) : null;
        if (m != null) return int.parse(m.group(1)!);
      }
    }
    return null;
  }
}
