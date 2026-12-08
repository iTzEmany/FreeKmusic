import 'dart:convert';

import '../audio/play_queue.dart' show PlayRepeat;
import '../../data/backup/user_data.dart';
import 'continue_limits.dart' show continueFileHeader, kLeaseHexLength, kSecretHexLength;
import '../../data/sync/playlist_sync.dart' show RemotePlaylist;

/// Most tracks an instant carries (D-775); more are cut from the start of the queue.
const kMaxContinueTracks = 5000;

/// Encoded size of the tracks a snapshot carries: the signed request limit is 1 MiB (offer_node.dart), keep room.
const kMaxContinueBytes = 900 * 1024;

/// Longest position or age taken from the other device (24 h); beyond it the snapshot is not believed.
const kMaxContinueMs = 24 * 3600 * 1000;
const kMaxContinueName = 512;

/// Where the departure serves the files the arrival lacks (D-779): its HTTP port (the host is the one the
/// arrival reached it at), the lease and its secret (header `x-continue-file`).
final _leaseRe = RegExp('^[0-9a-f]{$kLeaseHexLength}\$');
final _secretRe = RegExp('^[0-9a-f]{$kSecretHexLength}\$');

class ContinueLanInfo {
  const ContinueLanInfo({required this.port, required this.lease, required this.secret, this.servable});

  final int port;
  final String lease;
  final String secret;

  /// Sorted queue indices the departure can serve; null = unknown (an older peer): the arrival then guesses.
  final List<int>? servable;

  /// Run-length encoded on the wire as `[start, length, start, length, ...]` (a long queue stays small).
  Map<String, Object?> toJson() => {'port': port, 'lease': lease, 'secret': secret, 'servable': ?_encode(servable)};

  static List<int>? _encode(List<int>? idx) {
    if (idx == null) return null;
    final out = <int>[];
    for (final i in idx) {
      if (out.isNotEmpty && out[out.length - 2] + out.last == i) {
        out[out.length - 1]++;
      } else {
        out..add(i)..add(1);
      }
    }
    return out;
  }

  /// Runs of ascending, non overlapping, in-range indices (below [count]) and at most [kMaxContinueTracks] of
  /// them; anything else is ignored (null = the old guessing behavior).
  static List<int>? _decode(Object? j, int? count) {
    if (j is! List || count == null || j.length.isOdd || j.length > 2 * kMaxContinueTracks) return null;
    final out = <int>[];
    var next = 0;
    for (var k = 0; k < j.length; k += 2) {
      final start = j[k], len = j[k + 1];
      if (start is! int || len is! int || len < 1 || start < next || len > count - start) return null;
      for (var i = start; i < start + len; i++) {
        out.add(i);
      }
      next = start + len;
    }
    return out;
  }

  /// Null for anything malformed. [trackCount]: tracks of the snapshot, to check `servable` against.
  static ContinueLanInfo? fromJson(Object? j, {int? trackCount}) {
    if (j is! Map) return null;
    final port = j['port'], lease = j['lease'], secret = j['secret'];
    if (port is! int || port < 1 || port > 65535) return null;
    // Exactly what ContinueLeases generates: it goes raw into a URL path and a header.
    if (lease is! String || !_leaseRe.hasMatch(lease)) return null;
    if (secret is! String || !_secretRe.hasMatch(secret)) return null;
    return ContinueLanInfo(port: port, lease: lease, secret: secret, servable: _decode(j['servable'], trackCount));
  }

  /// Address of track [n] on [host], and the header that opens it.
  Uri uriOf(String host, int n) => Uri(scheme: 'http', host: host, port: port, path: '/continue/$lease/file/$n');

  Map<String, String> get headers => {continueFileHeader: secret};
}

/// What is playing on a device, as «Continua qui» moves it to another (R-278..R-283).
class ContinueSnapshot {
  const ContinueSnapshot({
    required this.tracks,
    required this.index,
    required this.positionMs,
    required this.readAtMs,
    this.playing = true,
    this.userAhead = 0,
    this.shuffle = false,
    this.repeat = PlayRepeat.off,
    this.contextKind,
    this.contextName,
    this.volume = 1,
    this.lan,
    this.paths = const [],
    this.dropped = 0,
  });

  final List<TrackRef> tracks;
  final int index;
  final int positionMs;

  /// Local clock (ms since epoch) when [positionMs] was read. It never travels: [toJson] sends the age and
  /// [fromJson] counts it back on the clock of the receiver, so the two clocks need not agree.
  final int readAtMs;
  final bool playing;
  final int userAhead;
  final bool shuffle;
  final PlayRepeat repeat;
  final int? contextKind;
  final String? contextName;

  /// App volume, 0..1.
  final double volume;

  /// Where the missing files can be fetched; null = nowhere (also from a version without it).
  final ContinueLanInfo? lan;

  /// File of each track by index, null where it cannot be served. Departure only: it never travels.
  final List<String?> paths;

  /// Queue entries from the current one on that the departure could not describe (left out of [tracks]).
  final int dropped;

  ContinueSnapshot withLan(ContinueLanInfo l) => ContinueSnapshot(
        tracks: tracks, index: index, positionMs: positionMs, readAtMs: readAtMs, playing: playing,
        userAhead: userAhead, shuffle: shuffle, repeat: repeat, contextKind: contextKind,
        contextName: contextName, volume: volume, lan: l, paths: paths, dropped: dropped,
      );

  TrackRef get current {
    assert(index < tracks.length);
    return tracks[index];
  }
  String get title => current.title;
  String? get artist => current.artist;

  /// Where the track is at [now]: the position plus the time since it was read, if it was playing; never past
  /// the end of the track.
  Duration positionAt(DateTime now) {
    final elapsed = playing ? (now.millisecondsSinceEpoch - readAtMs).clamp(0, kMaxContinueMs) : 0;
    var ms = positionMs + elapsed;
    final end = current.durationMs;
    if (end > 0 && ms > end) ms = end;
    return Duration(milliseconds: ms);
  }

  /// [now]: the clock of the one that sends (the age of the reading is measured on it).
  Map<String, Object?> toJson({DateTime? now}) => {
        'tracks': [for (final t in tracks) t.toJson()],
        'index': index,
        'positionMs': positionMs,
        'ageMs': ((now ?? DateTime.now()).millisecondsSinceEpoch - readAtMs).clamp(0, kMaxContinueMs),
        'playing': playing,
        'userAhead': userAhead,
        'shuffle': shuffle,
        'repeat': repeat.name,
        'contextKind': contextKind,
        'contextName': contextName,
        'volume': volume,
        'lan': ?lan?.toJson(),
        if (dropped > 0) 'dropped': dropped,
      };

  /// Null for anything malformed or over the limits: what the other device sends is not trusted.
  static ContinueSnapshot? fromJson(Object? j, {DateTime? now}) {
    if (j is! Map) return null;
    final tracks = j['tracks'], index = j['index'], pos = j['positionMs'], age = j['ageMs'];
    final ahead = j['userAhead'], vol = j['volume'], kind = j['contextKind'], name = j['contextName'];
    if (tracks is! List || tracks.isEmpty || tracks.length > kMaxContinueTracks) return null;
    if (index is! int || index < 0 || index >= tracks.length) return null;
    if (pos is! int || pos < 0 || pos > kMaxContinueMs || age is! int || age < 0 || age > kMaxContinueMs) return null;
    if (ahead is! int || ahead < 0 || ahead >= tracks.length) return null;
    if (vol is! num || !vol.isFinite || vol < 0 || vol > 1) return null;
    if (j['playing'] is! bool || j['shuffle'] is! bool) return null;
    final dropped = j['dropped'] ?? 0;
    if (dropped is! int || dropped < 0 || dropped > kMaxContinueTracks * 10) return null;
    if (kind != null && kind is! int) return null;
    if (name != null && (name is! String || name.length > kMaxContinueName)) return null;
    final repeat = PlayRepeat.values.where((r) => r.name == j['repeat']).firstOrNull;
    if (repeat == null) return null;
    final lan = j['lan'] == null ? null : ContinueLanInfo.fromJson(j['lan'], trackCount: tracks.length);
    if (j['lan'] != null && lan == null) return null;
    try {
      return ContinueSnapshot(
        tracks: [for (final t in tracks) RemotePlaylist.parseTrackRef(t)],
        index: index,
        positionMs: pos,
        readAtMs: (now ?? DateTime.now()).millisecondsSinceEpoch - age,
        playing: j['playing'] as bool,
        userAhead: ahead,
        shuffle: j['shuffle'] as bool,
        repeat: repeat,
        contextKind: kind as int?,
        contextName: name as String?,
        volume: vol.toDouble(),
        lan: lan,
        dropped: dropped,
      );
    } on FormatException {
      return null;
    }
  }
}

/// The snapshot of a player's values; [refOf] gives the portable reference of a queue id (null = not portable,
/// the track is left out). Null when nothing is left to play.
ContinueSnapshot? buildContinueSnapshot({
  required List<int> ids,
  required int index,
  required Duration position,
  required bool playing,
  required int userAhead,
  required bool shuffle,
  required PlayRepeat repeat,
  required ({int kind, String? name})? context,
  required double volume,
  required TrackRef? Function(int id) refOf,
  String? Function(int id)? pathOf,
  required DateTime now,
}) {
  var tracks = <TrackRef>[];
  var paths = <String?>[];
  var at = 0; // kept tracks before [index]: the current one, or the next kept if it was left out
  var currentKept = false;
  var dropped = 0;
  for (var i = 0; i < ids.length; i++) {
    final r = refOf(ids[i]);
    if (r == null) {
      if (i >= index) dropped++;
      continue;
    }
    if (i < index) at++;
    if (i == index) currentKept = true;
    tracks.add(r);
    paths.add(pathOf?.call(ids[i]));
  }
  if (tracks.isEmpty) return null;
  if (at >= tracks.length) at = tracks.length - 1;
  // Too many or too big for the request limit: keep from the current track on (what is behind it is dropped).
  var total = 0;
  for (final t in tracks) {
    total += jsonEncode(t.toJson()).length + 1;
  }
  if (tracks.length > kMaxContinueTracks || total > kMaxContinueBytes) {
    var used = 0, stop = at;
    while (stop < tracks.length && stop - at < kMaxContinueTracks) {
      used += jsonEncode(tracks[stop].toJson()).length + 1;
      if (used > kMaxContinueBytes && stop > at) break;
      stop++;
    }
    if (stop < tracks.length) dropped += tracks.length - stop; // cut after the current one
    tracks = tracks.sublist(at, stop);
    paths = paths.sublist(at, stop);
    at = 0;
  }
  return ContinueSnapshot(
    tracks: tracks,
    index: at,
    positionMs: !currentKept || position.isNegative ? 0 : position.inMilliseconds,
    readAtMs: now.millisecondsSinceEpoch,
    playing: playing,
    userAhead: userAhead.clamp(0, tracks.length - 1),
    shuffle: shuffle,
    repeat: repeat,
    contextKind: context?.kind,
    contextName: (context?.name?.length ?? 0) > kMaxContinueName ? null : context?.name,
    volume: volume.clamp(0.0, 1.0),
    paths: paths,
    dropped: dropped,
  );
}
