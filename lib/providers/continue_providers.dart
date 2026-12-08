import 'dart:async';
import 'dart:io' show File;

import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/constants.dart' show kEnableYoutube;
import '../data/repositories/backup_queries.dart' show trackRefFor;
import '../data/repositories/track_kinds.dart' show kMusicKind, kStreamKind, QueueId;
import '../data/repositories/playlist_sync_repository.dart';
import '../services/audio/online_entries.dart' show LanSource;
import '../services/audio/play_queue.dart' show PlayRepeat;
import '../data/backup/track_resolver.dart';
import '../data/backup/user_data.dart';
import '../services/online/ytdlp/download_index.dart' show DownloadIndex;
import '../services/share/continue_limits.dart';
import '../services/share/continue_routes.dart';
import '../services/share/continue_snapshot.dart';
import '../services/share/discovery.dart' show Peer;
import '../data/repositories/stream_key.dart' show displayArtist, isStreamKey, keyOfStreamPath, streamResultOf;
import 'database_providers.dart';
import 'jam_providers.dart';
import 'player_providers.dart';
import 'settings_providers.dart' show settingsProvider;
import 'share_hub.dart';
import 'share_providers.dart';
import 'youtube_providers.dart' show downloadIndexProvider;
import 'shuffle_plus_providers.dart' show networkProbeProvider;

export '../services/share/continue_limits.dart'
    show kContinueApplyTimeout, kContinuePollPeriod, kContinueTimeout, kContinueUndoWindow;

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

class _HandlerPlayer implements ContinuePlayer {
  _HandlerPlayer(this._ref);

  final Ref _ref;

  @override
  PlayerState read() {
    final h = _ref.read(audioHandlerProvider);
    return PlayerState(
      ids: [for (final q in h.queueIds) q.value],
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
      if (!QueueId(id).isOnline) {
        local.add(id);
        continue;
      }
      final r = online?.entryOf(QueueId(id))?.result; // a radio station has none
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
  Future<Map<int, String>> pathsOf(List<int> ids) async {
    final out = <int, String>{};
    final online = _ref.read(onlineEntriesProvider);
    DownloadIndex? index;
    try {
      index = kEnableYoutube ? await _ref.read(downloadIndexProvider.future) : null;
    } on Object catch (e, st) {
      AppLog.w('continue: download index not available, streams are not served', e, st);
    }
    // Downloaded streams: a saved stream row, or an online entry, whose video is in the download index.
    Future<void> addStream(int id, String? key) async {
      final path = key == null ? null : await index?.existingPathForKey(key);
      if (path != null) out[id] = path;
    }
    final streams = <Future<void>>[
      for (final id in ids)
        if (QueueId(id).isOnline) addStream(id, online?.entryOf(QueueId(id))?.result.indexKey),
    ];
    final rows = await _ref.read(trackRepositoryProvider).getByIdsLight([for (final i in ids) if (!QueueId(i).isOnline) i]);
    // Music files (kind 0) are served as they are; a saved stream only when downloaded; an episode never.
    for (final t in rows) {
      if (t.kind == kStreamKind) streams.add(addStream(t.id, keyOfStreamPath(t.path)));
    }
    final music = [for (final t in rows) if (t.kind == kMusicKind) t];
    final there = await Future.wait([for (final t in music) File(t.path).exists()]);
    await Future.wait(streams);
    return {for (var i = 0; i < music.length; i++) if (there[i]) music[i].id: music[i].path, ...out};
  }

  @override
  int registerLan(LanSource s) => _ref.read(onlineEntriesProvider)!.registerLan(s).value;

  @override
  void forgetLan(int id) => _ref.read(onlineEntriesProvider)?.forget(QueueId(id));

  @override
  set onLanFailed(void Function(int id)? f) => _ref.read(audioHandlerProvider).onLanFailed = f == null ? null : (id) => f(id.value);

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
              title: refs[i].title, artist: refs[i].artist, durationMs: refs[i].durationMs)).value)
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
    await h.restore([for (final i in s.ids) QueueId(i)], s.index, s.position, userAhead: s.userAhead);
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
/// Period of the suggestion poll (a test shortens it).
final continuePollPeriodProvider = Provider<Duration>((ref) => kContinuePollPeriod);
final _suggestOnProvider = Provider<bool>((ref) => ref.watch(settingsProvider.select((s) => s.suggestContinueHere)));

/// The pill «Continua qui da NOME»; null when there is nothing to offer (setting off, Jam, nothing plays on my
/// other devices, the same track plays here, or it was dismissed).
final continueSuggestionProvider =
    Provider<ContinueSuggestion?>((ref) => ref.watch(continueProvider.select((s) => s.suggestion)));

final continueProvider = NotifierProvider<ContinueController, ContinueState>(ContinueController.new);

class ContinueController extends Notifier<ContinueState> implements ContinueHost {
  final _arrivals = StreamController<ContinueOutcome>.broadcast();
  final _info = <String, ContinuePeer>{};
  PlayerState? _undo;
  DateTime? _undoAt;
  String? _listeningOnId, _listeningOnName;
  bool _busy = false;
  int _applyGen = 0; // bumped when an apply times out: a late apply must do nothing
  final _lanFailedIds = <int>{}; // distinct tracks: the same one failing twice counts once
  Future<void>? _running; // the read under way (poll or sheet)
  bool _foreground = true;
  Timer? _timer;
  String? _ownKey; // what plays here now, as [continueTrackKey]
  final _dismissed = <String>{};
  final _capable = <String, bool>{}; // by peer id and address: «Continua qui» does not change until it restarts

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
      if (_listeningOnId == null) {
        _hub.leases.revokeStale(); // a handoff that never completed: its lease is not needed any more
        return;
      }
      // Only once the arrival confirmed it plays (handleRelease): before, the lease is still being fetched from.
      _hub.leases.revokeAll(); // the departure plays again: the arrival gets no more files from it
      _clearListening();
    });
    _hub.continueHost = this;
    _player.onLanFailed = (id) {
      _lanFailedIds.add(id);
      if (ref.mounted) _publish();
    };
    // Peers are only listened to: discovery republishes them often, and a rebuild would restart the poll timer
    // before its first tick.
    ref.listen(shareHubProvider.select((s) => s.peers), (_, peers) {
      if (ref.mounted) state = _state(_mine(peers));
    });
    // Polls the other devices only with the app on screen and the setting on (RNF-16).
    final suggest = ref.watch(_suggestOnProvider);
    _foreground = _isForeground(WidgetsBinding.instance.lifecycleState);
    final life = AppLifecycleListener(onStateChange: (s) {
      _foreground = _isForeground(s);
      _syncTimer(suggest, refreshNow: true);
    });
    ref.watch(myDevicesProvider); // a rare change: rebuild to refilter
    ref.onDispose(() {
      life.dispose();
      _timer?.cancel();
      _timer = null;
    });
    _syncTimer(suggest);
    return _state(_mine(ref.read(shareHubProvider).peers));
  }

  List<Peer> _mine(List<Peer> peers) {
    final mine = {for (final d in ref.read(myDevicesProvider)) d.id};
    return [for (final p in peers) if (mine.contains(p.id)) p];
  }

  // Like the nearby Jams: inactive (a window without focus) still counts as on screen.
  static bool _isForeground(AppLifecycleState? s) =>
      s == null || (s != AppLifecycleState.paused && s != AppLifecycleState.hidden && s != AppLifecycleState.detached);

  void _syncTimer(bool suggest, {bool refreshNow = false}) {
    final want = suggest && _foreground;
    if (!want) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    if (_timer != null) return;
    _timer = Timer.periodic(ref.read(continuePollPeriodProvider), (_) => unawaited(refresh(poll: true)));
    if (refreshNow) unawaited(refresh(poll: true));
  }

  ContinueSuggestion? _suggestion(List<ContinuePeer> peers) {
    if (!ref.read(_suggestOnProvider) || ref.read(continueJamActiveProvider)()) return null;
    for (final p in peers) {
      final n = p.nowPlaying;
      if (n == null || !n.playing || !p.capable || !p.reachable || n.key.isEmpty) continue;
      if (n.key == _ownKey || _dismissed.contains(n.key)) continue;
      return ContinueSuggestion(peerId: p.id, peerName: p.name, title: n.title, artist: n.artist, trackKey: n.key);
    }
    return null;
  }

  /// X on the pill: this track is not offered again; the next one is.
  void dismissSuggestion(String trackKey) {
    _dismissed.add(trackKey);
    _publish();
  }

  ContinueState _state(List<Peer> peers) {
    final ps = [
      for (final p in peers)
        ContinuePeer(
          peer: p,
          capable: _info[p.id]?.capable ?? p.tlsPort != null,
          reachable: _info[p.id]?.reachable ?? true,
          nowPlaying: _info[p.id]?.nowPlaying,
        ),
    ];
    return ContinueState(
      peers: ps,
      listeningOnId: _listeningOnId,
      listeningOnName: _listeningOnName,
      busy: _busy,
      lanFailed: _lanFailedIds.length,
      suggestion: _suggestion(ps),
    );
  }

  void _clearListening() {
    _listeningOnId = _listeningOnName = null;
    _publish();
  }

  void _arrived(ContinueOutcome o) => !_arrivals.isClosed ? _arrivals.add(o) : null;

  void _publish() => state = _state([for (final p in state.peers) p.peer]);

  Stream<ContinueOutcome> get arrivals => _arrivals.stream;

  /// Re-reads what the other devices play (`/continue/now`, all at once). The sheet calls it (and forgets what
  /// it knew of «Continua qui»); the poll [poll]s it, one at a time and with what it already knows.
  Future<void> refresh({bool poll = false}) async {
    if (!poll) _capable.clear();
    // A read already under way: the poll leaves it be, the sheet waits for it and then reads afresh.
    while (_running != null) {
      if (poll) return;
      await _running;
    }
    if (poll && (_busy || ref.read(continueJamActiveProvider)())) return;
    final run = _read();
    _running = run.whenComplete(() => _running = null);
    await _running;
  }

  Future<void> _read() async {
    {
      final peers = [for (final p in state.peers) p.peer];
      final infos = await Future.wait([for (final p in peers) _ask(p)]);
      for (var i = 0; i < peers.length; i++) {
        _info[peers[i].id] = infos[i];
      }
      if (infos.any((i) => i.nowPlaying?.playing ?? false)) await _readOwnKey();
      _checkListening();
      if (ref.mounted) _publish();
    }
  }

  Future<void> _readOwnKey() async {
    try {
      final s = _player.read();
      if (!s.playing || s.ids.isEmpty) return _ownKey = null;
      final r = (await _player.refsOf([s.ids[s.index.clamp(0, s.ids.length - 1)]])).values.firstOrNull;
      _ownKey = r == null ? null : continueTrackKey(r.title, r.artist, r.streamKey);
    } on Object catch (e, st) {
      AppLog.w('continue: could not read what plays here', e, st);
    }
  }

  Future<ContinuePeer> _ask(Peer p) async {
    final info = ContinuePeer(peer: p);
    if (_pinOf(p.id) == null) return info; // no saved fingerprint (removed meanwhile): nothing to talk to
    // Capable once /hello said so: a 409 jam, a 403 or a 500 afterwards do not make it an old version.
    bool known() => _capable[_addr(p)] ?? false;
    try {
      return await _askNow(p, info).timeout(ref.read(continueTimeoutProvider));
    } on ContinueException catch (e) {
      return ContinuePeer(
          peer: p, capable: e.failure != ContinueFailure.outdated && known(), reachable: e.failure != ContinueFailure.unreachable);
    } on TimeoutException {
      return ContinuePeer(peer: p, capable: true, reachable: false);
    } on Object catch (e, st) {
      AppLog.w('continue: could not ask ${p.name}', e, st);
      return ContinuePeer(peer: p, capable: known(), reachable: false);
    }
  }

  String _addr(Peer p) => '${p.id}@${p.host}:${p.port}/${p.tlsPort}';

  Future<ContinuePeer> _askNow(Peer p, ContinuePeer info) async {
    final capable = _capable[_addr(p)] ??= await _client.capable(p);
    if (!capable) return info;
    final n = await _client.now(p, pin: _pinOf(p.id));
    return ContinuePeer(
        peer: p,
        capable: true,
        nowPlaying: n == null ? null : ContinueNowPlaying(title: n.title, artist: n.artist, playing: n.playing, key: n.key));
  }

  /// The other device stopped or has nothing left: the line «In ascolto su» goes (R-285).
  void _checkListening() {
    final on = _listeningOnId;
    final i = on == null ? null : _info[on];
    if (i != null && i.reachable && i.capable && !(i.nowPlaying?.playing ?? false)) {
      _listeningOnId = _listeningOnName = null;
    }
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
        final before = _player.read();
        final ({int skipped, PlayerState before})? applied;
        try {
          applied = await _apply(s, peer.host).timeout(ref.read(continueApplyTimeoutProvider));
        } on TimeoutException {
          AppLog.w('continue: the queue took too long to start, put back');
          _applyGen++; // the late apply puts back by itself if it lands
          _undo = _undoAt = null;
          if (!await _revert(before)) _arrived(const ContinueOutcome(failure: ContinueFailure.notRestored));
          rethrow; // _guard shows «did not answer»: never «Continua da»
        }
        if (applied == null) {
          return ContinueOutcome(failure: ContinueFailure.nothingPlaying, peerName: peer.name, skipped: s.tracks.length);
        }
        try {
          await _client.release(peer, pin: pin).timeout(ref.read(continueTimeoutProvider));
        } on Object {
          // The other side did not confirm: both stay as they were.
          if (identical(_undo, applied.before)) _undo = _undoAt = null;
          if (!await _revert(applied.before)) _arrived(const ContinueOutcome(failure: ContinueFailure.notRestored));
          rethrow;
        }
        if (_listeningOnId == peerId) _listeningOnId = _listeningOnName = null;
        _info[peerId] = ContinuePeer(peer: peer, capable: true); // it paused: no pill until the next read
        _hub.leases.revokeAll(); // this device plays now: what it lent to others stops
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
    _hub.leases.revokeAll();
    await _player.play();
    return ContinueOutcome(peerName: name);
  }

  /// «Annulla»: the state from before the arrival, if the window is still open; false when it could not be put back.
  Future<bool> undo() async {
    final before = _undo, at = _undoAt;
    _undo = _undoAt = null;
    if (before == null || at == null || _now().difference(at) > kContinueUndoWindow) return true;
    return _revert(before);
  }

  Future<bool> _revert(PlayerState before) async {
    try {
      await _player.write(before, play: before.playing).timeout(ref.read(continueApplyTimeoutProvider));
      return true;
    } on Object catch (e, st) {
      AppLog.w('continue: could not put the queue back', e, st);
      return false;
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
    return snap.withLan(ContinueLanInfo(
      port: _hub.port!,
      lease: lease.id,
      secret: lease.secret,
      servable: [for (var i = 0; i < snap.paths.length; i++) if (snap.paths[i] != null) i],
    ));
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
  Future<ContinueNow?> nowPlaying() async {
    final s = _player.read();
    if (s.ids.isEmpty) return null;
    final r = (await _player.refsOf([s.ids[s.index.clamp(0, s.ids.length - 1)]])).values.firstOrNull;
    return r == null ? null : ContinueNow(playing: s.playing, title: r.title, artist: r.artist ?? '', key: continueTrackKey(r.title, r.artist, r.streamKey));
  }

  @override
  Future<ContinueSnapshot?> currentSnapshot({String? leaseFor}) => _snapshot(leaseFor: leaseFor);

  /// A device of mine sent its queue (`/continue/take`): plays it, true if there was anything to play.
  /// Refused with [ContinueFailure.busy] while this device has a handover of its own under way (one at a time).
  /// Takes at most [kContinueApplyTimeout]: then the player is put back and the sender is told it did not play.
  @override
  Future<bool> acceptTake(ContinueSnapshot s, [String? callerFp, String? callerHost]) => _exclusive(() async {
        final device = ref.read(trustedDevicesProvider).byFingerprint(callerFp ?? '');
        final before = _player.read();
        final ({int skipped, PlayerState before})? applied;
        try {
          // Not discovered yet: the address it called from.
          applied = await _apply(s, _peer(device?.id ?? '')?.host ?? callerHost).timeout(ref.read(continueApplyTimeoutProvider));
        } on TimeoutException {
          AppLog.w('continue: the queue took too long to start, put back');
          _applyGen++;
          _undo = _undoAt = null;
          if (!await _revert(before)) _arrived(const ContinueOutcome(failure: ContinueFailure.notRestored));
          return false;
        }
        if (applied == null) return false;
        _hub.leases.revokeAll();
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

  /// Whether track [i] comes from the departure: when it declares what it serves, exactly that (before
  /// Online or Skipped, after a local copy); an older one (no list) is guessed for what is missing here.
  static bool _overLan(Set<int>? servable, ContinueTrack found, TrackRef ref, int i) {
    if (servable == null) return found is ContinueSkipped && ref.streamKey == null;
    return found is! ContinueLocal && servable.contains(i);
  }

  /// Puts [s] in the player keeping what is there for «Annulla»; returns how many tracks were left out, null
  /// (and nothing changed) when none could play. A track missing here (or a different cut, R95) comes from the
  /// departure at [host] when the snapshot has a lease; without one it is skipped.
  Future<({int skipped, PlayerState before})?> _apply(ContinueSnapshot s, String? host) async {
    final gen = ++_applyGen; // a timeout bumps it: this apply is then stale and must change nothing
    final found = await _player.resolve(s.tracks);
    if (gen != _applyGen) return null;
    final lan = s.lan;
    final servable = lan?.servable?.toSet();
    final plan = [
      for (var i = 0; i < found.length; i++)
        if (lan != null && host != null && _overLan(servable, found[i], s.tracks[i], i))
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
    _lanFailedIds.clear();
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
      if (gen != _applyGen) {
        // Landed after the timeout, which already put the old queue back: do it again, set no undo.
        for (final i in kept) {
          if (plan[i] is ContinueLan) _player.forgetLan(ids[i]);
        }
        await _revert(before);
        return null;
      }
    } on Object {
      for (final i in kept) {
        if (plan[i] is ContinueLan) _player.forgetLan(ids[i]); // never got in the queue
      }
      await _revert(before); // a half written queue: put back what was there
      rethrow;
    }
    _undo = before;
    _undoAt = _now(); // after the write: the window is the whole snackbar, however slow the player was
    final skipped = [for (var i = s.index; i < plan.length; i++) if (plan[i] is ContinueSkipped) i].length;
    return (skipped: skipped + s.dropped, before: before);
  }
}
