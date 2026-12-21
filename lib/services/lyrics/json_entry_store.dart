import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import '../../core/app_log.dart';
import '../../core/files/atomic_file.dart';

/// The file side of the per-track caches (romanization, translation): entries
/// by string key in one JSON file of the data folder, loaded once, written
/// atomically and one at a time, JSON work in an isolate. A missing, corrupt
/// or unreadable file is an empty cache (logged, never thrown). On the first
/// load the entries of tracks that no longer exist go; an empty id set is not
/// believed. [maxEntries] keeps the newest by [atOf].
class JsonEntryStore<E> {
  JsonEntryStore({
    required this.label,
    required this.file,
    required this.parse,
    required this.dump,
    this.liveIds,
    this.maxEntries,
    this.atOf,
  });

  /// Names the cache in the log lines.
  final String label;

  /// Resolved lazily: the data folder is only known asynchronously.
  final Future<File> Function() file;

  /// Decoded JSON to entries; may throw (the file then counts as corrupt).
  final Map<String, E> Function(Object? json) parse;
  final Object? Function(Map<String, E> entries) dump;
  final Future<Set<int>> Function()? liveIds;
  final int? maxEntries;
  final int Function(E)? atOf;

  // Static: an isolate closure must not capture `this` (its pending futures cannot be sent).
  static Future<Object?> _decode(String raw) => Isolate.run(() => jsonDecode(raw));
  static Future<String> _encode(Object? data) => Isolate.run(() => jsonEncode(data));

  /// The key is `<trackId>` or `<trackId>|<anything>`.
  static int? idOfKey(String key) => int.tryParse(key.split('|').first);

  Map<String, E>? _entries;
  Future<void> _writing = Future.value();

  Future<Map<String, E>> load() async {
    final cached = _entries;
    if (cached != null) return cached;
    var out = <String, E>{};
    var pruned = false;
    try {
      final f = await file();
      if (await f.exists()) {
        final raw = await f.readAsString();
        out = parse(await _decode(raw));
      }
    } on Object catch (e, st) {
      // Type only: a FormatException prints a piece of the file (lyrics).
      AppLog.w('$label cache unreadable (${e.runtimeType}), starting empty', null, st);
      out = {};
    }
    try {
      final live = out.isEmpty ? null : await liveIds?.call();
      if (live != null && live.isNotEmpty) {
        final before = out.length;
        out.removeWhere((k, _) => !live.contains(idOfKey(k)));
        pruned = out.length != before;
      }
    } on Object catch (e, st) {
      AppLog.w('$label cache not pruned', e, st);
    }
    final loaded = _entries ??= out;
    if (_trim(loaded)) pruned = true;
    if (pruned) await flush();
    return loaded;
  }

  /// Drops the oldest entries over [maxEntries]; true when any went.
  bool _trim(Map<String, E> m, [String? keep]) {
    final max = maxEntries, at = atOf;
    if (max == null || at == null || m.length <= max) return false;
    final byAge = m.keys.where((k) => k != keep).toList()..sort((a, b) => at(m[a] as E).compareTo(at(m[b] as E)));
    for (final k in byAge.take(m.length - max)) {
      m.remove(k);
    }
    return true;
  }

  Future<void> put(String key, E entry) async {
    final m = await load();
    m[key] = entry;
    _trim(m, key); // the entry just written stays even when the clock went back
    await flush();
  }

  /// Drops [key]; with [only], just when the entry is still that very object
  /// (a newer put for the key is kept).
  Future<void> remove(String key, {E? only}) async {
    final m = await load();
    if (only != null && !identical(m[key], only)) return;
    if (m.remove(key) != null) await flush();
  }

  Future<void> flush() {
    final data = dump(_entries!);
    return _writing = _writing.then((_) => _write(data));
  }

  Future<void> _write(Object? data) async {
    try {
      final json = await _encode(data);
      final f = await file();
      await f.parent.create(recursive: true);
      await writeAtomic(f, utf8.encode(json));
    } on Object catch (e, st) {
      AppLog.w('$label cache not saved', e, st);
    }
  }
}
