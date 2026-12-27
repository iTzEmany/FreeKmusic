import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/files/atomic_file.dart';
import 'near_you.dart';
import 'radio_browser_client.dart';
import '../../core/radio/radio_station.dart';
import 'regions.dart';

/// A list of stations and where it comes from.
class RadioList {
  const RadioList(this.stations, {this.stale = false, this.fetchedAt});

  final List<RadioStation> stations;

  /// Radio Browser could not be reached: this is the saved copy, older than
  /// [RadioCatalog.countryTtl].
  final bool stale;
  final DateTime? fetchedAt;
}

const kRadioPageSize = 50;

/// One page of a genre; [last]: the server has no more.
typedef RadioPage = ({List<RadioStation> stations, bool last});

typedef _Loaded = ({List<RadioStation> stations, bool stale, DateTime fetchedAt});

/// The default country: the system locale's, or Italy.
String defaultRadioCountry(String? localeCountryCode) {
  final cc = (localeCountryCode ?? '').trim().toUpperCase();
  return cc.length == 2 ? cc : kItalyCode;
}

/// What the Radio page reads: the country's stations (one download kept for
/// [countryTtl] in `<dir>/country_<CC>.json`) and searches kept in memory.
class RadioCatalog {
  RadioCatalog(
    this._client,
    this.dir, {
    DateTime Function()? now,
    this.countryTtl = const Duration(days: 7),
    this.searchTtl = const Duration(minutes: 10),
    this.searchCapacity = 30,
  }) : _now = now ?? DateTime.now;

  final RadioBrowserClient _client;

  /// `<appSupport>/radio`: the only thing «Svuota cache» deletes.
  final String dir;
  final DateTime Function() _now;
  final Duration countryTtl, searchTtl;
  final int searchCapacity;

  // Insertion order = least recently used first.
  final _searches = <String, (DateTime, RadioPage)>{};

  /// The country lists being read right now, shared by everyone who asks.
  final _loads = <String, Future<_Loaded>>{};

  String _file(String cc) => p.join(dir, 'country_${cc.toUpperCase()}.json');

  /// The stations of [countryCode], without repeats and most listened first;
  /// only those of [region] when given. Reading and filtering run off the UI
  /// thread. Offline with an old copy: the copy, marked stale. Calls for a
  /// country already being read share that read (one download).
  Future<RadioList> country(String countryCode, {RadioRegion? region}) async {
    final loaded = await _shared(countryCode.toUpperCase());
    return RadioList(await _selectOffThread(loaded.stations, region),
        stale: loaded.stale, fetchedAt: loaded.fetchedAt);
  }

  Future<_Loaded> _shared(String cc) => _loads[cc] ??= _load(cc).whenComplete(() {
        _loads.remove(cc); // a block: returning the removed future would await itself
      });

  Future<_Loaded> _load(String cc) async {
    final path = _file(cc);
    final saved = await _readOffThread(path);
    final now = _now();
    if (saved != null && _fresh(saved.fetchedAt, now, countryTtl)) {
      return (stations: saved.stations, stale: false, fetchedAt: saved.fetchedAt);
    }
    final List<RadioStation> fresh;
    try {
      fresh = await _client.byCountry(cc);
    } on Object catch (e, st) {
      final unreachable = e is RadioOffline || e is RadioUnavailable || e is RadioChanged;
      if (!unreachable || saved == null) {
        AppLog.w('radio: cannot read the list of $cc', e, st);
        rethrow;
      }
      AppLog.w('radio: using the old copy of $cc', e);
      return (stations: saved.stations, stale: true, fetchedAt: saved.fetchedAt);
    }
    try {
      await _writeOffThread(path, now.millisecondsSinceEpoch, fresh);
    } on Object catch (e, st) {
      AppLog.w('radio: cannot save the list of $cc', e, st);
    }
    return (stations: fresh, stale: false, fetchedAt: now);
  }

  /// Dated after now (the clock was set back): not fresh.
  static bool _fresh(DateTime stored, DateTime now, Duration ttl) =>
      !now.isBefore(stored) && now.difference(stored) < ttl;

  /// Search by name (at least 2 characters); the same one within [searchTtl]
  /// is answered from memory.
  Future<List<RadioStation>> search(String query, {String? countryCode}) async {
    final q = query.trim();
    if (q.length < 2) return const [];
    final page = await _cached('n|${q.toLowerCase()}|${countryCode ?? ''}',
        () async => (stations: await _client.search(name: q, countryCode: countryCode), last: true));
    return page.stations;
  }

  /// [limit] stations of a genre from [offset] (in server rows), most listened first.
  Future<RadioPage> byGenre(String tag,
          {String? countryCode, int offset = 0, int limit = kRadioPageSize}) =>
      _cached('t|${tag.toLowerCase()}|${countryCode ?? ''}|$offset|$limit', () async {
        final page = await _client.searchPage(
            tag: tag, countryCode: countryCode, offset: offset, limit: limit);
        return (stations: page.stations, last: page.raw < limit);
      });

  Future<RadioPage> _cached(String key, Future<RadioPage> Function() load) async {
    final hit = _searches.remove(key);
    if (hit != null && _fresh(hit.$1, _now(), searchTtl)) {
      _searches[key] = hit;
      return hit.$2;
    }
    final loaded = await load();
    final result = (stations: dedupe(loaded.stations), last: loaded.last);
    _searches[key] = (_now(), result);
    while (_searches.length > searchCapacity) {
      _searches.remove(_searches.keys.first);
    }
    return result;
  }

  /// Forgets the in-memory searches (the files are the cache cleaner's).
  void clearMemory() => _searches.clear();
}

class _Saved {
  const _Saved(this.stations, this.fetchedAt);

  final List<RadioStation> stations;
  final DateTime fetchedAt;
}

List<RadioStation> _select(List<RadioStation> all, RadioRegion? region) =>
    region == null ? dedupe(all) : nearYou(all, region);

// Top level, so that the isolate closures capture only their arguments.
Future<List<RadioStation>> _selectOffThread(List<RadioStation> all, RadioRegion? region) =>
    Isolate.run(() => _select(all, region));

Future<_Saved?> _readOffThread(String path) => Isolate.run(() => _readCountry(path));

Future<void> _writeOffThread(String path, int fetchedAt, List<RadioStation> stations) =>
    Isolate.run(() => _writeCountry(path, fetchedAt, stations));

_Saved? _readCountry(String path) {
  final file = File(path);
  try {
    if (!file.existsSync()) return null;
    final j = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final all = [
      for (final e in (j['stations'] as List? ?? const []))
        ?RadioStation.fromJson(e as Map),
    ];
    return _Saved(all,
        DateTime.fromMillisecondsSinceEpoch((j['fetchedAt'] as num).toInt()));
  } on Object catch (e, st) {
    AppLog.w('radio: unreadable copy $path', e, st);
    return null;
  }
}

Future<void> _writeCountry(String path, int fetchedAt, List<RadioStation> stations) async {
  final file = File(path);
  file.parent.createSync(recursive: true);
  await writeAtomic(
    file,
    utf8.encode(
      jsonEncode({
        'fetchedAt': fetchedAt,
        'stations': [for (final s in stations) s.toJson()],
      }),
    ),
  );
}
