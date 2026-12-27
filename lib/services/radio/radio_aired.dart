import 'dart:async';
import 'dart:io';

import '../../core/app_log.dart';
import '../../core/files/atomic_file.dart';
import '../../core/pending_writes.dart';
import '../../core/radio/radio_station.dart';

import 'icy_title.dart';

/// How long a song stays in «Appena passati», and the most rows kept.
const kAiredKeep = Duration(days: 7);
const kAiredMax = 500;

/// A station's song is not saved again within this time, whatever it announced in between.
const _repeatWindow = Duration(minutes: 30);

/// A song a station aired while the user was listening.
class AiredSong {
  const AiredSong({
    required this.stationId,
    required this.stationName,
    required this.at,
    required this.artist,
    required this.title,
    required this.doubtful,
  });

  final String stationId;
  final String stationName;

  /// When it was announced (local time).
  final DateTime at;

  /// Empty when the station's text had no separator.
  final String artist;
  final String title;

  /// The split may be wrong: let the user choose among the search results.
  final bool doubtful;

  Map<String, Object> toJson() => {
    's': stationId,
    'n': stationName,
    'w': at.millisecondsSinceEpoch,
    'a': artist,
    't': title,
    if (doubtful) 'd': true,
  };

  static AiredSong? fromJson(Object? j) => switch (j) {
    {'s': final String s, 'n': final String n, 'w': final int w, 'a': final String a, 't': final String t} => AiredSong(
      stationId: s,
      stationName: n,
      at: DateTime.fromMillisecondsSinceEpoch(w),
      artist: a,
      title: t,
      doubtful: j['d'] == true,
    ),
    _ => null,
  };
}

/// «Appena passati»: one small JSON file on this device only (not in the backup, not synced).
/// Operations run one at a time; a failure is logged.
class RadioAiredStore {
  RadioAiredStore(this._path, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final Future<String> Function() _path;
  final DateTime Function() _now;
  final _changes = StreamController<List<AiredSong>>.broadcast();
  AtomicJsonFile? _file;
  List<AiredSong>? _songs; // newest first
  Future<void> _tail = Future.value();

  Future<T> _queued<T>(Future<T> Function() op) {
    final done = _tail.then((_) => op());
    _tail = done.then<void>((_) {}, onError: (Object _) {});
    return done;
  }

  /// A new «on air» [text] of [station]. Adverts, the station's name and a repeat of that station's
  /// latest song are not saved. Does not wait.
  void record(RadioStation station, String text) {
    final song = splitIcyTitle(text, station.name);
    if (song == null) return;
    final at = _now();
    PendingWrites.track(
      _queued(() async {
        final list = await _load();
        // Expired rows block nothing.
        final mine = _recent(list).where((s) => s.stationId == station.id);
        bool same(AiredSong s) =>
            s.artist.toLowerCase() == song.artist.toLowerCase() && s.title.toLowerCase() == song.title.toLowerCase();
        // Any recent row: stations alternate the song with a slogan.
        if (mine.any((s) => same(s) && at.difference(s.at).abs() < _repeatWindow)) return;
        // Still the latest one, much later (a constant title): its row takes the new time.
        final stale = mine.take(1).where(same).firstOrNull;
        await _save([
          AiredSong(
            stationId: station.id,
            stationName: station.name,
            at: at,
            artist: song.artist,
            title: song.title,
            doubtful: song.doubtful,
          ),
          ...list.where((s) => !identical(s, stale)),
        ]);
      }),
      'radio aired song',
    );
  }

  /// The songs of the last [kAiredKeep], newest first.
  Future<List<AiredSong>> all() => _queued(() async => _recent(await _load()));

  /// [all], then again after every change.
  Stream<List<AiredSong>> watch() async* {
    final later = StreamController<List<AiredSong>>();
    final sub = _changes.stream.listen(later.add); // before reading: no change is lost
    try {
      yield await all();
      yield* later.stream;
    } finally {
      await sub.cancel();
      unawaited(later.close().catchError((Object e, StackTrace st) => AppLog.w('aired watch not closed', e, st)));
    }
  }

  /// «Svuota».
  Future<void> clear() => _queued(() async {
    await _load();
    await _save(const []);
  });

  Future<void> close() => _changes.close();

  List<AiredSong> _recent(List<AiredSong> list) {
    final now = _now();
    final limit = now.subtract(kAiredKeep);
    // Rows dated ahead come from a clock set wrong: they would never expire.
    final ahead = now.add(const Duration(days: 1));
    return List.unmodifiable(list.where((s) => s.at.isAfter(limit) && !s.at.isAfter(ahead)).take(kAiredMax));
  }

  Future<List<AiredSong>> _load() async {
    final cached = _songs;
    if (cached != null) return cached;
    final file = _file ??= AtomicJsonFile(File(await _path()));
    var list = <AiredSong>[];
    try {
      final doc = await file.read();
      if (doc is List) list = [for (final j in doc) ?AiredSong.fromJson(j)];
    } on Object catch (e, st) {
      AppLog.w('radio aired songs unreadable, starting empty', e, st);
    }
    return _songs = list;
  }

  Future<void> _save(List<AiredSong> list) async {
    final next = _recent(list);
    _songs = next;
    if (!_changes.isClosed) _changes.add(next);
    await _file!.write([for (final s in next) s.toJson()]);
  }
}
