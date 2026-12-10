import 'dart:convert';

import '../../../core/app_log.dart';
import '../key_value_store.dart';

/// Typed, forgiving reads over the preferences: a wrong type or a damaged value is logged once and read as absent.
class SettingsReader {
  SettingsReader(this._prefs);

  final KeyValueStore _prefs;
  final _warned = <String>{};

  void warnOnce(String key, String msg, [Object? e]) {
    if (_warned.add(key)) AppLog.w(msg, e);
  }

  /// The stored value as it is, without any type check.
  Object? peek(String key) => _prefs.get(key);

  /// The stored value; a list of strings from the desktop file store comes as `List<dynamic>`.
  Object? raw(String key) {
    final v = _prefs.get(key);
    return v is List && v is! List<String> && v.every((e) => e is String) ? v.cast<String>() : v;
  }

  /// The stored value when it has type [T]; a wrong type is logged once and read as absent (the next save heals it).
  T? get<T>(String key) {
    final v = raw(key);
    if (v is T) return v;
    if (v != null) warnOnce(key, '$key has type ${v.runtimeType}, using the default');
    return null;
  }

  T enumOf<T extends Enum>(List<T> values, String key, T fallback) => values.asNameMap()[get<String>(key)] ?? fallback;

  /// A JSON map saved as a string; a value [parse] cannot read drops its entry, a damaged map is empty.
  Map<String, V> jsonMap<V>(String key, V? Function(Object?) parse) {
    final raw = get<String>(key);
    if (raw == null) return const {};
    try {
      final m = jsonDecode(raw);
      if (m is Map) {
        final out = <String, V>{};
        for (final e in m.entries) {
          if (parse(e.value) case final V v) {
            out['${e.key}'] = v;
          } else {
            warnOnce('$key.${e.key}', '$key: unknown value ${e.value} dropped');
          }
        }
        return out;
      }
    } on FormatException catch (e) {
      warnOnce(key, '$key unreadable, ignored', e);
    }
    return const {};
  }
}
