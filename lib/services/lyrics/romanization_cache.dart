import 'dart:io';

import 'json_entry_store.dart';

/// How long a «no transliteration» answer is believed before asking again.
const kRomanizationRetryAfter = Duration(days: 30);

const romanizationCacheFileName = 'romanization_cache.json';

/// What the cache knows about a track: the transliterated LRC, or [lrc] null
/// for «NetEase has none» (still fresh). [age] is how old the entry is.
class CachedRomanization {
  const CachedRomanization(this.lrc, this.age);

  final String? lrc;
  final Duration age;
}

typedef _Entry = ({String? lrc, int at, String? key});

/// Transliterated LRCs found online (D-458): one JSON file in the data folder
/// (never in the backup, the text is fetched again when missing); the file
/// work is [JsonEntryStore]'s. An entry remembers the title and artist it was
/// asked with: if they change it counts as unknown.
class RomanizationCache {
  RomanizationCache({
    required Future<File> Function() file,
    DateTime Function()? now,
    Future<Set<int>> Function()? liveIds,
  }) : _now = now ?? DateTime.now,
       _store = JsonEntryStore<_Entry>(
         label: 'romanization',
         file: file,
         liveIds: liveIds,
         parse: _parse,
         dump: _dump,
       );

  final JsonEntryStore<_Entry> _store;
  final DateTime Function() _now;

  static Map<String, _Entry> _parse(Object? json) {
    final out = <String, _Entry>{};
    if (json is! Map) return out;
    for (final e in json.entries) {
      final id = int.tryParse('${e.key}');
      final v = e.value;
      if (id == null || v is! Map || v['at'] is! int) continue;
      out['$id'] = (
        lrc: v['lrc'] is String ? v['lrc'] as String : null,
        at: v['at'] as int,
        key: v['k'] is String ? v['k'] as String : null,
      );
    }
    return out;
  }

  static Object? _dump(Map<String, _Entry> entries) => {
    for (final e in entries.entries)
      e.key: {
        if (e.value.lrc != null) 'lrc': e.value.lrc,
        'at': e.value.at,
        if (e.value.key != null) 'k': e.value.key,
      },
  };

  /// The entry of [trackId] asked with [key] (title and artist); null when
  /// there is none, [key] changed, or a «none» is old enough to ask again.
  Future<CachedRomanization?> get(int trackId, {String? key}) async {
    final e = (await _store.load())['$trackId'];
    if (e == null || e.key != key) return null;
    final age = Duration(milliseconds: _now().millisecondsSinceEpoch - e.at);
    // A stamp in the future (clock set back) is as good as expired.
    if (age.isNegative || (e.lrc == null && age > kRomanizationRetryAfter)) {
      return null;
    }
    return CachedRomanization(e.lrc, age);
  }

  /// Stores [lrc] for [trackId]; null records «none» with today's date.
  Future<void> put(int trackId, String? lrc, {String? key}) => _store.put('$trackId', (
    lrc: lrc,
    at: _now().millisecondsSinceEpoch,
    key: key,
  ));
}
