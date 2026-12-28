import 'dart:convert';

import '../app_log.dart';
import '../artist_key.dart' show matchKey;

/// Moods of a genre (D-439). Order is the one of the settings screen.
enum Mood { energetic, cheerful, calm, relaxing, melancholic, focus }

/// Genre -> moods. Genres are compared by [matchKey] (case, accents, hyphens).
/// An unknown genre has no mood. Pure: persistence is [toJsonString] /
/// [MoodTable.fromJsonString] (only the entries the user saved are written).
class MoodTable {
  MoodTable._(this._entries, this._own);

  /// The table as shipped.
  factory MoodTable.defaults() => MoodTable._({
    for (final e in _defaults.entries)
      matchKey(e.key): Set.unmodifiable(e.value),
  }, {});

  static const _defaults = <String, Set<Mood>>{
    'ambient': {Mood.calm, Mood.relaxing, Mood.focus},
    'bossa nova': {Mood.calm, Mood.relaxing, Mood.cheerful},
    'blues': {Mood.melancholic, Mood.calm},
    'cantautorato': {Mood.melancholic, Mood.calm},
    'classica': {Mood.relaxing, Mood.focus, Mood.calm},
    'disco': {Mood.energetic, Mood.cheerful},
    'elettronica': {Mood.energetic, Mood.focus},
    'folk': {Mood.calm, Mood.melancholic},
    'funk': {Mood.cheerful, Mood.energetic},
    'hip hop': {Mood.energetic, Mood.focus},
    'indie': {Mood.cheerful, Mood.melancholic},
    'jazz': {Mood.relaxing, Mood.focus, Mood.melancholic},
    'lo-fi': {Mood.relaxing, Mood.focus},
    'metal': {Mood.energetic},
    'pop': {Mood.cheerful, Mood.energetic},
    'punk': {Mood.energetic},
    'r&b': {Mood.relaxing, Mood.melancholic},
    'reggae': {Mood.calm, Mood.cheerful},
    'rock': {Mood.energetic, Mood.cheerful},
    'soul': {Mood.relaxing, Mood.melancholic},
  };

  final Map<String, Set<Mood>> _entries;

  /// Keys the user saved: theirs even when equal to the shipped moods.
  final Set<String> _own;

  /// Moods of [genre]; empty when unknown.
  Set<Mood> moodsOf(String genre) => _entries[matchKey(genre)] ?? const {};

  /// Whether [genre] has an entry, even an empty one («no mood» on purpose).
  bool knows(String genre) => _entries.containsKey(matchKey(genre));

  /// Whether the user saved the entry of [genre].
  bool isOwn(String genre) => _own.contains(matchKey(genre));

  /// Moods of a genre field that may list several genres.
  Set<Mood> moodsOfAll(Iterable<String> genres) => {
    for (final g in genres) ...moodsOf(g),
  };

  /// Genres with an entry, normalized, sorted.
  List<String> get genres => _entries.keys.toList()..sort();

  /// A copy where [genre] has [moods] (an empty set means «no mood» on purpose).
  MoodTable withMoods(String genre, Set<Mood> moods) {
    final key = matchKey(genre);
    return MoodTable._({..._entries, key: Set.unmodifiable(moods)}, {..._own, key});
  }

  /// A copy where [genres] are back as shipped.
  MoodTable without(Iterable<String> genres) {
    final base = MoodTable.defaults()._entries;
    final out = {..._entries};
    final keys = {for (final g in genres) matchKey(g)};
    for (final key in keys) {
      final shipped = base[key];
      shipped == null ? out.remove(key) : out[key] = shipped;
    }
    return MoodTable._(out, _own.difference(keys));
  }

  /// User changes only: `{genre: [mood names]}`.
  String toJsonString() => jsonEncode({
    for (final e in _entries.entries)
      if (_own.contains(e.key)) e.key: [for (final m in e.value) m.name],
  });

  /// Defaults plus the changes in [raw]; unreadable data means the defaults.
  factory MoodTable.fromJsonString(String? raw) {
    final t = MoodTable.defaults();
    if (raw == null) return t;
    try {
      final m = jsonDecode(raw);
      if (m is! Map) throw const FormatException('not a map');
      for (final e in m.entries) {
        final names = e.value;
        if (names is! List) continue;
        final moods = {
          for (final n in names)
            for (final mood in Mood.values)
              if (mood.name == n) mood,
        };
        if (names.isNotEmpty && moods.isEmpty) {
          continue; // only unknown names: not «no mood»
        }
        final key = matchKey('${e.key}');
        t._entries[key] = Set.unmodifiable(moods);
        t._own.add(key);
      }
    } on FormatException catch (e) {
      AppLog.w('mood table unreadable, back to the defaults', e);
      return MoodTable.defaults();
    }
    return t;
  }
}
