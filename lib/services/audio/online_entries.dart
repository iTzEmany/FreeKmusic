import 'dart:async';

import '../../core/app_log.dart';
import '../../core/share/track_ref.dart';

import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart';
import '../../core/radio/radio_station.dart';
import '../../data/repositories/stream_key.dart' show displayArtist;

import '../../core/online/yt_types.dart';
/// One streamed (not owned) track: what to play and why it is there.
class OnlineEntry {
  const OnlineEntry({
    required this.id,
    required this.result,
    required this.addedAt,
    this.seedTitle,
    this.trackId,
    this.suggested = false,
  });

  final QueueId id;

  /// The shadow row (`kind = 2`) of this track, once the preparer made it.
  final int? trackId;
  final YtResult result;

  /// Put in the queue by Shuffle+ (not chosen by the user).
  final bool suggested;

  /// The library track this one is «similar to», if any.
  final String? seedTitle;
  final DateTime addedAt;
}

/// One radio station in the queue: a live stream, with no length.
class RadioEntry {
  const RadioEntry({required this.id, required this.station, required this.addedAt});

  final QueueId id;
  final RadioStation station;
  final DateTime addedAt;
}

/// A track streamed from another device on the LAN («Continua qui»): plain HTTP plus a header.
class LanSource {
  const LanSource({
    required this.uri,
    this.headers = const {},
    required this.title,
    this.artist,
    this.album,
    this.durationMs = 0,
    this.ref,
  });

  final Uri uri;
  final Map<String, String> headers;
  final String title;
  final String? artist, album;
  final int durationMs;

  /// The portable reference the departure sent: it lets this queue be described again and sent onward or back.
  final TrackRef? ref;
}

/// In-memory registry of the online entries of this session. Never written to
/// the database; ids are never reused, even after [forget].
/// Negative ids also hold radio stations and LAN sources (another device's file, «Continua qui»).
///
/// It cannot grow without bound (F-124): a registration that finds [maxEntries] entries,
/// or any older than [maxAge], drops the unreferenced ones. Never dropped: what [keep] names (the
/// queue, the current track, the list playback came from, what an undo may bring back) and what is
/// younger than [grace] (a list being registered before it reaches the queue).
class OnlineEntries {
  OnlineEntries({DateTime Function()? now, this.maxEntries = 2000, this.maxAge = const Duration(hours: 12), this.grace = const Duration(minutes: 2)})
      : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final int maxEntries;
  final Duration maxAge, grace;

  /// The ids still in use outside the registry; null: none known, nothing is pruned.
  Set<int> Function()? keep;
  final Map<QueueId, DateTime> _born = {};
  final Map<QueueId, OnlineEntry> _entries = {};
  final Map<QueueId, RadioEntry> _radios = {};
  final Map<String, QueueId> _radioIds = {};
  final Map<QueueId, LanSource> _lans = {};
  int _last = 0;

  QueueId _next() {
    prune();
    final id = QueueId(--_last);
    _born[id] = _now();
    return id;
  }

  /// Drops the old and the surplus entries nobody refers to (see the class doc).
  void prune() {
    final now = _now();
    // Cheap checks first: [keep] builds sets of the whole queue.
    if (keep == null || _born.length < maxEntries && !_born.values.any((t) => now.difference(t) > maxAge)) return;
    final Set<int> kept;
    try {
      kept = keep!();
    } on Object catch (e, st) {
      AppLog.w('could not read the ids in use: the registry is not pruned this time', e, st);
      return;
    }
    final candidates = [
      for (final e in _born.entries)
        if (!kept.contains(e.key.value) && now.difference(e.value) > grace) e,
    ]..sort((a, b) => a.value.compareTo(b.value)); // the oldest first
    var left = _born.length;
    for (final e in candidates) {
      if (left < maxEntries && now.difference(e.value) <= maxAge) break;
      forget(e.key);
      left--;
    }
  }

  QueueId registerLan(LanSource s) {
    final id = _next();
    _lans[id] = s;
    return id;
  }

  LanSource? lanOf(QueueId id) => _lans[id];

  bool isLanId(QueueId id) => _lans.containsKey(id);

  QueueId register(YtResult result, {String? seedTitle, bool suggested = false}) {
    final id = _next();
    _entries[id] = OnlineEntry(
      id: id,
      result: result,
      seedTitle: seedTitle,
      suggested: suggested,
      addedAt: _now(),
    );
    return id;
  }

  /// Registers [station] and returns its id; the same station keeps its id
  /// for the session, so a queue built twice from one list stays the same.
  QueueId registerRadio(RadioStation station) {
    final known = _radioIds[station.id];
    if (known != null) {
      _radios[known] = RadioEntry(id: known, station: station, addedAt: _radios[known]!.addedAt);
      _born[known] = _now(); // registered again: it gets the grace, a list may still be building
      return known;
    }
    final id = _next();
    _radioIds[station.id] = id;
    _radios[id] = RadioEntry(id: id, station: station, addedAt: _now());
    return id;
  }

  bool isRadioId(QueueId id) => _radios.containsKey(id);

  RadioEntry? radioOf(QueueId id) => _radios[id];

  final _bound = StreamController<QueueId>.broadcast();

  /// Ids of the entries that just got their shadow row.
  Stream<QueueId> get bound => _bound.stream;

  void bindRow(QueueId id, int rowId) {
    final e = _entries[id];
    if (e == null) return;
    _entries[id] = OnlineEntry(
        id: id, result: e.result, addedAt: e.addedAt, seedTitle: e.seedTitle, trackId: rowId, suggested: e.suggested);
    _bound.add(id);
  }

  /// The row [from] was merged into [to]: its entries follow.
  void rebindRow(int from, int to) {
    for (final e in _entries.values.toList()) {
      if (e.trackId == from) bindRow(e.id, to);
    }
  }

  /// The rows [ids] were deleted: entries bound to them are streams again, not tied to a dead id.
  void unbindRows(Set<int> ids) {
    for (final e in _entries.values.toList()) {
      if (e.trackId == null || !ids.contains(e.trackId)) continue;
      _entries[e.id] = OnlineEntry(id: e.id, result: e.result, addedAt: e.addedAt, seedTitle: e.seedTitle, suggested: e.suggested);
    }
  }

  OnlineEntry? operator [](QueueId id) => _entries[id];

  /// The ids of the stream entries registered for [r] (one video can be
  /// suggested, and so registered, more than once).
  List<QueueId> idsOf(YtResult r) => [
        for (final e in _entries.values)
          if (e.result.indexKey == r.indexKey) e.id
      ];

  /// Same as `[]`, readable after a `?.` or `?` in an expression.
  OnlineEntry? entryOf(QueueId id) => _entries[id];

  void forget(QueueId id) {
    _born.remove(id);
    _entries.remove(id);
    _lans.remove(id);
    final radio = _radios.remove(id);
    if (radio != null) _radioIds.remove(radio.station.id);
  }

  /// A synthetic track for screens, notification and MPRIS. Never stored.
  Track? trackOf(QueueId id) {
    final radio = _radios[id];
    if (radio != null) return _radioTrack(radio);
    final lan = _lans[id];
    if (lan != null) return _lanTrack(id, lan);
    final e = _entries[id];
    if (e == null) return null;
    final r = e.result;
    return Track(hiddenByFolder: false, excludeFromStats: false, saved: false, coverSource: 0, 
      id: id.value,
      path: 'online:${r.source.name}:${r.id}',
      title: r.title,
      artist: displayArtist(r),
      album: r.album,
      albumKey: '',
      durationMs: r.duration?.inMilliseconds ?? 0,
      format: 'online',
      sizeBytes: 0,
      mtimeMs: 0,
      hasCover: false,
      coverKey: null,
      isFavorite: false,
      enrichStatus: 0,
      userEdited: false,
      missing: false,
      ignored: false,
      kind: kMusicKind,
      addedAt: e.addedAt.millisecondsSinceEpoch,
      playCount: 0,
    );
  }

  Track _lanTrack(QueueId id, LanSource s) => Track(hiddenByFolder: false, excludeFromStats: false, saved: false, coverSource: 0,
        id: id.value,
        path: 'lan:${id.value}',
        title: s.title,
        artist: s.artist ?? '',
        album: s.album ?? '',
        albumKey: '',
        durationMs: s.durationMs,
        format: 'lan',
        sizeBytes: 0,
        mtimeMs: 0,
        hasCover: false,
        coverKey: null,
        isFavorite: false,
        enrichStatus: 0,
        userEdited: false,
        missing: false,
        ignored: false,
        kind: kMusicKind,
        addedAt: _now().millisecondsSinceEpoch,
        playCount: 0,
      );

  Track _radioTrack(RadioEntry e) => Track(hiddenByFolder: false, excludeFromStats: false, saved: false, coverSource: 0, 
        id: e.id.value,
        path: 'online:radio:${e.station.id}',
        title: e.station.name,
        artist: '',
        album: '',
        albumKey: '',
        durationMs: 0,
        format: 'online',
        sizeBytes: 0,
        mtimeMs: 0,
        hasCover: false,
        coverKey: null,
        isFavorite: false,
        enrichStatus: 0,
        userEdited: false,
        missing: false,
        ignored: false,
        kind: kMusicKind,
        addedAt: e.addedAt.millisecondsSinceEpoch,
        playCount: 0,
      );
}
