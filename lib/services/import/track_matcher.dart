import '../../core/text/song_key.dart';
import 'package:path/path.dart' as p;

import '../../core/import_row.dart';
import '../../core/online/yt_types.dart';
import 'playlist_paths.dart';
import '../../core/artist_key.dart';
import '../../core/match_thresholds.dart';

export '../../core/match_thresholds.dart';

const _artistStop = {'and', 'feat', 'ft', 'featuring', 'with'};

/// The normalized words of every name in [artist], order and «feat.» ignored.
Set<String> _artistWords(String artist) {
  final words = {
    for (final w in matchKey(artist).split(' '))
      if (w.isNotEmpty && !_artistStop.contains(w)) w,
  };
  // A name made of symbols only («!!!», «+») is its own word.
  if (words.isEmpty && artist.trim().isNotEmpty) {
    words.add(artist.trim().toLowerCase());
  }
  return words;
}

bool _sameSet(Set<String> a, Set<String> b) =>
    a.length == b.length && a.containsAll(b);

/// One name inside the other credit («Queen» in «Queen & David Bowie»).
bool _nested(Set<String> a, Set<String> b) =>
    a.isNotEmpty &&
    b.isNotEmpty &&
    (a.length <= b.length ? b.containsAll(a) : a.containsAll(b));

/// title key -> library tracks with their artist words; [find] is O(1) per row.
class LibraryIndex {
  LibraryIndex(Iterable<LibraryEntryLite> tracks) {
    for (final t in tracks) {
      _byTitle.putIfAbsent(songKey(t.title, edition: true), () => []).add((
        _artistWords(t.artist ?? ''),
        t,
      ));
      final path = t.path;
      if (path != null) {
        final key = pathKey(path);
        _byPath[key] = t;
        _byBase.putIfAbsent(basenameOf(key), () => []).add((key, t));
      }
    }
  }

  final Map<String, List<(Set<String>, LibraryEntryLite)>> _byTitle = {};
  final Map<String, LibraryEntryLite> _byPath = {};
  final Map<String, List<(String, LibraryEntryLite)>> _byBase = {};

  /// The library track a playlist entry points to. Absolute paths match
  /// exactly; a path from another device or a relative one (to [baseDir], or
  /// to wherever the library is) matches by its trailing folders when that
  /// leaves a single candidate.
  LibraryEntryLite? findByPath(String location, {String? baseDir}) {
    if (location.startsWith('stream:')) return _byPath[pathKey(location)];
    final local = localPathFromLocation(location);
    if (local == null || local.isEmpty) return null;
    final key = pathKey(local);
    if (isAbsoluteLocalPath(local)) {
      return _byPath[key] ?? _bySuffix(key, minSegments: 2, maxSegments: 3);
    }
    if (baseDir != null) {
      final joined = p.posix.normalize(
        '${baseDir.replaceAll(r'\', '/')}/${local.replaceAll(r'\', '/')}',
      );
      final hit = _byPath[joined.toLowerCase()];
      if (hit != null) return hit;
    }
    final clean = p.posix
        .normalize(key)
        .split('/')
        .where((s) => s != '..' && s != '.')
        .join('/');
    return _bySuffix(clean, minSegments: 1, maxSegments: 4);
  }

  LibraryEntryLite? _bySuffix(
    String key, {
    required int minSegments,
    required int maxSegments,
  }) {
    final candidates = _byBase[basenameOf(key)];
    if (candidates == null) return null;
    final parts = key.split('/').where((s) => s.isNotEmpty).toList();
    for (
      var n = parts.length < maxSegments ? parts.length : maxSegments;
      n >= minSegments && n >= 1;
      n--
    ) {
      final suffix = '/${parts.sublist(parts.length - n).join('/')}';
      final hits = [
        for (final c in candidates)
          if (c.$1.endsWith(suffix)) c.$2,
      ];
      if (hits.length == 1) return hits.single;
      if (hits.length > 1) return null;
    }
    return null;
  }

  /// Same title and same artist words: owned whatever the length (D-389); of
  /// several, the closest in length. An artist credit that only contains the
  /// other («Queen» / «Queen & X») is an approximate match: both lengths must
  /// be known and within 5 s.
  LibraryEntryLite? find(ImportRow r, {String? baseDir}) {
    final loc = r.location;
    if (loc != null) {
      final byPath = findByPath(loc, baseDir: baseDir);
      if (byPath != null) return byPath;
    }
    if (r.title.trim().isEmpty) return null;
    final c = _byTitle[songKey(r.title, edition: true)];
    if (c == null) return null;
    final want = r.durationMs ?? 0;
    final artist = _artistWords(r.artists.join(' '));
    if (artist.isEmpty) return null;
    // An unknown library length loses to any known one.
    int gap(LibraryEntryLite t) => want <= 0
        ? 0
        : t.durationMs > 0
        ? (t.durationMs - want).abs()
        : 1 << 30;
    LibraryEntryLite? best;
    LibraryEntryLite? near;
    for (final (words, t) in c) {
      if (_sameSet(words, artist)) {
        if (best == null || gap(t) < gap(best)) best = t;
      } else if (want > 0 &&
          t.durationMs > 0 &&
          gap(t) <= 5000 &&
          _nested(words, artist)) {
        if (near == null || gap(t) < gap(near)) near = t;
      }
    }
    return best ?? near;
  }
}

enum MatchKind { sure, review, notFound }

class ScoredCandidate {
  const ScoredCandidate(this.result, this.score);

  final YtResult result;
  final double score;
}

class MatchDecision {
  const MatchDecision(this.kind, this.top);

  final MatchKind kind;

  /// Best first; at most 3.
  final List<ScoredCandidate> top;

  ScoredCandidate? get best => top.isEmpty ? null : top.first;
}


/// Versions that are a different recording; ignored when the CSV title asks for them.
const otherVersions = [
  'live',
  'cover',
  'karaoke',
  'remix',
  'sped up',
  'speed up',
  'slowed',
  'nightcore',
  '8d',
  'instrumental',
  'reverb',
  '1 hour',
  'tribute',
  'acoustic',
  'mashup',
  'demo',
  'parody',
];

/// Whether the whole-word [phrase] is in the [matchKey] string [key].
bool hasPhrase(String key, String phrase) => ' $key '.contains(' $phrase ');

Set<String> _tokens(String key) =>
    key.split(' ').where((w) => w.isNotEmpty).toSet();

double _titleScore(String want, String got) {
  final a = _tokens(want), b = _tokens(got);
  if (a.isEmpty || b.isEmpty) return 0;
  final common = a.intersection(b).length;
  final coverage = common / a.length;
  final precision = common / b.length;
  return coverage * (0.6 + 0.4 * precision);
}

double _durationScore(int? wantMs, Duration? got) {
  if (wantMs == null || wantMs <= 0 || got == null) return 0.5;
  final d = (got.inMilliseconds - wantMs).abs() / 1000;
  if (d <= 2) return 1;
  if (d >= 15) return 0;
  return 1 - (d - 2) / 13;
}

final _channelNoise = RegExp(r'\s*[-–]?\s*(topic|vevo|official)$');

double _artistScore(ImportRow r, YtResult c, String titleKey) {
  final want = [for (final a in r.artists) artistKey(a)]
      .where((a) => a.isNotEmpty)
      .toList();
  if (want.isEmpty) return 0.5;
  final got = <String>{
    for (final a in c.artists) artistKey(a),
    matchKey(c.channel).replaceFirst(_channelNoise, '').trim(),
  }..remove('');
  if (got.contains(want.first)) return 1;
  if (want.skip(1).any(got.contains)) return 0.8;
  // Plain YouTube uploads: "Artist - Title" in the title or the channel name.
  final hay = ' $titleKey ${matchKey(c.channel)} ';
  if (want.any((a) => hay.contains(' $a '))) return 0.6;
  return 0;
}

double _bonus(ImportRow r, YtResult c) {
  var b = 0.0;
  final channel = matchKey(c.channel);
  if (channel.endsWith(' topic')) b += 0.08;
  if (channel.endsWith('vevo')) b += 0.04;
  if (r.artists.isNotEmpty) {
    final uploader = channel.replaceFirst(_channelNoise, '').trim();
    final artist = matchKey(r.primaryArtist);
    if (uploader == artist) b += 0.04;
  }
  final album = r.album, got = c.album;
  if (album != null &&
      got != null &&
      songKey(album) == songKey(got)) {
    b += 0.04;
  }
  return b > 0.10 ? 0.10 : b;
}

/// 0..1: how likely [c] is the recording described by [r].
double scoreCandidate(ImportRow r, YtResult c) {
  final wantTitle = songKey(r.title);
  final gotTitle = songKey(c.title);
  final title = _titleScore(wantTitle, gotTitle);
  final artist = _artistScore(r, c, gotTitle);
  final duration = _durationScore(r.durationMs, c.duration);
  var score = 0.45 * duration + 0.35 * title + 0.20 * artist + _bonus(r, c);
  for (final w in otherVersions) {
    if (hasPhrase(gotTitle, w) && !hasPhrase(wantTitle, w)) {
      score *= 0.4;
      break;
    }
  }
  return score.clamp(0.0, 1.0).toDouble();
}

MatchDecision decide(
  ImportRow r,
  List<YtResult> candidates, {
  MatchThresholds thresholds = const MatchThresholds(),
}) {
  final scored = [
    for (final c in candidates) ScoredCandidate(c, scoreCandidate(r, c)),
  ]..sort((a, b) => b.score.compareTo(a.score));
  final top = scored.take(3).toList();
  final best = top.isEmpty ? 0.0 : top.first.score;
  if (best >= thresholds.sure) return MatchDecision(MatchKind.sure, top);
  if (best >= thresholds.review) return MatchDecision(MatchKind.review, top);
  return MatchDecision(MatchKind.notFound, const []);
}
