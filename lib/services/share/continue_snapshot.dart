import '../audio/play_queue.dart' show PlayRepeat;
import '../backup/user_data.dart';
import 'playlist_sync.dart' show RemotePlaylist;

/// Most tracks an instant carries (D-775); more are cut from the start of the queue.
const kMaxContinueTracks = 5000;
const kMaxContinueName = 512;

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
  });

  final List<TrackRef> tracks;
  final int index;
  final int positionMs;

  /// Local clock (ms since epoch) when [positionMs] was read.
  final int readAtMs;
  final bool playing;
  final int userAhead;
  final bool shuffle;
  final PlayRepeat repeat;
  final int? contextKind;
  final String? contextName;

  /// App volume, 0..1.
  final double volume;

  TrackRef get current => tracks[index];
  String get title => current.title;
  String? get artist => current.artist;

  /// Where the track is at [now]: the position plus the time since it was read, if it was playing.
  Duration positionAt(DateTime now) {
    final elapsed = playing ? now.millisecondsSinceEpoch - readAtMs : 0;
    return Duration(milliseconds: positionMs + (elapsed > 0 ? elapsed : 0));
  }

  Map<String, Object?> toJson() => {
        'tracks': [for (final t in tracks) t.toJson()],
        'index': index,
        'positionMs': positionMs,
        'readAtMs': readAtMs,
        'playing': playing,
        'userAhead': userAhead,
        'shuffle': shuffle,
        'repeat': repeat.name,
        'contextKind': contextKind,
        'contextName': contextName,
        'volume': volume,
      };

  /// Null for anything malformed or over the limits: what the other device sends is not trusted.
  static ContinueSnapshot? fromJson(Object? j) {
    if (j is! Map) return null;
    final tracks = j['tracks'], index = j['index'], pos = j['positionMs'], read = j['readAtMs'];
    final ahead = j['userAhead'], vol = j['volume'], kind = j['contextKind'], name = j['contextName'];
    if (tracks is! List || tracks.isEmpty || tracks.length > kMaxContinueTracks) return null;
    if (index is! int || index < 0 || index >= tracks.length) return null;
    if (pos is! int || pos < 0 || read is! int) return null;
    if (ahead is! int || ahead < 0 || ahead >= tracks.length) return null;
    if (vol is! num || !vol.isFinite || vol < 0 || vol > 1) return null;
    if (j['playing'] is! bool || j['shuffle'] is! bool) return null;
    if (kind != null && kind is! int) return null;
    if (name != null && (name is! String || name.length > kMaxContinueName)) return null;
    final repeat = PlayRepeat.values.where((r) => r.name == j['repeat']).firstOrNull;
    if (repeat == null) return null;
    try {
      return ContinueSnapshot(
        tracks: [for (final t in tracks) RemotePlaylist.parseTrackRef(t)],
        index: index,
        positionMs: pos,
        readAtMs: read,
        playing: j['playing'] as bool,
        userAhead: ahead,
        shuffle: j['shuffle'] as bool,
        repeat: repeat,
        contextKind: kind as int?,
        contextName: name as String?,
        volume: vol.toDouble(),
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
  required DateTime now,
}) {
  var tracks = <TrackRef>[];
  var at = 0; // kept tracks before [index]: the current one, or the next kept if it was left out
  var currentKept = false;
  for (var i = 0; i < ids.length; i++) {
    final r = refOf(ids[i]);
    if (r == null) continue;
    if (i < index) at++;
    if (i == index) currentKept = true;
    tracks.add(r);
  }
  if (tracks.isEmpty) return null;
  if (at >= tracks.length) at = tracks.length - 1;
  if (tracks.length > kMaxContinueTracks) {
    tracks = tracks.sublist(at, at + kMaxContinueTracks > tracks.length ? tracks.length : at + kMaxContinueTracks);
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
  );
}
