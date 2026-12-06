import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
// A transitive package of shared_preferences: the desktop store plugs into its platform interface (no new dependency).
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/types.dart';

import '../../core/app_log.dart';
import '../../core/files/atomic_file.dart';
import 'key_value_store.dart';

/// The `shared_preferences` plugin's key prefix (its file and its keys).
const pluginKeyPrefix = 'flutter.';

/// Linux and Windows settings (F-300, D-870): `<appSupport>/settings.json`, values in memory, written
/// grouped and atomically. See `docs/refactor/audit-completo/direzione-struttura-dati-dipendenze.md` § 2.6.
class JsonFileStore implements KeyValueStore {
  JsonFileStore._(
    this._file,
    this._values,
    this._migratedFrom,
    this._debounce,
    this._playbackInterval,
    this._isPlaying,
    this._now,
    this._writer,
    this.notice,
  );

  static const fileName = 'settings.json';
  static const pluginFileName = 'shared_preferences.json';
  static const _maxDelay = Duration(seconds: 5);

  /// Reads in order: `settings.json`, the `.bak` (after renaming the broken file to `.corrupt-<ms>`), the
  /// plugin's file (text, never touched), then empty. Never throws. [notice] tells what happened when it was
  /// not the plain case (shown once by the caller).
  static Future<JsonFileStore> open(
    Directory dir, {
    Duration debounce = const Duration(milliseconds: 500),
    Duration playbackInterval = const Duration(seconds: 2),
    bool Function()? isPlaying,
    DateTime Function() now = DateTime.now,
    @visibleForTesting Future<void> Function(Object json)? writer,
  }) async {
    final file = AtomicJsonFile(File('${dir.path}/$fileName'));
    final plugin = File('${dir.path}/$pluginFileName');
    String? notice;
    String? migratedFrom;
    var values = <String, Object>{};
    var mustWrite = false;
    try {
      if (await file.tmpFile.exists()) await file.tmpFile.delete(); // a write cut before its rename
    } on Object catch (e, st) {
      AppLog.w('settings.json.tmp not removed', e, st);
    }

    Future<Map<String, Object>?> readIn(Future<Object?> Function() read) async {
      try {
        final raw = await read();
        return raw == null ? null : _decode(raw);
      } on Object catch (e, st) {
        AppLog.w('settings file unreadable', e, st);
        throw const FormatException('unreadable');
      }
    }

    Future<Map<String, Object>?> migrate() async {
      if (!await plugin.exists()) return null;
      try {
        final raw = jsonDecode(utf8.decode(await plugin.readAsBytes()));
        if (raw is! Map) throw const FormatException('not an object');
        migratedFrom = pluginFileName;
        return {
          for (final e in raw.entries)
            if (e.key is String && (e.key as String).startsWith(pluginKeyPrefix))
              (e.key as String).substring(pluginKeyPrefix.length): ?_clean(e.value),
        };
      } on Object catch (e, st) {
        AppLog.w('$pluginFileName unreadable: left for a manual recovery', e, st);
        return null;
      }
    }

    var broken = false;
    try {
      final main = await readIn(file.read);
      if (main != null) {
        values = main;
      } else {
        final moved = await migrate(); // first run: no settings.json
        if (moved != null) {
          values = moved;
          mustWrite = true;
        } else if (await plugin.exists()) {
          notice = 'settings_reset';
        }
      }
    } on FormatException {
      broken = true;
    }
    if (broken) {
      mustWrite = true;
      try {
        await file.file.rename('${file.file.path}.corrupt-${DateTime.now().millisecondsSinceEpoch}');
      } on Object catch (e, st) {
        AppLog.w('settings.json not set aside', e, st);
      }
      Map<String, Object>? back;
      try {
        back = await readIn(file.readBackup);
      } on FormatException {
        back = null;
      }
      if (back != null) {
        values = back;
        notice = 'settings_restored_from_backup';
      } else if ((back = await migrate()) != null) {
        values = back!;
        notice = 'settings_restored_from_plugin';
      } else {
        notice = 'settings_reset';
      }
    }
    if (notice != null) AppLog.w('settings: $notice');
    final store = JsonFileStore._(file, values, migratedFrom, debounce, playbackInterval, isPlaying, now, writer ?? file.write, notice);
    if (mustWrite) await store.flush(force: true);
    return store;
  }

  /// The `values` of a settings file; throws [FormatException] for any other shape. A value of a type the
  /// plugin never stored is dropped (the next save heals it).
  static Map<String, Object> _decode(Object raw) {
    if (raw is! Map || raw['values'] is! Map) throw const FormatException('no values');
    return {
      for (final e in (raw['values'] as Map).entries)
        if (e.key is String) e.key as String: ?_clean(e.value),
    };
  }

  static Object? _clean(Object? v) => switch (v) {
    bool() || int() || double() || String() => v,
    List() when v.every((e) => e is String) => v.cast<String>().toList(),
    _ => null,
  };

  final AtomicJsonFile _file;
  final Map<String, Object> _values;
  final String? _migratedFrom;
  final Duration _debounce;
  final Duration _playbackInterval;
  final bool Function()? _isPlaying;
  final DateTime Function() _now;
  final Future<void> Function(Object json) _writer;
  bool _closed = false;

  /// What happened at load when it was not the plain case: `settings_restored_from_backup`,
  /// `settings_restored_from_plugin` or `settings_reset`; null otherwise.
  final String? notice;

  Timer? _timer;
  DateTime? _dirtySince;
  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);

  Map<String, Object?> get _json => {
    'format': 1,
    'savedAt': _now().millisecondsSinceEpoch,
    'migratedFrom': ?_migratedFrom,
    'values': _values,
  };

  void _changed() {
    if (_closed) return;
    final now = _now();
    final since = _dirtySince ??= now;
    var at = now.add(_debounce);
    if (_isPlaying?.call() ?? false) {
      final floor = _lastSave.add(_playbackInterval);
      if (floor.isAfter(at)) at = floor;
    }
    final cap = since.add(_maxDelay);
    if (at.isAfter(cap)) at = cap;
    _timer?.cancel();
    _timer = Timer(at.difference(now), () => flush().ignore()); // flush logs its own failures
  }

  Future<bool> _set(String key, Object value) async {
    _values[key] = value;
    _changed();
    return true;
  }

  @override
  Object? get(String key) => _values[key];
  T? _t<T>(String key) {
    final v = _values[key];
    return v is T ? v : null;
  }

  @override
  bool? getBool(String key) => _t<bool>(key);
  @override
  int? getInt(String key) => _t<int>(key);
  @override
  double? getDouble(String key) => _t<double>(key);
  @override
  String? getString(String key) => _t<String>(key);
  @override
  List<String>? getStringList(String key) => _t<List<String>>(key);

  @override
  Future<bool> setBool(String key, bool value) => _set(key, value);
  @override
  Future<bool> setInt(String key, int value) => _set(key, value);
  @override
  Future<bool> setDouble(String key, double value) => _set(key, value);
  @override
  Future<bool> setString(String key, String value) => _set(key, value);
  @override
  Future<bool> setStringList(String key, List<String> value) => _set(key, [...value]);
  @override
  Future<bool> remove(String key) async {
    if (_values.remove(key) != null) _changed();
    return true;
  }

  Iterable<String> get keys => _values.keys;

  /// Writes what is pending now (nothing if nothing changed, unless [force]) and completes when it is on disk.
  /// A failed write is logged and stays pending: the next change or flush retries it.
  @override
  Future<void> flush({bool force = false}) async {
    _timer?.cancel();
    _timer = null;
    if (_dirtySince == null && !force) return;
    final since = _dirtySince;
    _dirtySince = null;
    _lastSave = _now();
    try {
      await _writer(_json);
    } on Object catch (e, st) {
      AppLog.e('settings.json not saved', e, st);
      _dirtySince = since ?? _now();
      _changed();
    }
  }

  /// Saves what is pending and stops the timer for good (a later change stays in memory).
  Future<void> close() async {
    await flush();
    _closed = true;
  }

  /// The copy of a settings file that started fine (call once settled).
  Future<void> makeBackup() async {
    await flush();
    try {
      await _file.makeBackup();
    } on Object catch (e, st) {
      AppLog.w('settings.json.bak not written', e, st);
    }
  }
}

/// The one store of the desktop app, once [installDesktopSettingsFile] ran.
JsonFileStore? desktopSettingsFile;

/// Writes the pending settings now (pause, window close, restart, update). No-op off the desktop.
Future<void> flushDesktopSettings() async => await desktopSettingsFile?.flush();

/// Linux and Windows: makes every `SharedPreferences` (SettingsStore and the services that still take it,
/// D-943) read and write [store]: one file, no split between it and the plugin's. Call before the first
/// `SharedPreferences.getInstance()`.
void installDesktopSettingsFile(JsonFileStore store) {
  desktopSettingsFile = store;
  SharedPreferencesStorePlatform.instance = JsonFilePreferencesPlatform(store);
}

/// The plugin interface over [JsonFileStore]; keys come with the plugin's `flutter.` prefix.
class JsonFilePreferencesPlatform extends SharedPreferencesStorePlatform {
  JsonFilePreferencesPlatform(this._store);

  final JsonFileStore _store;

  String _bare(String key) => key.startsWith(pluginKeyPrefix) ? key.substring(pluginKeyPrefix.length) : key;

  @override
  Future<bool> remove(String key) => _store.remove(_bare(key));

  @override
  Future<bool> setValue(String valueType, String key, Object value) => switch (value) {
    final bool v => _store.setBool(_bare(key), v),
    final int v => _store.setInt(_bare(key), v),
    final double v => _store.setDouble(_bare(key), v),
    final String v => _store.setString(_bare(key), v),
    final List v => _store.setStringList(_bare(key), v.cast<String>()),
    _ => Future.value(false),
  };

  @override
  Future<bool> clear() async {
    for (final k in _store.keys.toList()) {
      await _store.remove(k);
    }
    return true;
  }

  @override
  Future<bool> clearWithParameters(ClearParameters parameters) => clear();

  @override
  Future<Map<String, Object>> getAll() async => {
    for (final k in _store.keys) '$pluginKeyPrefix$k': _store.get(k)!,
  };

  @override
  Future<Map<String, Object>> getAllWithParameters(GetAllParameters parameters) async => {
    for (final e in (await getAll()).entries)
      if (e.key.startsWith(parameters.filter.prefix)) e.key: e.value,
  };
}
