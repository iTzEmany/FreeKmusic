import 'package:path/path.dart' as p;

import '../../../core/artist_key.dart' show matchKey;
import '../../../data/db/app_database.dart' show Track;
import '../../../data/library/track_matcher.dart' show hasPhrase, otherVersions;
import '../../../data/repositories/stream_key.dart' show keyOfStreamPath;

/// A title shares at least this part of its words with the file to be a candidate
/// (more than this, to be «coherent» and sure).
const kTitleOverlap = 0.5;

/// What the file name and the cleaned tags say, to compare a candidate with.
/// [artist] is the cleaned artist, '' when it is a channel.
class RecogHay {
  RecogHay(Track t, String title, String artist, {bool trustArtist = true})
    : key = matchKey(
        [
          if (keyOfStreamPath(t.path) == null)
            p.basenameWithoutExtension(t.path),
          title,
          artist,
        ].join(' '),
      ),
      artistKey = trustArtist ? matchKey(artist) : '' {
    tokens = _words(key);
    scripts = _scripts(key);
  }

  final String key;
  final String artistKey;
  late final Set<String> tokens;
  late final Set<int> scripts;

  static Set<String> _words(String k) =>
      k.split(' ').where((w) => w.isNotEmpty).toSet();

  /// 0..1: how much of [title] is in the file name or tags, by whole words.
  double titleOverlap(String title) {
    final k = matchKey(title);
    final words = _words(k);
    if (words.isEmpty) return 0;
    if (hasPhrase(key, k)) return 1;
    return words.where(tokens.contains).length / words.length;
  }

  /// Title and artists against the file; a version the file does not name costs a lot.
  double similarity(String title, List<String> artists) {
    final names = [for (final a in artists) matchKey(a)]
        .where((a) => a.isNotEmpty);
    final artistHit = names.isEmpty
        ? 0
        : names.where((a) => hasPhrase(key, a)).length / names.length;
    final k = matchKey(title);
    return 2 * titleOverlap(title) + artistHit - 1.5 * extraVersions(k);
  }

  int extraVersions(String titleKey) => otherVersions
      .where((v) => hasPhrase(titleKey, v) && !hasPhrase(key, v))
      .length;

  /// The title reads like the file: it shares more than half of its words, names
  /// no version the file does not, and uses the same non-Latin scripts, if any
  /// (K-RB-04: a Japanese title for a Latin file is a proposal).
  bool titleCoherent(String title) {
    final k = matchKey(title);
    final s = _scripts(k);
    return titleOverlap(title) > kTitleOverlap &&
        extraVersions(k) == 0 &&
        s.length == scripts.length &&
        s.containsAll(scripts);
  }

  /// With a real tag artist, the recording shares one of its names with the file or
  /// tags, or one significant word of the tag artist («Marshmello ft. Bastille»
  /// vs «Marshmello, Bastille»). Without a tag artist there is nothing to contradict.
  bool artistCoherent(List<String> artists) {
    if (artistKey.isEmpty) return true;
    final names = [for (final a in artists) matchKey(a)]
        .where((a) => a.isNotEmpty)
        .toList();
    if (names.any((a) => hasPhrase(key, a))) return true;
    final theirs = {for (final n in names) ..._words(n)};
    return _words(artistKey).any((w) => w.length > 2 && theirs.contains(w));
  }

  /// Non-Latin writing systems in [s], as small ids.
  static Set<int> _scripts(String s) {
    int? id(int r) {
      if (r >= 0x0370 && r <= 0x03FF) return 1; // Greek
      if (r >= 0x0400 && r <= 0x052F) return 2; // Cyrillic
      if (r >= 0x0590 && r <= 0x05FF) return 3; // Hebrew
      if (r >= 0x0600 && r <= 0x06FF) return 4; // Arabic
      if (r >= 0x0900 && r <= 0x097F) return 5; // Devanagari
      if (r >= 0x0E00 && r <= 0x0E7F) return 6; // Thai
      final cjk =
          (r >= 0x3040 && r <= 0x30FF) ||
          (r >= 0x3400 && r <= 0x9FFF) ||
          (r >= 0xAC00 && r <= 0xD7AF) ||
          (r >= 0x1100 && r <= 0x11FF);
      return cjk ? 7 : null;
    }

    return {for (final r in s.runes) ?id(r)};
  }
}
