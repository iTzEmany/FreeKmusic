import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';

import 'json_entry_store.dart';

const translationCacheFileName = 'translation_cache.json';

/// Bumped when the entry layout changes: a file of another version is empty.
const kTranslationCacheVersion = 1;

/// At most this many entries are kept, the oldest go first.
const kTranslationCacheMax = 2000;

/// A saved translation: [lines] line up with the source lines it was made from.
class CachedTranslation {
  const CachedTranslation({required this.synced, required this.lines});

  final bool synced;
  final List<String> lines;
}

typedef _Entry = ({bool synced, List<String> lines, String hash, int at});

String _hashOf(List<String> source) =>
    sha1.convert(utf8.encode(jsonEncode(source))).toString();

// Top level: the isolate closure captures nothing but the lines.
Future<String> _hash(List<String> source) => Isolate.run(() => _hashOf(source));

/// Translated lyrics by track and target language: `translation_cache.json` in
/// the data folder, twin of the romanization cache (never in the backup or the
/// sync: it is rebuilt by translating again). An entry keeps the hash of the
/// source lines it was made from; a changed text drops it.
class TranslationCache {
  TranslationCache({
    required Future<File> Function() file,
    DateTime Function()? now,
    Future<Set<int>> Function()? liveIds,
  }) : _now = now ?? DateTime.now,
       _store = JsonEntryStore<_Entry>(
         label: 'translation',
         file: file,
         liveIds: liveIds,
         parse: _parse,
         dump: _dump,
         maxEntries: kTranslationCacheMax,
         atOf: (e) => e.at,
       );

  final JsonEntryStore<_Entry> _store;
  final DateTime Function() _now;

  static String _key(int trackId, String to) => '$trackId|$to';

  static Map<String, _Entry> _parse(Object? json) {
    final out = <String, _Entry>{};
    if (json is! Map || json['v'] != kTranslationCacheVersion) return out;
    final entries = json['e'];
    if (entries is! Map) return out;
    for (final e in entries.entries) {
      final v = e.value;
      final key = '${e.key}';
      if (JsonEntryStore.idOfKey(key) == null || v is! Map) continue;
      final lines = v['l'];
      if (lines is! List || lines.any((x) => x is! String)) continue;
      if (v['s'] is! bool || v['h'] is! String || v['at'] is! int) continue;
      out[key] = (
        synced: v['s'] as bool,
        lines: lines.cast<String>(),
        hash: v['h'] as String,
        at: v['at'] as int,
      );
    }
    return out;
  }

  static Object? _dump(Map<String, _Entry> entries) => {
    'v': kTranslationCacheVersion,
    'e': {
      for (final e in entries.entries)
        e.key: {
          'l': e.value.lines,
          's': e.value.synced,
          'h': e.value.hash,
          'at': e.value.at,
        },
    },
  };

  /// The saved translation of [trackId] into [to], when it was made from
  /// exactly [source] in the same [synced] form; an entry made from another text is dropped.
  Future<CachedTranslation?> get(
    int trackId,
    String to,
    List<String> source, {
    required bool synced,
  }) async {
    final key = _key(trackId, to);
    final e = (await _store.load())[key];
    if (e == null) return null;
    final hash = await _hash(source);
    if (e.hash != hash || e.lines.length != source.length || e.synced != synced) {
      await _store.remove(key, only: e);
      return null;
    }
    return CachedTranslation(synced: e.synced, lines: e.lines);
  }

  Future<void> put(
    int trackId,
    String to,
    List<String> source, {
    required bool synced,
    required List<String> lines,
  }) async {
    final hash = await _hash(source);
    await _store.put(_key(trackId, to), (
      synced: synced,
      lines: lines,
      hash: hash,
      at: _now().millisecondsSinceEpoch,
    ));
  }
}
