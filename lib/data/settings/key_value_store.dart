import 'package:shared_preferences/shared_preferences.dart';

/// The subset of key-value storage the settings layer uses (F-205). The app
/// reads and writes through [SharedPreferencesStore]; tests may use [MemoryKeyValueStore].
abstract class KeyValueStore {
  Object? get(String key);
  bool? getBool(String key);
  int? getInt(String key);
  double? getDouble(String key);
  String? getString(String key);
  List<String>? getStringList(String key);

  Future<bool> setBool(String key, bool value);
  Future<bool> setInt(String key, int value);
  Future<bool> setDouble(String key, double value);
  Future<bool> setString(String key, String value);
  Future<bool> setStringList(String key, List<String> value);
  Future<bool> remove(String key);

  /// Waits until every write made so far is stored.
  Future<void> flush();
}

/// The single place that opens the platform preferences (outside `jam_secret_store`, D-269).
Future<SharedPreferences> openSharedPreferences() => SharedPreferences.getInstance();

class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore(this._p);

  static Future<SharedPreferencesStore> open() async => SharedPreferencesStore(await openSharedPreferences());

  final SharedPreferences _p;

  @override
  Object? get(String key) => _p.get(key);
  @override
  bool? getBool(String key) => _p.getBool(key);
  @override
  int? getInt(String key) => _p.getInt(key);
  @override
  double? getDouble(String key) => _p.getDouble(key);
  @override
  String? getString(String key) => _p.getString(key);
  @override
  List<String>? getStringList(String key) => _p.getStringList(key);
  @override
  Future<bool> setBool(String key, bool value) => _p.setBool(key, value);
  @override
  Future<bool> setInt(String key, int value) => _p.setInt(key, value);
  @override
  Future<bool> setDouble(String key, double value) => _p.setDouble(key, value);
  @override
  Future<bool> setString(String key, String value) => _p.setString(key, value);
  @override
  Future<bool> setStringList(String key, List<String> value) => _p.setStringList(key, value);
  @override
  Future<bool> remove(String key) => _p.remove(key);

  /// The legacy API writes through at once: reloading from disk is the only wait left.
  @override
  Future<void> flush() => _p.reload();
}

/// In-memory store for tests.
class MemoryKeyValueStore implements KeyValueStore {
  MemoryKeyValueStore([Map<String, Object> initial = const {}]) : _m = {...initial};

  final Map<String, Object> _m;

  /// How many times [flush] was called.
  int flushes = 0;

  T? _t<T>(String key) {
    final v = _m[key];
    return v is T ? v : null;
  }

  @override
  Object? get(String key) => _m[key];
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

  Future<bool> _put(String key, Object value) async {
    _m[key] = value;
    return true;
  }

  @override
  Future<bool> setBool(String key, bool value) => _put(key, value);
  @override
  Future<bool> setInt(String key, int value) => _put(key, value);
  @override
  Future<bool> setDouble(String key, double value) => _put(key, value);
  @override
  Future<bool> setString(String key, String value) => _put(key, value);
  @override
  Future<bool> setStringList(String key, List<String> value) => _put(key, [...value]);
  @override
  Future<bool> remove(String key) async {
    _m.remove(key);
    return true;
  }
  @override
  Future<void> flush() async => flushes++;
}
