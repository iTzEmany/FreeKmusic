import '../data/backup/track_resolver.dart';
import '../data/backup/user_data.dart';
import '../services/audio/online_entries.dart' show LanSource;
import '../services/audio/play_queue.dart' show PlayRepeat;
import '../services/share/continue_routes.dart';
import '../services/share/discovery.dart' show Peer;

/// Largest difference of length between a track and its copy for them to be the same song (R95).
const kContinueDurationToleranceMs = 3000;

class ContinueNowPlaying {
  const ContinueNowPlaying({required this.title, required this.artist, required this.playing, this.key = ''});

  final String title;
  final String artist;
  final bool playing;

  /// Same song, same key on every device (see [continueTrackKey]).
  final String key;
}

/// «Continua qui da NOME»: a device of mine plays now and this one does not play the same thing (172.3).
/// The pill calls `ContinueController.takeFrom(peerId)`; its X calls `dismissSuggestion(trackKey)`.
class ContinueSuggestion {
  const ContinueSuggestion({
    required this.peerId,
    required this.peerName,
    required this.title,
    required this.artist,
    required this.trackKey,
  });

  /// [artist] is '' when unknown.
  final String peerId, peerName, title, artist, trackKey;

  @override
  bool operator ==(Object other) =>
      other is ContinueSuggestion && other.peerId == peerId && other.trackKey == trackKey && other.title == title;

  @override
  int get hashCode => Object.hash(peerId, trackKey, title);
}

class ContinuePeer {
  const ContinuePeer({required this.peer, this.capable = false, this.reachable = true, this.nowPlaying});

  final Peer peer;

  /// Speaks «Continua qui» (false: an older version, «Aggiorna l'app»).
  final bool capable;

  /// Answered the last time it was asked.
  final bool reachable;
  final ContinueNowPlaying? nowPlaying;

  String get name => peer.name;
  String get id => peer.id;
}

class ContinueState {
  const ContinueState({
    this.peers = const [],
    this.listeningOnId,
    this.listeningOnName,
    this.busy = false,
    this.lanFailed = 0,
    this.suggestion,
  });

  /// See [continueSuggestionProvider].
  final ContinueSuggestion? suggestion;

  final List<ContinuePeer> peers;

  /// Set on the departure after the arrival took over: «In ascolto su NOME · Riprendi qui».
  final String? listeningOnId;
  final String? listeningOnName;
  final bool busy;

  /// Tracks of the last queue taken that failed over the LAN (skipped while playing).
  final int lanFailed;
}

/// What a track of a received snapshot becomes on the arrival.
sealed class ContinueTrack {
  const ContinueTrack();
}

/// A track of this library (queue id of the database).
class ContinueLocal extends ContinueTrack {
  const ContinueLocal(this.id);
  final int id;
}

/// An online track, already registered for streaming here (negative queue id).
class ContinueOnline extends ContinueTrack {
  const ContinueOnline(this.id);
  final int id;
}

/// A track missing here, fetched from the departure over the LAN (D-779).
class ContinueLan extends ContinueTrack {
  const ContinueLan(this.source);
  final LanSource source;
}

/// A track that cannot play here: counted in «N brani saltati».
class ContinueSkipped extends ContinueTrack {
  const ContinueSkipped();
}

class ContinueOutcome {
  const ContinueOutcome({this.failure, this.skipped = 0, this.peerName = ''});

  final ContinueFailure? failure;

  /// Tracks of the queue left out here (missing, or online with no network).
  final int skipped;
  final String peerName;

  bool get ok => failure == null;
}

/// Everything the player holds that «Continua qui» moves, in queue ids of this device.
class PlayerState {
  const PlayerState({
    required this.ids,
    required this.index,
    required this.position,
    required this.playing,
    required this.userAhead,
    required this.shuffle,
    required this.repeat,
    required this.context,
    required this.volume,
  });

  final List<int> ids;
  final int index;
  final Duration position;
  final bool playing;
  final int userAhead;
  final bool shuffle;
  final PlayRepeat repeat;
  final ({int kind, String? name})? context;
  final double volume;
}

/// The player and library as «Continua qui» sees them; a test replaces it.
abstract class ContinuePlayer {
  PlayerState read();

  /// Portable reference of each id of [ids] that has one.
  Future<Map<int, TrackRef>> refsOf(List<int> ids);

  /// Local path of each of [ids] that is a file of the library (what the LAN route serves).
  Future<Map<int, String>> pathsOf(List<int> ids);

  /// What each of [refs] is here: a library id, an online id, or [ContinueSkipped] (missing, or online and not
  /// playable now). Never a [ContinueLan]: the controller chooses that for the skipped ones.
  Future<List<ContinueTrack>> resolve(List<TrackRef> refs);

  /// The queue id of a track fetched over the LAN.
  int registerLan(LanSource s);

  /// Drops a LAN entry that never got in the queue.
  void forgetLan(int id);

  /// Called with the queue id of a LAN track that failed to play.
  set onLanFailed(void Function(int id)? f);

  /// Replaces the queue and everything with it; plays if [play], else waits paused.
  Future<void> write(PlayerState s, {required bool play});

  Future<void> pause();
  Future<void> play();
}

/// [refs] resolved in a library: the id of each, null if there is none or its length differs by more than
/// the tolerance (a song with the same name and another length is another song, R95). [durationOf] gives the
/// length of the found ids.
Future<List<int?>> resolveContinueRefs(
  List<TrackRef> refs,
  TrackResolver resolver,
  Future<Map<int, int>> Function(Iterable<int> ids) durationOf,
) async {
  final found = [for (final r in refs) r.streamKey != null ? null : resolver.resolve(r)];
  final durations = await durationOf({for (final i in found) ?i});
  return [
    for (var i = 0; i < refs.length; i++)
      if (found[i] case final id? when _sameLength(refs[i].durationMs, durations[id] ?? 0)) id else null,
  ];
}

bool _sameLength(int a, int b) => a <= 0 || b <= 0 || (a - b).abs() <= kContinueDurationToleranceMs;

