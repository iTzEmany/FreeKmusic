import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import '../core/app_log.dart';
import '../core/paths.dart';
import '../data/db/app_database.dart';
import '../services/audio/audio_backend.dart';
import '../services/audio/codecore_audio_handler.dart';
import '../services/audio/just_audio_backend.dart';
import '../services/jam/jam_cache.dart';
import '../services/jam/jam_clock.dart';
import '../services/jam/jam_guest.dart';
import '../services/jam/jam_guest_link.dart';
import '../services/jam/jam_host.dart';
import '../services/jam/jam_models.dart';
import '../services/jam/jam_output.dart';
import '../services/jam/jam_part_feeder.dart';
import '../services/jam/jam_state.dart';
import '../services/jam/remote/jam_remote_items.dart';
import '../core/online/yt_types.dart' show YtResult;
import '../data/sync/track_meta.dart';
import '../services/jam/jam_transport.dart';
import '../services/jam/remote/jam_invite.dart';
import '../services/jam/speaker_jam.dart';
import '../services/share/discovery.dart';
import 'cache_for.dart';
import 'database_providers.dart';
import 'jam_local_queue.dart';
import 'library_providers.dart' show libraryQueriesProvider;
import 'player_streams.dart' show audioHandlerProvider, positionProvider;
import 'settings_providers.dart';
import 'stream_providers.dart';
import 'share_hub.dart';
import 'share_providers.dart';
import 'jam_helpers.dart';
import 'jam_hold.dart';
import 'jam_adds.dart';
import 'jam_media.dart';
import 'jam_requests.dart';
import 'jam_speaker.dart';
import 'jam_ui_models.dart';
import 'jam_part.dart';
import 'youtube_providers.dart' show downloadIndexProvider;
import 'seed_resolver_provider.dart' show seedResolverProvider;

export 'jam_part.dart' show jamItemOfTrack;
export 'jam_helpers.dart';
export 'jam_ui_models.dart';

/// Creates the backend used for Jam playback (overridden in tests).
final jamBackendFactoryProvider = Provider<AudioBackend Function()>(
  (ref) => () => JustAudioBackend(),
);

final jamCacheDirProvider = FutureProvider<Directory>(
  (ref) async => Directory(p.join(await appSupportDir(), 'jam_cache')),
);

/// Orchestrates one Jam: protocol (host or guest), playback and cache.

class JamController extends Notifier<JamUiState> {
  JamGuestLink? _guest;
  @visibleForTesting
  DateTime Function() now = DateTime.now;

  @visibleForTesting
  JamGuest Function(JamHost) guestFactory = (h) => JamGuest(local: h);
  JamOutput? _output;
  JamClock? _clock;
  JamTransport? _transport;
  CodecoreAudioHandler? _attachedTo;
  StreamSubscription<void>? _hostSub, _guestSub, _lostSub, _linkSub;
  StreamSubscription<JamRequest>? _reqSub;
  Timer? _alive;
  var _syncLogs = 0;
  var _failures = 0;

  /// Our part of «Coda insieme» (R-99): fed into the Jam while the mode is `together`.
  late final _part = JamPart(
    ownId: () => _ownId,
    tracks: () => ref.read(trackRepositoryProvider),
    queries: () => ref.read(libraryQueriesProvider),
    downloads: () => ref.read(downloadIndexProvider.future),
    remoteItems: _remoteItems,
  );

  /// Library tracks as video ids for a remote guest (R-152).
  JamRemoteItems _remoteItems() => JamRemoteItems(
    (t) async => (await ref.read(seedResolverProvider.future)).resolve(t),
  );

  @visibleForTesting
  JamPartFeeder? get debugFeeder => _part.feeder;

  @visibleForTesting
  void debugState(JamState s) => _onState(s);

  final _incoming = StreamController<JamRequest>.broadcast();
  /// Online tracks whose download failed after [addOnline] had accepted them.
  Stream<YtResult> get onlineFailures => _adds.onlineFailures;

  /// Requests to show as a dialog (accept/decline).
  Stream<JamRequest> get incomingRequests => _incoming.stream;

  // Captured in build(): `ref` must not be read while disposing.
  late ShareHubNotifier _hub;

  @override
  JamUiState build() {
    ref.onDispose(_dispose);
    listenSelf((_, _) => _speaker.notify());
    _speaker.pending = false;
    final hub = _hub = ref.read(shareHubProvider.notifier);
    // The hub gets its Jam after it starts: let SpeakerJam retry an open it could not do.
    ref.listen(shareHubProvider.select((s) => s.active), (_, _) => _speaker.notify());
    _reqSub = hub.newJamRequests.listen(_incoming.add);
    hub.onJamEnd = end;
    hub.onJamAction = (req, accept) async {
      if (accept) {
        await acceptRequest(req);
      } else {
        decline(req);
      }
    };
    return const JamUiState();
  }

  Future<void> _dispose() async {
    await _reqSub?.cancel();
    await _teardown(release: false);
    await _incoming.close();
    await _adds.close();
  }

  String get _ownId => _hub.deviceId ?? '';
  JamHost? get _host => _hub.jamHost;

  // ---- starting ------------------------------------------------------------

  late final _requests = JamRequests(
    _speaker,
    () => ref,
    () => state,
    (s) => state = s,
    () => _host,
    () => _hub.port,
    () => ref.read(deviceNameProvider),
    () => _ownId,
    () => now(),
    (h) => guestFactory(h),
    () => _guest,
    (g) => _guest = g,
    _startAsHost,
    _hold,
    _release,
    _attach,
  );

  /// Asks [peer] to start a Jam with this device (this device is the guest).
  Future<void> request(Peer peer) => _requests.request(peer);

  /// Asks to enter the remote Jam of [invite] (QR or code); null is a malformed code.
  Future<void> requestRemote(JamInvite? invite) => _requests.requestRemote(invite);

  /// «Invita chi è vicino»: the bridge of this host runs until the Jam ends (or [stopInviting]).
  Future<void> invite() async {
    if (state.inviting || state.remote || state.phase == JamPhase.requesting || state.phase == JamPhase.ended) return;
    if (state.active && !state.isHost) return;
    state = state.copyWith(inviting: true);
    await _hold(); // the hub's Jam endpoint must be up for the bridge
  }

  /// Closes the invitation before any Jam started; during a Jam it goes on.
  Future<void> stopInviting() async {
    if (!state.inviting || state.active) return;
    state = state.copyWith(inviting: false);
    if (state.phase == JamPhase.idle) await _release(); // the bridge has its own hold
  }

  /// This host's Jam is the speaker's, or waits to become so: the bridge is on (D-226).
  bool get hostStarting => _speaker.starting;

  bool get speakerJam => _speaker.pending || (state.active && state.isHost && (state.jam?.speaker ?? false));

  /// Follows an accepted guest link, LAN or remote, and starts the Jam on it.
  Future<void> _attach(JamGuestLink guest) async {
    _lostSub = guest.lost.listen((_) => _finish(lost: true));
    _guestSub = guest.states.listen(_onState);
    _linkSub = guest.links.listen((l) => state = state.copyWith(link: l));
    await _begin(JamRole.guest, guest.state!);
    // States that came while starting were dropped by _onState (not active yet).
    final latest = guest.state;
    if (latest != null && state.active && latest.version > (state.jam?.version ?? -1)) _onState(latest);
  }

  void cancelRequest() => _requests.cancel();

  /// The user accepted [req]: the host admits it directly; a guest forwards
  /// the invitation to the host.
  Future<void> acceptRequest(JamRequest req) => _requests.acceptRequest(req);

  late final _speaker = JamSpeaker(() => state, (s) => state = s, () => _host, (n) => _hub.speakerJamName = n, () => _ownId,
      () => ref.read(deviceNameProvider), send, _teardown, end, openSpeakerJam, closeSpeakerJamSilently);

  /// The controller as [SpeakerJam] sees it.
  SpeakerJamPort get speakerPort => _speaker;

  Future<bool> openSpeakerJam() => _speaker.openSpeakerJam();

  Future<JamError?> continueOnPhone() => _speaker.continueOnPhone();

  Future<void> closeSpeakerJamSilently() => _speaker.closeSpeakerJamSilently();

  /// Opens the Jam as its host with [seed] as the starting queue; what was playing keeps playing.
  Future<void> _startAsHost(JamState s, List<Track> seed, {bool speaker = false}) async {
    final host = _host;
    if (host == null) return;
    if (speaker) _hub.speakerJamName = ref.read(deviceNameProvider);
    await _hold();
    _hostSub = host.changes.listen((_) {
      final js = host.state;
      if (js != null) _onState(js);
    });
    final handler = ref.read(audioHandlerProvider);
    final wasPlaying = handler.isPlaying;
    final position = ref.read(positionProvider).value ?? Duration.zero;
    // What does not fit in the Jam stays in our part for «Coda insieme» (R-99).
    await _begin(JamRole.host, host.state ?? s, seed: [for (final t in seed) t.id]);
    if (seed.isNotEmpty) {
      final n = (await _adds.addTracks(seed, inherited: true, keyed: true)).added;
      AppLog.i('jam: $n of ${seed.length} queued tracks added to the Jam');
      // Music that was playing keeps playing, from the same point.
      if (n > 0 && wasPlaying) {
        if (position > const Duration(seconds: 1)) {
          await send(JamCommand.seek(position.inMilliseconds));
        }
        await send(const JamCommand.play());
      }
    }
  }

  void decline(JamRequest req) => _host?.decline(req.id);

  /// Participant id -> name for the whole Jam: a guest who left is no longer
  /// among the participants, but their tracks stay in the queue.
  final _seenNames = <String, String>{};

  String? seenName(String id) => _seenNames[id];

  /// The Jam's file cache while a Jam runs (read by «Aggiungi alla libreria», D-690).
  JamCache? get cache => _media.cache;

  /// The guest's own queue (or a host's shuffle mode) from before the Jam.
  late final _local = JamLocalQueue(() => ref, () => _part.unplayed(state.jam),
      hostPlayed: () => _part.hostPlayed(_host?.state ?? state.jam, jamNowMs()));

  @visibleForTesting
  Future<void> debugFinish({bool lost = false}) => _finish(lost: lost);

  @visibleForTesting
  Future<void> debugBegin(JamRole role, JamState s, {List<int> seed = const []}) => _begin(role, s, seed: seed);

  /// [seed]: the host's starting queue (library ids), the part its feeder holds.
  Future<void> _begin(JamRole role, JamState s, {List<int> seed = const []}) async {
    _seenNames.clear();
    await (role == JamRole.guest ? _local.save() : _local.saveMode(seed));
    // Lost or ended while saving: _finish already tore everything down.
    if (state.phase == JamPhase.ended) return;
    final saved = _local.saved;
    if (role == JamRole.guest && saved != null) {
      _part.start(
        rotateQueueFromCurrent(saved.ids, saved.index),
        _sendResult,
        remote: state.remote,
      );
    } else if (role == JamRole.host) {
      _part.start(seed, _sendResult); // an empty queue still gets suggestions (R-102)
    }
    try {
      await _beginJam(role, s);
    } on Object catch (e, st) {
      // Do not leave the disk held for the whole session.
      AppLog.w('jam: start failed', e, st);
      state = state.copyWith(phase: JamPhase.ended, lost: true);
      await _teardown();
      rethrow;
    }
  }

  Future<void> _beginJam(JamRole role, JamState s) async {
    // Local playback yields to the Jam.
    try {
      await ref.read(audioHandlerProvider).pause();
    } on Object catch (e, st) {
      AppLog.w('jam: could not pause local player', e, st);
    }
    if (state.phase == JamPhase.ended) return;
    final dir = await ref.read(jamCacheDirProvider.future);
    if (state.phase == JamPhase.ended) return;
    final cache = JamCache(dir);
    await cache.clear();
    if (state.phase == JamPhase.ended) return;
    _media.cache = cache;
    _failures = 0;
    final clock = _clock = _makeClock(role);
    final backend = ref.read(jamBackendFactoryProvider)();
    _output =
        JamOutput(
            deviceId: _ownId,
            backend: backend,
            resolve: _media.resolve,
            clock: clock,
            latencyMs: ref.read(settingsProvider).jamLatencyMs,
          )
          ..onSyncError = (e) {
            if (!state.active) return;
            state = state.copyWith(syncErrorMs: e);
            if (++_syncLogs % 10 == 0) {
              AppLog.i(
                'jam sync: error ${e}ms, clock offset '
                '${_clock?.offsetMs}ms (rtt ${_clock?.rttMs}ms)',
              );
            }
          }
          ..onTrackEnded = (id) {
            send(JamCommand.trackEnded(id));
          }
          ..onItemFailed = _onItemFailed;
    _host?.resolveFile = _media.localFile;
    _host?.resolveMeta = _media.localMeta;
    _host?.resolveCover = _media.localCover;
    // The notification and the lock screen now speak for the Jam.
    final handler = ref.read(audioHandlerProvider);
    _attachedTo = handler;
    final transport = _transport = JamTransport(
      send: send,
      nowMs: jamNowMs,
    );
    handler.attachRemote(transport);
    state = state.copyWith(phase: JamPhase.active, role: role, jam: s);
    if (role == JamRole.host) {
      // A guest that vanished (crash, Wi-Fi off) must not keep the Jam open.
      _alive = Timer.periodic(const Duration(seconds: 10), (_) {
        _host?.dropStale(const Duration(seconds: 75));
        _host?.expire(); // a 60 s remote request leaves the host sheet
        final js = _host?.state;
        if (js != null) _onState(js);
      });
    }
    _onState(s);
  }

  /// Reference clock: the host's own for a host, estimated for a guest.
  JamClock _makeClock(JamRole role) {
    if (role == JamRole.host) {
      return JamClock(
        probe: () async => null,
        localNowMs: () => DateTime.now().millisecondsSinceEpoch,
      );
    }
    late final JamClock c;
    c = JamClock(probe: () async => _guest?.probeHostTime(c.localNowMs));
    unawaited(c.sync().then((_) => c.start()));
    return c;
  }

  /// Latency compensation changed in the settings.
  void setLatencyMs(int ms) {
    final v = ms.clamp(-500, 1000);
    ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(jamLatencyMs: v));
    _output?.latencyMs = v;
  }

  // ---- state & playback ----------------------------------------------------

  List<String> _unreachableIds() =>
      ref.read(shareHubProvider.notifier).jamHost?.unreachableIds() ?? const [];

  void _onState(JamState s) {
    if (state.phase != JamPhase.active) return;
    // Leaving: the part to give back is already worked out; a late state without our tracks is ignored.
    if (_part.exitPart != null) return;
    for (final p in s.participants) {
      if (p.name.isNotEmpty) _seenNames[p.id] = p.name;
    }
    state = state.copyWith(jam: s, unreachable: _unreachableIds());
    _transport?.update(s);
    if (s.ended) {
      unawaited(_finish());
      return;
    }
    unawaited(_output?.apply(s));
    _media.precache(s);
    _media.syncPins(s);
    _adds.seen(s.items);
    _part.notePlayed(s);
    unawaited(_part.feeder?.update(s));
    // Our part moved on: what the disk keeps for a closed app follows it (D-341).
    _local.refreshAside();
  }

  void _onItemFailed(int id) {
    _failures++;
    if (_failures > 3) {
      send(const JamCommand.pause());
      return;
    }
    send(JamCommand.trackEnded(id)); // skip to the next one
  }

  late final _media = JamMedia(() => ref, () => _ownId, () => state, () => _host, () => _guest?.files);

  Future<Uint8List?> fetchCover(JamItem item) => _media.fetchCover(item);

  Future<TrackMeta> fetchMeta(JamItem item) => _media.fetchMeta(item);

  // ---- commands ------------------------------------------------------------

  Future<JamError?> send(JamCommand cmd) async {
    if (!state.active) return JamError.ended;
    // Removing our own fed track takes it out of our part for good (R-100): before the
    // new state reaches the feeder, which would see it as lost.
    final key = _part.ownPartKey(state.jam, cmd);
    if (key != null) _part.feeder?.forget(key);
    return (await _dispatch(cmd))?.error;
  }

  Future<JamResult?> _dispatch(JamCommand cmd) async =>
      state.role == JamRole.host ? _host?.apply(cmd) : await _guest?.send(cmd);

  Future<JamResult> _sendResult(JamCommand cmd) async {
    if (!state.active) return const JamResult.fail(JamError.ended);
    return await _dispatch(cmd) ?? const JamResult.fail(JamError.notFound);
  }

  @visibleForTesting
  // ignore: use_setters_to_change_properties
  void debugSetClock(JamClock c) => _clock = c;

  /// The Jam's reference clock (the host's), the one `JamState.positionAt` is on.
  int jamNowMs() => _clock?.jamNowMs() ?? DateTime.now().millisecondsSinceEpoch;

  /// The host decides (R-95); a host from before `previous` answers `invalid`
  /// and we fall back to the rule on our own state.
  Future<JamError?> _previousOrFallback(JamState s) async {
    final e = await send(const JamCommand.previous());
    return e == JamError.invalid ? send(jamPreviousCommand(s, jamNowMs())) : e;
  }

  /// «Previous» as in the player (D-160): restart, or the item before.
  Future<JamError?> previous() {
    final s = state.jam;
    if (s == null) return Future.value(JamError.ended);
    return _previousOrFallback(s);
  }

  late final _adds = JamAdds(() => ref, () => _ownId, () => state, () => _host, _part, send,
      () => ref.read(streamCacheProvider), (key, r) => ref.read(streamPreparerProvider).ready(key, r));

  Future<JamAddResult> addLibraryIds(List<int> ids) => _adds.addLibraryIds(ids, addOnline, addTracks, () => queueFull);

  /// Adds library tracks, owned by this device, to the shared queue.
  Future<JamAddResult> addTracks(List<Track> tracks, {bool inherited = false}) =>
      _adds.addTracks(tracks, inherited: inherited);

  /// Tracks of the last [addTracks] a remote guest could not find online (D-240).
  int get lastNotFound => _adds.lastNotFound;

  /// «Coda insieme» is full from the current track back: the reducer refuses every add (D-194).
  bool get queueFull => _adds.queueFull;

  bool addOnline(YtResult r) => _adds.addOnline(r);

  Future<void> setOutput(String deviceId) =>
      send(JamCommand.setOutput(deviceId));

  /// Turns [deviceId] on or off as an output (at least one stays on).
  Future<void> toggleOutput(String deviceId) {
    final now = state.jam?.outputs ?? const <String>[];
    final next = now.contains(deviceId)
        ? now.where((d) => d != deviceId).toList()
        : [...now, deviceId];
    if (next.isEmpty) return Future.value();
    return send(
      next.length == 1
          ? JamCommand.setOutput(next.first)
          : JamCommand.setOutputs(next),
    );
  }

  /// Host ends for both; the guest just leaves.
  Future<void> end() async {
    if (state.phase == JamPhase.idle) {
      // No Jam yet: a waiting speaker Jam or an open invitation.
      await closeSpeakerJamSilently();
      state = state.copyWith(inviting: false);
      await _release();
      return;
    }
    if (state.role == JamRole.host) {
      _host?.endSession();
      await Future<void>.delayed(const Duration(milliseconds: 300));
    } else {
      _part.exitPart = _part.remaining(state.jam);
      // The host drops us on /leave: that poll error is not a lost Jam.
      await _lostSub?.cancel();
      _lostSub = null;
      await _guest?.leave();
    }
    await _finish(left: state.role != JamRole.host);
  }

  Future<void> _finish({bool lost = false, bool left = false}) async {
    if (state.phase == JamPhase.ended || state.phase == JamPhase.idle) return;
    state = state.copyWith(phase: JamPhase.ended, lost: lost, left: left, inviting: false);
    await _teardown();
  }

  Future<void> _teardown({bool release = true}) async {
    _speaker.phoneOnly = false;
    _hub.speakerJamName = null;
    _alive?.cancel();
    _alive = null;
    await _hostSub?.cancel();
    await _guestSub?.cancel();
    await _lostSub?.cancel();
    await _linkSub?.cancel();
    _hostSub = _guestSub = _lostSub = _linkSub = null;
    _clock?.stop();
    _clock = null;
    // Give the system controls back to the local player.
    _attachedTo?.attachRemote(null);
    _attachedTo = null;
    _part.stop();
    // Not while the app itself is going away: the saved queue stays on disk.
    if (release) await _local.restore();
    _part.clear();
    await _transport?.dispose();
    _transport = null;
    await _output?.dispose();
    _output = null;
    _adds.endJam();
    await _media.dispose();
    _host?.resolveFile = null;
    _host?.resolveMeta = null;
    _host?.resolveCover = null;
    _host?.clearSession();
    final g = _guest;
    _guest = null;
    await g?.dispose();
    if (release) await _release();
  }

  late final _holder = JamHold(({remote = false}) => _hub.holdJam(remote: remote), ({remote = false}) => _hub.releaseJam(remote: remote),
      () => ref.mounted);

  Future<void> _hold({bool remote = false}) => _holder.hold(remote: remote);

  Future<void> _release() => _holder.release();

  /// Back to idle after the "ended" screen was shown.
  void reset() {
    if (state.phase == JamPhase.ended || (state.phase == JamPhase.idle && state.outcome != null)) {
      state = const JamUiState();
    }
  }
}

/// The cover bytes of another device's queue item [id] (null: show the placeholder).
final jamTrackCoverProvider = FutureProvider.autoDispose.family<Uint8List?, int>((ref, id) {
  final item = ref.read(jamProvider).jam?.items.where((i) => i.id == id).firstOrNull;
  return item == null ? Future.value() : ref.read(jamProvider.notifier).fetchCover(item);
});

/// The meta of item [id]: kept across the panels' tabs, dropped with the Jam (ids restart).
final jamTrackMetaProvider = FutureProvider.autoDispose.family<TrackMeta, int>((ref, id) {
  ref..cacheFor(kFamilyCache)..watch(jamProvider.select((s) => s.active));
  final item = ref.read(jamProvider).jam?.items.where((i) => i.id == id).firstOrNull;
  return item == null ? Future.value(const TrackMeta()) : ref.read(jamProvider.notifier).fetchMeta(item);
});

final jamProvider = NotifierProvider<JamController, JamUiState>(
  JamController.new,
);

/// Online tracks the Jam accepted but could not download or add.
final jamOnlineFailuresProvider = StreamProvider<YtResult>(
  (ref) => ref.watch(jamProvider.notifier).onlineFailures,
);

/// Requests to show as an accept/decline dialog.
final jamRequestsProvider = StreamProvider<JamRequest>(
  (ref) => ref.watch(jamProvider.notifier).incomingRequests,
);
