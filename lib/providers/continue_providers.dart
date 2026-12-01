import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/constants.dart' show kEnableYoutube;
import '../data/repositories/backup_queries.dart' show trackRefFor;
import '../data/repositories/playlist_sync_repository.dart';
import '../services/audio/online_entries.dart' show isOnlineId;
import '../services/audio/play_queue.dart' show PlayRepeat;
import '../services/backup/track_resolver.dart';
import '../services/backup/user_data.dart';
import '../services/share/continue_routes.dart';
import '../services/share/continue_snapshot.dart';
import '../services/share/discovery.dart' show Peer;
import '../services/stream/stream_key.dart' show displayArtist, isStreamKey, streamResultOf;
import 'database_providers.dart';
import 'jam_providers.dart';
import 'player_providers.dart';
import 'share_hub.dart';
import 'share_providers.dart';
import 'shuffle_plus_providers.dart' show networkProbeProvider;

/// How long «Annulla» works on the arrival (D-777).
const kContinueUndoWindow = Duration(seconds: 10);

/// Longest wait for the other device.
const kContinueTimeout = Duration(seconds: 15);

/// Largest difference of length between a track and its copy for them to be the same song (R95).
const kContinueDurationToleranceMs = 3000;

class ContinueNowPlaying {
  const ContinueNowPlaying({required this.title, required this.artist, required this.playing});

  final String title;
  final String artist;
  final bool playing;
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
  const ContinueState({this.peers = const [], this.listeningOnId, this.listeningOnName, this.busy = false});

  final List<ContinuePeer> peers;

  /// Set on the departure after the arrival took over: «In ascolto su NOME · Riprendi qui».
  final String? listeningOnId;
  final String? listeningOnName;
  final bool busy;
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

  /// The queue id here of each of [refs], null where there is none (missing, or online and not playable now).
  Future<List<int?>> resolve(List<TrackRef> refs);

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

class _HandlerPlayer implements ContinuePlayer {
  _HandlerPlayer(this._ref);

  final Ref _ref;

  @override
  PlayerState read() {
    final h = _ref.read(audioHandlerProvider);
    return PlayerState(
      ids: List.of(h.queueIds),
      index: h.currentIndex < 0 ? 0 : h.currentIndex,
      position: h.playbackState.value.position,
      playing: h.isPlaying,
      userAhead: h.userAhead,
      shuffle: h.shuffleEnabled,
      repeat: h.repeatMode,
      context: h.playContext,
      volume: h.volume,
    );
  }

  @override
  Future<Map<int, TrackRef>> refsOf(List<int> ids) async {
    final out = <int, TrackRef>{};
    final online = _ref.read(onlineEntriesProvider);
    final local = <int>[];
    for (final id in ids) {
      if (!isOnlineId(id)) {
        local.add(id);
        continue;
      }
      final r = online?.entryOf(id)?.result; // a radio station has none
      if (r != null) {
        out[id] = TrackRef(
            streamKey: r.indexKey, title: r.title, artist: displayArtist(r), durationMs: r.duration?.inMilliseconds ?? 0);
      }
    }
    final tracks = _ref.read(trackRepositoryProvider);
    final folders = await _ref.read(folderRepositoryProvider).pathsById();
    for (final t in await tracks.getByIdsLight(local)) {
      out[t.id] = trackRefFor(t, folders);
    }
    return out;
  }

  @override
  Future<List<int?>> resolve(List<TrackRef> refs) async {
    final resolver = await PlaylistSyncRepository(_ref.read(databaseProvider)).resolver();
    final local = await resolveContinueRefs(refs, resolver, (ids) async => {
          for (final t in await _ref.read(trackRepositoryProvider).getByIdsLight(ids.toList())) t.id: t.durationMs,
        });
    final online = _ref.read(onlineEntriesProvider);
    // Streams need yt-dlp (not in the lite flavor) and a network.
    final canStream = kEnableYoutube && online != null && (await _ref.read(networkProbeProvider).current()).online;
    return [
      for (var i = 0; i < refs.length; i++)
        if (refs[i].streamKey case final key? when canStream && isStreamKey(key))
          online.register(streamResultOf(key,
              title: refs[i].title, artist: refs[i].artist, durationMs: refs[i].durationMs))
        else
          local[i],
    ];
  }

  @override
  Future<void> write(PlayerState s, {required bool play}) async {
    final h = _ref.read(audioHandlerProvider);
    if (s.ids.isEmpty) return h.stop();
    await h.setVolume(s.volume);
    _ref.read(playbackPersistenceProvider)?.setVolume(s.volume);
    h.setShuffleAndRepeat(shuffle: s.shuffle, repeat: s.repeat);
    h.setPlayContext(s.context?.kind, s.context?.name);
    await h.restore(s.ids, s.index, s.position, userAhead: s.userAhead);
    if (play) await h.play();
  }

  @override
  Future<void> pause() => _ref.read(audioHandlerProvider).pause();

  @override
  Future<void> play() => _ref.read(audioHandlerProvider).play();
}

final continuePlayerProvider = Provider<ContinuePlayer>(_HandlerPlayer.new);
final continueClientProvider = Provider<ContinueClient>((ref) => ContinueClient(ref.read(lanClientProvider)));
/// Whether a Jam runs here (a test replaces it).
final continueJamActiveProvider = Provider<bool Function()>((ref) => () => ref.read(jamProvider).active);
final continueClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final continueProvider = NotifierProvider<ContinueController, ContinueState>(ContinueController.new);

class ContinueController extends Notifier<ContinueState> {
  final _arrivals = StreamController<ContinueOutcome>.broadcast();
  final _info = <String, ContinuePeer>{};
  PlayerState? _undo;
  DateTime? _undoAt;
  String? _listeningOnId, _listeningOnName;
  bool _busy = false;

  ContinuePlayer get _player => ref.read(continuePlayerProvider);
  ContinueClient get _client => ref.read(continueClientProvider);
  DateTime _now() => ref.read(continueClockProvider)();

  @override
  ContinueState build() {
    ref.onDispose(_arrivals.close);
    final peers = ref.watch(shareHubProvider.select((s) => s.peers));
    final mine = {for (final d in ref.watch(myDevicesProvider)) d.id};
    return _state([for (final p in peers) if (mine.contains(p.id)) p]);
  }

  ContinueState _state(List<Peer> peers) => ContinueState(
        peers: [for (final p in peers) ContinuePeer(
          peer: p,
          capable: _info[p.id]?.capable ?? p.tlsPort != null,
          reachable: _info[p.id]?.reachable ?? true,
          nowPlaying: _info[p.id]?.nowPlaying,
        )],
        listeningOnId: _listeningOnId,
        listeningOnName: _listeningOnName,
        busy: _busy,
      );

  void _publish() => state = _state([for (final p in state.peers) p.peer]);

  Stream<ContinueOutcome> get arrivals => _arrivals.stream;

  /// Lets the screen know the peers must be re-read (the sheet opens).
  Future<void> refresh() async {
    for (final p in state.peers) {
      final pin = _pinOf(p.id);
      var info = ContinuePeer(peer: p.peer);
      try {
        if (!await _client.capable(p.peer)) {
          _info[p.id] = info;
          continue;
        }
        info = ContinuePeer(peer: p.peer, capable: true);
        final s = await _client.state(p.peer, pin: pin).timeout(kContinueTimeout);
        info = ContinuePeer(
            peer: p.peer,
            capable: true,
            nowPlaying: s == null
                ? null
                : ContinueNowPlaying(title: s.title, artist: s.artist ?? '', playing: s.playing));
      } on ContinueException catch (e) {
        info = ContinuePeer(
            peer: p.peer,
            capable: e.failure != ContinueFailure.outdated && info.capable,
            reachable: e.failure != ContinueFailure.unreachable);
      } on TimeoutException {
        info = ContinuePeer(peer: p.peer, capable: true, reachable: false);
      }
      _info[p.id] = info;
    }
    _publish();
  }

  String? _pinOf(String id) => ref.read(trustedDevicesProvider).byId(id)?.fingerprint;

  Peer? _peer(String id) => state.peers.where((p) => p.id == id).map((p) => p.peer).firstOrNull;

  ContinueFailure? _precheck(String peerId) {
    if (_busy) return ContinueFailure.busy;
    if (ref.read(continueJamActiveProvider)()) return ContinueFailure.jam;
    final peer = _peer(peerId);
    if (peer == null) return ContinueFailure.unreachable;
    if (peer.tlsPort == null) return ContinueFailure.outdated;
    return null;
  }

  /// Runs [body] as the one handover under way; it turns the failures into an outcome.
  Future<ContinueOutcome> _guard(String peerId, Future<ContinueOutcome> Function(Peer peer) body) async {
    final name = _peer(peerId)?.name ?? '';
    final fail = _precheck(peerId);
    if (fail != null) return ContinueOutcome(failure: fail, peerName: name);
    _busy = true;
    _publish();
    try {
      return await body(_peer(peerId)!);
    } on ContinueException catch (e) {
      return ContinueOutcome(failure: e.failure, peerName: name);
    } on TimeoutException {
      return ContinueOutcome(failure: ContinueFailure.timeout, peerName: name);
    } finally {
      _busy = false;
      _publish();
    }
  }

  /// «Continua su NOME»: [peerId] takes what plays here; this one pauses only when it confirms.
  Future<ContinueOutcome> sendTo(String peerId) => _guard(peerId, (peer) async {
        final s = await _snapshot();
        if (s == null) return ContinueOutcome(failure: ContinueFailure.nothingPlaying, peerName: peer.name);
        await _client.take(peer, s, pin: _pinOf(peerId)).timeout(kContinueTimeout);
        await _player.pause();
        _listeningOnId = peerId;
        _listeningOnName = peer.name;
        return ContinueOutcome(peerName: peer.name);
      });

  /// «Continua qui da NOME»: this one plays what [peerId] plays, then tells it to pause.
  Future<ContinueOutcome> takeFrom(String peerId) => _guard(peerId, (peer) async {
        final pin = _pinOf(peerId);
        final s = await _client.state(peer, pin: pin).timeout(kContinueTimeout);
        if (s == null) return ContinueOutcome(failure: ContinueFailure.nothingPlaying, peerName: peer.name);
        final skipped = await _apply(s);
        if (skipped == null) {
          return ContinueOutcome(failure: ContinueFailure.nothingPlaying, peerName: peer.name, skipped: s.tracks.length);
        }
        try {
          await _client.release(peer, pin: pin).timeout(kContinueTimeout);
        } on Object {
          // The other side did not confirm: both stay as they were.
          final before = _undo!;
          _undo = _undoAt = null;
          await _revert(before);
          rethrow;
        }
        if (_listeningOnId == peerId) _listeningOnId = _listeningOnName = null;
        final out = ContinueOutcome(peerName: peer.name, skipped: skipped);
        _arrivals.add(out);
        return out;
      });

  /// «Riprendi qui» on the departure: takes back from [listeningOnId] if it answers, else plays the own queue.
  Future<ContinueOutcome> resumeHere() async {
    final id = _listeningOnId;
    final name = _listeningOnName ?? '';
    if (id != null) {
      final out = await takeFrom(id);
      if (out.ok || out.failure == ContinueFailure.jam || out.failure == ContinueFailure.busy) return out;
    }
    _listeningOnId = _listeningOnName = null;
    _publish();
    await _player.play();
    return ContinueOutcome(peerName: name);
  }

  /// «Annulla»: the state from before the arrival, if the window is still open.
  Future<void> undo() async {
    final before = _undo, at = _undoAt;
    _undo = _undoAt = null;
    if (before == null || at == null || _now().difference(at) > kContinueUndoWindow) return;
    await _revert(before);
  }

  Future<void> _revert(PlayerState before) async {
    try {
      await _player.write(before, play: before.playing);
    } on Object catch (e, st) {
      AppLog.w('continue: could not put the queue back', e, st);
    }
  }

  // ---- what the routes of this device use ----

  /// What plays here, null when the queue is empty.
  Future<ContinueSnapshot?> _snapshot() async {
    final s = _player.read();
    if (s.ids.isEmpty) return null;
    final refs = await _player.refsOf(s.ids);
    return buildContinueSnapshot(
      ids: s.ids,
      index: s.index,
      position: s.position,
      playing: s.playing,
      userAhead: s.userAhead,
      shuffle: s.shuffle,
      repeat: s.repeat,
      context: s.context,
      volume: s.volume,
      refOf: (id) => refs[id],
      now: _now(),
    );
  }

  Future<ContinueSnapshot?> currentSnapshot() => _snapshot();

  /// A device of mine sent its queue (`/continue/take`): plays it, true if there was anything to play.
  Future<bool> acceptTake(ContinueSnapshot s) async {
    final skipped = await _apply(s);
    if (skipped == null) return false;
    _arrivals.add(ContinueOutcome(skipped: skipped));
    return true;
  }

  /// The arrival says it plays now (`/continue/release`): this one pauses and shows «In ascolto su».
  Future<void> handleRelease(String callerFingerprint) async {
    await _player.pause();
    final d = ref.read(trustedDevicesProvider).byFingerprint(callerFingerprint);
    if (d == null) return;
    _listeningOnId = d.id;
    _listeningOnName = d.name;
    _publish();
  }

  /// Puts [s] in the player keeping what is there for «Annulla»; returns how many tracks were left out, null
  /// (and nothing changed) when none could play.
  Future<int?> _apply(ContinueSnapshot s) async {
    final ids = await _player.resolve(s.tracks);
    final kept = [for (var i = 0; i < ids.length; i++) if (ids[i] != null) i];
    if (kept.isEmpty) return null;
    // The track that plays: the current one, or the next that exists.
    final start = kept.firstWhere((i) => i >= s.index, orElse: () => kept.last);
    final at = kept.indexOf(start);
    final ahead = [for (final i in kept) if (i > start && i <= s.index + s.userAhead) i].length;
    final before = _player.read();
    await _player.write(
      PlayerState(
        ids: [for (final i in kept) ids[i]!],
        index: at,
        position: start == s.index ? s.positionAt(_now()) : Duration.zero,
        playing: true,
        userAhead: ahead.clamp(0, kept.length - 1 - at),
        shuffle: s.shuffle,
        repeat: s.repeat,
        context: s.contextKind == null ? null : (kind: s.contextKind!, name: s.contextName),
        volume: s.volume,
      ),
      play: true, // the arrival plays even if the departure was paused (R-283)
    );
    _undo = before;
    _undoAt = _now();
    return s.tracks.length - kept.length;
  }
}
