import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/constants.dart' show kEnableYoutube;
import '../data/repositories/backup_queries.dart' show trackRefFor;
import '../data/repositories/playlist_sync_repository.dart';
import '../services/audio/online_entries.dart' show LanSource, isOnlineId;
import '../services/audio/play_queue.dart' show PlayRepeat;
import '../services/backup/track_resolver.dart';
import '../services/backup/user_data.dart';
import '../services/share/continue_limits.dart';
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

export '../services/share/continue_limits.dart' show kContinueApplyTimeout, kContinueTimeout, kContinueUndoWindow;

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
  const ContinueState({this.peers = const [], this.listeningOnId, this.listeningOnName, this.busy = false, this.lanFailed = 0});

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
  Future<Map<int, String>> pathsOf(List<int> ids) async => {
        for (final t in await _ref.read(trackRepositoryProvider).getByIdsLight([for (final i in ids) if (!isOnlineId(i)) i])) t.id: t.path,
      };

  @override
  int registerLan(LanSource s) => _ref.read(onlineEntriesProvider)!.registerLan(s);

  @override
  set onLanFailed(void Function(int id)? f) => _ref.read(audioHandlerProvider).onLanFailed = f;

  @override
  Future<List<ContinueTrack>> resolve(List<TrackRef> refs) async {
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
          ContinueOnline(online.register(streamResultOf(key,
              title: refs[i].title, artist: refs[i].artist, durationMs: refs[i].durationMs)))
        else if (local[i] case final id?)
          ContinueLocal(id)
        else
          const ContinueSkipped(),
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
    h.forgetPlayOnRestore(); // a play() from before the start-up restore must not fire here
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
/// How long to wait for the other device, and for the own player to start a queue (a test shortens them).
final continueTimeoutProvider = Provider<Duration>((ref) => kContinueTimeout);
final continueApplyTimeoutProvider = Provider<Duration>((ref) => kContinueApplyTimeout);
final continueClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final continueProvider = NotifierProvider<ContinueController, ContinueState>(ContinueController.new);

class ContinueController extends Notifier<ContinueState> implements ContinueHost {
  final _arrivals = StreamController<ContinueOutcome>.broadcast();
  final _info = <String, ContinuePeer>{};
  PlayerState? _undo;
  DateTime? _undoAt;
  String? _listeningOnId, _listeningOnName;
  bool _busy = false;
  int _lanFailed = 0;

  ShareHubNotifier get _hub => ref.read(shareHubProvider.notifier);
  ContinuePlayer get _player => ref.read(continuePlayerProvider);
  ContinueClient get _client => ref.read(continueClientProvider);
  DateTime _now() => ref.read(continueClockProvider)();

  @override
  ContinueState build() {
    // The device plays on its own again (another track, play): it is no more «In ascolto su» (R-285). The
    // arrivals stream is not closed in onDispose: that runs at every rebuild, and the stream lives as long as
    // the notifier.
    ref.listen(isPlayingProvider, (_, p) {
      if (p.value != true || _busy) return;
      _hub.leases.revokeAll(); // the departure plays again: the arrival gets no more files from it
      if (_listeningOnId != null) _clearListening();
    });
    _hub.continueHost = this;
    _player.onLanFailed = (id) {
      _lanFailed++;
      _publish();
    };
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
        lanFailed: _lanFailed,
      );

  void _clearListening() {
    _listeningOnId = _listeningOnName = null;
    _publish();
  }

  void _arrived(ContinueOutcome o) {
    if (!_arrivals.isClosed) _arrivals.add(o);
  }

  void _publish() => state = _state([for (final p in state.peers) p.peer]);

  Stream<ContinueOutcome> get arrivals => _arrivals.stream;

  /// Lets the screen know the peers must be re-read (the sheet opens).
  Future<void> refresh() async {
    for (final p in state.peers) {
      final pin = _pinOf(p.id);
      var info = ContinuePeer(peer: p.peer);
      if (pin == null) {
        _info[p.id] = info; // no saved fingerprint (removed meanwhile): nothing to talk to
        continue;
      }
      try {
        if (!await _client.capable(p.peer)) {
          _info[p.id] = info;
          continue;
        }
        info = ContinuePeer(peer: p.peer, capable: true);
        final s = await _client.state(p.peer, pin: pin).timeout(ref.read(continueTimeoutProvider));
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
      } on Object catch (e, st) {
        AppLog.w('continue: could not ask ${p.name}', e, st);
        info = ContinuePeer(peer: p.peer, capable: info.capable, reachable: false);
      }
      _info[p.id] = info;
    }
    // The other device stopped or has nothing left: the line «In ascolto su» goes (R-285).
    final on = _listeningOnId;
    final i = on == null ? null : _info[on];
    if (i != null && i.reachable && i.capable && !(i.nowPlaying?.playing ?? false)) {
      _listeningOnId = _listeningOnName = null;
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
    // No saved fingerprint (the device was removed): never talk to it unpinned.
    if (_pinOf(peerId) == null) return ContinueFailure.refused;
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
    } on Object catch (e, st) {
      AppLog.w('continue: handover failed', e, st);
      return ContinueOutcome(failure: ContinueFailure.unreachable, peerName: name);
    } finally {
      _busy = false;
      _publish();
    }
  }

  /// «Continua su NOME»: [peerId] takes what plays here; this one pauses only when it confirms.
  Future<ContinueOutcome> sendTo(String peerId) => _guard(peerId, (peer) async {
        final pin = _pinOf(peerId);
        final s = await _snapshot(leaseFor: pin);
        if (s == null) return ContinueOutcome(failure: ContinueFailure.nothingPlaying, peerName: peer.name);
        try {
          await _client.take(peer, s, pin: pin).timeout(ref.read(continueTimeoutProvider));
        } on Object {
          _hub.leases.revokePeer(pin!); // nothing took the queue: no one needs the files
          rethrow;
        }
        try {
          await _player.pause();
        } on Object catch (e, st) {
          AppLog.w('continue: could not pause after the handover', e, st); // the other plays: show it anyway
        }
        _listeningOnId = peerId;
        _listeningOnName = peer.name;
        return ContinueOutcome(peerName: peer.name);
      });

  /// «Continua qui da NOME»: this one plays what [peerId] plays, then tells it to pause.
  Future<ContinueOutcome> takeFrom(String peerId) => _guard(peerId, (peer) async {
        final pin = _pinOf(peerId);
        final s = await _client.state(peer, pin: pin, lan: true).timeout(ref.read(continueTimeoutProvider));
        if (s == null) return ContinueOutcome(failure: ContinueFailure.nothingPlaying, peerName: peer.name);
        final applied = await _apply(s, peer.host);
        if (applied == null) {
          return ContinueOutcome(failure: ContinueFailure.nothingPlaying, peerName: peer.name, skipped: s.tracks.length);
        }
        try {
          await _client.release(peer, pin: pin).timeout(ref.read(continueTimeoutProvider));
        } on Object {
          // The other side did not confirm: both stay as they were.
          if (identical(_undo, applied.before)) _undo = _undoAt = null;
          await _revert(applied.before);
          rethrow;
        }
        if (_listeningOnId == peerId) _listeningOnId = _listeningOnName = null;
        final out = ContinueOutcome(peerName: peer.name, skipped: applied.skipped);
        _arrived(out);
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
  /// [leaseFor]: fingerprint of the arrival that will fetch what it lacks; the snapshot then carries the lease.
  Future<ContinueSnapshot?> _snapshot({String? leaseFor}) async {
    final s = _player.read();
    if (s.ids.isEmpty) return null;
    final refs = await _player.refsOf(s.ids);
    final paths = leaseFor == null || _hub.port == null ? const <int, String>{} : await _player.pathsOf(s.ids);
    final snap = buildContinueSnapshot(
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
      pathOf: (id) => paths[id],
      now: _now(),
    );
    if (snap == null || leaseFor == null || !snap.paths.any((p) => p != null)) return snap;
    final lease = _hub.leases.grant(paths: snap.paths, peerId: leaseFor);
    return snap.withLan(ContinueLanInfo(port: _hub.port!, lease: lease.id, secret: lease.secret));
  }

  /// Runs [body] as the one handover under way here; a second one at the same time gets [ContinueFailure.busy].
  Future<T> _exclusive<T>(Future<T> Function() body) async {
    if (_busy) throw const ContinueException(ContinueFailure.busy);
    _busy = true;
    _publish();
    try {
      return await body();
    } finally {
      _busy = false;
      _publish();
    }
  }

  @override
  bool get jamActive => ref.read(continueJamActiveProvider)();

  @override
  Future<ContinueSnapshot?> currentSnapshot({String? leaseFor}) => _snapshot(leaseFor: leaseFor);

  /// A device of mine sent its queue (`/continue/take`): plays it, true if there was anything to play.
  /// Refused with [ContinueFailure.busy] while this device has a handover of its own under way (one at a time).
  /// Takes at most [kContinueApplyTimeout]: then the player is put back and the sender is told it did not play.
  @override
  Future<bool> acceptTake(ContinueSnapshot s, [String? callerFp]) => _exclusive(() async {
        final device = ref.read(trustedDevicesProvider).byFingerprint(callerFp ?? '');
        final before = _player.read();
        final ({int skipped, PlayerState before})? applied;
        try {
          applied = await _apply(s, _peer(device?.id ?? '')?.host).timeout(ref.read(continueApplyTimeoutProvider));
        } on TimeoutException {
          AppLog.w('continue: the queue took too long to start, put back');
          _undo = _undoAt = null;
          await _revert(before);
          return false;
        }
        if (applied == null) return false;
        _arrived(ContinueOutcome(skipped: applied.skipped, peerName: device?.name ?? ''));
        return true;
      });

  /// The arrival says it plays now (`/continue/release`): this one pauses and shows «In ascolto su».
  @override
  Future<void> handleRelease(String callerFingerprint) => _exclusive(() async {
        await _player.pause();
        final d = ref.read(trustedDevicesProvider).byFingerprint(callerFingerprint);
        if (d == null) return;
        _listeningOnId = d.id;
        _listeningOnName = d.name;
      });

  /// Puts [s] in the player keeping what is there for «Annulla»; returns how many tracks were left out, null
  /// (and nothing changed) when none could play. A track missing here (or a different cut, R95) comes from the
  /// departure at [host] when the snapshot has a lease; without one it is skipped.
  Future<({int skipped, PlayerState before})?> _apply(ContinueSnapshot s, String? host) async {
    final found = await _player.resolve(s.tracks);
    final lan = s.lan;
    final plan = [
      for (var i = 0; i < found.length; i++)
        if (found[i] is ContinueSkipped && lan != null && host != null && s.tracks[i].streamKey == null)
          ContinueLan(LanSource(
              uri: lan.uriOf(host, i),
              headers: lan.headers,
              title: s.tracks[i].title,
              artist: s.tracks[i].artist,
              durationMs: s.tracks[i].durationMs))
        else
          found[i],
    ];
    final kept = [for (var i = 0; i < plan.length; i++) if (plan[i] is! ContinueSkipped) i];
    if (kept.isEmpty) return null;
    _lanFailed = 0;
    final ids = [
      for (final t in plan)
        switch (t) {
          ContinueLocal(:final id) || ContinueOnline(:final id) => id,
          ContinueLan(:final source) => _player.registerLan(source),
          ContinueSkipped() => 0,
        },
    ];
    // The track that plays: the current one, or the next that exists.
    final start = kept.firstWhere((i) => i >= s.index, orElse: () => kept.last);
    final at = kept.indexOf(start);
    final ahead = [for (final i in kept) if (i > start && i <= s.index + s.userAhead) i].length;
    final before = _player.read();
    final now = _now();
    try {
      await _player.write(
        PlayerState(
          ids: [for (final i in kept) ids[i]],
          index: at,
          position: start == s.index ? s.positionAt(now) : Duration.zero,
          playing: true,
          userAhead: ahead.clamp(0, kept.length - 1 - at),
          shuffle: s.shuffle,
          repeat: s.repeat,
          context: s.contextKind == null ? null : (kind: s.contextKind!, name: s.contextName),
          volume: s.volume,
        ),
        play: true, // the arrival plays even if the departure was paused (R-283)
      );
    } on Object {
      await _revert(before); // a half written queue: put back what was there
      rethrow;
    }
    _undo = before;
    _undoAt = _now(); // after the write: the window is the whole snackbar, however slow the player was
    return (skipped: s.tracks.length - kept.length, before: before);
  }
}
