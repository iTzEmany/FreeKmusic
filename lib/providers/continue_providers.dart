import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../data/backup/user_data.dart';
import '../services/audio/online_entries.dart' show LanSource;
import '../services/share/continue_limits.dart';
import '../services/share/continue_routes.dart';
import '../services/share/continue_snapshot.dart';
import '../services/share/discovery.dart' show Peer;
import 'continue_models.dart';
import 'continue_player.dart';
import 'jam_providers.dart';
import 'player_streams.dart' show isPlayingProvider;
import 'settings_providers.dart' show settingsProvider;
import 'share_hub.dart';
import 'share_providers.dart';

export '../services/share/continue_limits.dart'
    show kContinueApplyTimeout, kContinueRevertTimeout, kContinuePollPeriod, kContinueTimeout, kContinueUndoWindow;
export 'continue_models.dart';

final continuePlayerProvider = Provider<ContinuePlayer>(HandlerContinuePlayer.new);
final continueClientProvider = Provider<ContinueClient>((ref) => ContinueClient(ref.read(lanClientProvider)));
/// Whether a Jam runs here (a test replaces it).
final continueJamActiveProvider = Provider<bool Function()>((ref) => () => ref.read(jamProvider).active);
/// How long to wait for the other device, and for the own player to start a queue (a test shortens them).
final continueTimeoutProvider = Provider<Duration>((ref) => kContinueTimeout);
final continueApplyTimeoutProvider = Provider<Duration>((ref) => kContinueApplyTimeout);
final continueRevertTimeoutProvider = Provider<Duration>((ref) => kContinueRevertTimeout);
final continueBodyTimeoutProvider = Provider<Duration>((ref) => kContinueBodyTimeout);
final continueGuardTimeoutProvider = Provider<Duration>((ref) => kContinueGuardTimeout);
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
      return await body(_peer(peerId)!).timeout(ref.read(continueGuardTimeoutProvider));
    } on ContinueException catch (e) {
      return ContinueOutcome(failure: e.failure, peerName: name);
    } on TimeoutException {
      _applyGen++; // a hung local call (or a slow step) that lands late must change nothing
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
        await _offer(peer, s, pin);
        await _pauseAfterHandover();
        _listeningOnId = peerId;
        _listeningOnName = peer.name;
        return ContinueOutcome(peerName: peer.name);
      });

  /// Step 1 of [sendTo]: the other device takes the queue; if it does not, no one needs the files.
  Future<void> _offer(Peer peer, ContinueSnapshot s, String? pin) async {
    try {
      await _client.take(peer, s, pin: pin).timeout(ref.read(continueTimeoutProvider));
    } on Object {
      _hub.leases.revokePeer(pin!); // nothing took the queue: no one needs the files
      rethrow;
    }
  }

  /// Step 2 of [sendTo]: this one pauses.
  Future<void> _pauseAfterHandover() async {
    try {
      await _player.pause();
    } on Object catch (e, st) {
      AppLog.w('continue: could not pause after the handover', e, st); // the other plays: show it anyway
    }
  }

  /// «Continua qui da NOME»: this one plays what [peerId] plays, then tells it to pause.
  Future<ContinueOutcome> takeFrom(String peerId) => _guard(peerId, (peer) async {
        final pin = _pinOf(peerId);
        final s = await _client.state(peer, pin: pin, lan: true).timeout(ref.read(continueTimeoutProvider));
        if (s == null) return ContinueOutcome(failure: ContinueFailure.nothingPlaying, peerName: peer.name);
        final applied = await _applyOrRevert(s, peer);
        if (applied == null) {
          return ContinueOutcome(failure: ContinueFailure.nothingPlaying, peerName: peer.name, skipped: s.tracks.length);
        }
        await _releaseOrRevert(peer, pin, applied.before);
        if (_listeningOnId == peerId) _listeningOnId = _listeningOnName = null;
        _info[peerId] = ContinuePeer(peer: peer, capable: true); // it paused: no pill until the next read
        _hub.leases.revokeAll(); // this device plays now: what it lent to others stops
        final out = ContinueOutcome(peerName: peer.name, skipped: applied.skipped);
        _arrived(out);
        return out;
      });

  /// Step 1 of [takeFrom]: the queue of [s] starts here; a timeout puts the old one back.
  Future<({int skipped, PlayerState before})?> _applyOrRevert(ContinueSnapshot s, Peer peer) async {
    final before = _player.read();
    try {
      return await _apply(s, peer.host).timeout(ref.read(continueApplyTimeoutProvider));
    } on TimeoutException {
      AppLog.w('continue: the queue took too long to start, put back');
      _applyGen++; // the late apply puts back by itself if it lands
      _undo = _undoAt = null;
      if (!await _revert(before)) _arrived(const ContinueOutcome(failure: ContinueFailure.notRestored));
      rethrow; // _guard shows «did not answer»: never «Continua da»
    }
  }

  /// Step 2 of [takeFrom]: the other side pauses; if it does not confirm, both stay as they were.
  Future<void> _releaseOrRevert(Peer peer, String? pin, PlayerState applied) async {
    try {
      await releaseWithRetry(_client, peer, pin, ref.read(continueTimeoutProvider));
    } on Object {
      // The other side did not confirm: both stay as they were.
      if (identical(_undo, applied)) _undo = _undoAt = null;
      if (!await _revert(applied)) _arrived(const ContinueOutcome(failure: ContinueFailure.notRestored));
      rethrow;
    }
  }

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
      await _player.write(before, play: before.playing).timeout(ref.read(continueRevertTimeoutProvider));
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
      return await body().timeout(ref.read(continueBodyTimeoutProvider));
    } on TimeoutException {
      _applyGen++; // what the body does when it lands late is stale: it must change nothing (F-1308)
      rethrow;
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
        final gen = _applyGen, queue = _player.read().ids;
        await _player.pause();
        if (gen != _applyGen) {
          // Timed out meanwhile (the sender was told it failed) and the pause landed late: if another queue
          // started in the meantime it must not stay paused.
          if (!listEquals(_player.read().ids, queue)) await _player.play();
          return;
        }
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
              durationMs: s.tracks[i].durationMs,
              ref: s.tracks[i]))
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
