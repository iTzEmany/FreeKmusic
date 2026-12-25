import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shelf/shelf.dart' show Handler;
import 'package:permission_handler/permission_handler.dart';

import '../l10n/l10n_for.dart';
import '../core/app_log.dart';
import '../data/db/app_database.dart';
import '../services/jam/jam_host.dart';
import 'jam_gate_providers.dart';
import '../services/share/device_identity.dart';
import '../services/share/discovery.dart';
import '../l10n/app_localizations.dart';
import '../services/share/offer_node.dart';
import '../services/share/offers.dart';
import '../services/share/playlist_parts.dart';
import '../services/share/pairing.dart';
import '../services/share/pairing_client.dart';
import '../services/share/continue_leases.dart';
import 'hub_notices.dart';
import 'jam_requests_open.dart';
import 'hub_routes.dart';
import 'hub_offers.dart';
import 'hub_pairing.dart';
import 'hub_sending.dart';
import 'hub_sync.dart';
import 'send_outcome.dart';
export 'send_outcome.dart';
import 'share_hub_state.dart';
export 'share_hub_state.dart';
import '../services/share/hub_server.dart';
import '../services/share/lease_sweep.dart';
import '../services/share/continue_routes.dart';
import '../services/share/move_manifest.dart';
import '../services/share/move_routes.dart';
import '../core/app_info.dart';
import '../core/constants.dart' show kEnableYoutube;
import 'backup_providers.dart';
import 'podcast_providers.dart' show podcastsDirProvider;
import '../data/sync/playlist_sync.dart';
import '../services/share/trusted_devices.dart';
import '../services/share/share_notifier.dart';
import '../core/paths.dart';
import '../core/platform.dart';
import 'database_providers.dart';
import 'desktop_notifier_providers.dart';
import 'settings_providers.dart';
import 'youtube_providers.dart' show downloadIndexProvider, publishReceived, receiveDir, resolveDownloadFolder;
export 'youtube_providers.dart' show publishReceived, receiveDir;
import 'library_providers.dart';
import 'online_providers.dart' show afterReceive, creditsRepositoryProvider;
import 'share_providers.dart';
import 'share_quiet.dart';
import 'startup_providers.dart';

/// Owns the offer endpoint and the discovery beacon. It runs while someone
/// needs it (Share screen open, "receive from LAN" on) or an outgoing offer
/// is still open, so the sender can leave the screen.
class ShareHubNotifier extends Notifier<ShareHubState> {
  OfferService? _service;
  DeviceIdentity? _identity;
  OfferNode? _node;
  JamHost? _jam;
  LanDiscovery? _discovery;
  String? _speakerJamName;

  /// The name the beacon announces for the speaker's Jam; null = none.
  String? get speakerJamName => _speakerJamName;
  set speakerJamName(String? v) {
    _speakerJamName = v;
    _discovery?.speakerJamName = v;
  }

  String? _speakerJamRid;

  /// Id of the remote Jam announced next to the name (set by the bridge); null = none.
  String? get speakerJamRid => _speakerJamRid;
  set speakerJamRid(String? v) {
    _speakerJamRid = v;
    _discovery?.speakerJamRid = v;
  }

  StreamSubscription<List<Peer>>? _peerSub;
  StreamSubscription<void>? _changeSub, _jamSub;
  QuietSweep? _sweep;
  int _users = 0;
  bool _starting = false;
  late final _parts = PlaylistParts(accept: accept, decline: decline);


  /// New pending offers (the shell turns them into a dialog).
  Stream<IncomingOffer> get newIncoming => _notices.newIncoming;

  /// Someone asked to pair: show the PIN and their fingerprint (see `acceptPairing`).
  Stream<PairRequest> get pairRequests => _pairing.requests;

  /// Jam protocol endpoint of this device; null while the hub is stopped.
  JamHost? get jamHost => _jam;

  /// Own device id, once the hub has been started.
  String? get deviceId => _service?.deviceId;

  /// Port of the HTTP endpoint (offers and Jam), while running.
  int? get port => _node?.port;

  /// Ensures the endpoint is up for a Jam and keeps it up until [releaseJam].
  /// [remote]: the notification says the Jam is a remote one (D-243). Holders
  /// are counted: the host's own and the bridge's can overlap.
  Future<void> holdJam({bool remote = false}) async {
    _jamHolds++;
    if (remote) _remoteHolds++;
    await enter();
    // Released while the endpoint was starting: do not bring the service back.
    if (_jamHolds > 0) await _startJamService();
  }

  Future<void> releaseJam({bool remote = false}) async {
    if (_jamHolds > 0) _jamHolds--;
    if (remote && _remoteHolds > 0) _remoteHolds--;
    await _restoreService(); // Jam text may change, or back to sharing / receiving
    await leave();
  }

  /// The one Android service shows, by priority: Jam, sharing files with another device of mine, receiving.
  /// Calls are chained, so the native start/stop never reorder; each one reads the state when it runs.
  Future<void> _restoreService() => _svc = _svc.then((_) => _applyService()).catchError((Object e, StackTrace st) {
        AppLog.w('could not update the service notification', e, st);
      });

  Future<void> _svc = Future.value();

  Future<void> _applyService() {
    if (_jamHolds > 0) return _startJamService();
    final to = _sharingWith;
    if (to != null && to.isNotEmpty) {
      final t = _l10n.continueSharingWith(to);
      return _platform.startService(title: t, text: t, disable: _l10n.receiveServiceDisable);
    }
    if (ref.read(settingsProvider).receiveFromLan) return _startReceiveService();
    return _platform.stopService();
  }

  late final _server = HubServer(
    mounted: () => ref.mounted,
    appSupport: appSupportDir,
    identityLoaded: (identity) {
      ref.read(lanClientProvider).identity = identity;
      _identity = identity;
    },
  );

  late final _pairing = HubPairing(
    trusted: () => ref.read(trustedDevicesProvider),
    addTrusted: (d) => ref.read(trustedDevicesProvider.notifier).add(d),
    lan: () => ref.read(lanClientProvider),
    ensureRunning: _ensureRunning,
    identity: () => _identity,
    service: () => _service,
  );

  late final _sync = HubSync(
    read: ref.read,
    lan: lanClientProvider,
    trusted: trustedDevicesProvider,
    downloadIndex: downloadIndexProvider.future,
    ensureRunning: _ensureRunning,
    peerOf: _peerOf,
    node: () => _node,
    sendOffer: sendOffer,
  );

  late final _notices = HubNotices(
    platform: () => _platform,
    l10n: () => _l10n,
    desktop: () => ref.read(desktopNotifierProvider),
    jam: () => _jam,
    service: () => _service,
    onJamAction: () => onJamAction,
    openRequests: () => ref.read(jamRequestsOpenProvider.notifier).open(),
    acceptOffer: accept,
    declineOffer: decline,
  );

  late final _sending = HubSending(
    ensureRunning: _ensureRunning,
    service: () => _service,
    node: () => _node,
    lan: () => ref.read(lanClientProvider),
    pinOf: _pairing.pinOf,
    entries: (tracks, withShadow) async {
      final b = await buildShareEntriesCounted(ref, tracks, withShadow: withShadow);
      return (entries: b.entries, missing: b.missing, unsupported: b.unsupported, shadow: b.shadow);
    },
    publish: _publish,
    failed: (e) => state = state.copyWith(error: e),
  );

  late final _offers = HubOffers(
    read: ref.read,
    lan: () => ref.read(lanClientProvider),
    covers: coverStoreProvider,
    scanner: libraryScannerProvider,
    credits: creditsRepositoryProvider,
    downloadIndex: downloadIndexProvider.future,
    downloadFolder: resolveDownloadFolder,
    receiveDir: receiveDir,
    publishReceived: (path) => publishReceived(ref.read, path),
    afterReceive: (id) => afterReceive(ref.read, id),
    pinOf: _pairing.pinOf,
    parts: _parts,
    notify: () => _service?.notify(),
    failed: (e) => state = state.copyWith(error: e),
  );

  late final _lease = LeaseSweep(
    mounted: () => ref.mounted,
    nameOf: (fp) {
      final d = fp == null ? null : ref.read(trustedDevicesProvider).byFingerprint(fp);
      final peer = d == null ? null : _peerOf(d.id)?.name;
      return d?.name ?? peer ?? '';
    },
    noticeChanged: () => unawaited(_restoreService()),
    idle: _maybeStop,
  );

  /// Files this device lets an arrival fetch over the LAN (`/continue/<lease>/file/<n>`).
  ContinueLeases get leases => _lease.leases;

  String? get _sharingWith => _lease.sharingWith;

  Future<void> _startReceiveService() {
    final l = _l10n;
    return _platform.startService(
      title: l.receiveServiceTitle,
      text: l.receiveServiceText,
      disable: l.receiveServiceDisable,
    );
  }

  /// Keeps the process alive with the screen off (Android foreground service).
  Future<void> _startJamService() {
    final l = _l10n;
    return _platform.startService(
      title: _remoteHolds > 0 ? l.jamRemoteActive : l.jamPlaying,
      text: _remoteHolds > 0 ? l.jamPlaying : l.jamIncomingBody,
      disable: _remoteHolds > 0 ? l.jamRemoteEnd : l.jamEnd,
    );
  }

  int _jamHolds = 0, _remoteHolds = 0;
  bool get _jamHeld => _jamHolds > 0;

  /// Set by the Jam controller: "End" pressed on the service notification.
  void Function()? onJamEnd;

  /// Set by the Jam controller: the user answered a request from a notification.
  FutureOr<void> Function(JamRequest request, bool accept)? onJamAction;

  ShareNotifier get _platform => ref.read(shareNotifierProvider);

  AppLocalizations get _l10n =>
      l10nFor(ref.read(settingsProvider).language);

  @override
  ShareHubState build() {
    ref.onDispose(_teardown);
    final platform = ref.read(shareNotifierProvider);
    platform.onOfferAction = _notices.onAction;
    platform.onDisableReceive = () {
      if (_jamHeld) {
        onJamEnd?.call();
        return;
      }
      if (_sharingWith != null) {
        leases.revokeAll(); // «Stop» on the sharing notice ends the sharing, not the receiving
        return;
      }
      ref
          .read(settingsProvider.notifier)
          .update((s) => s.copyWith(receiveFromLan: false));
    };
    platform.onAppResumed = _notices.onResume;
    platform.onAppPaused = _notices.onPause;
    ref.listen(
      settingsProvider.select((s) => s.receiveFromLan),
      (_, on) => _applyReceiveSetting(on),
    );
    // Not at launch: the server, the discovery and the Android service start
    // once the app is on screen, if the setting is still on by then.
    if (ref.read(settingsProvider).receiveFromLan) {
      ref.read(startupSettledProvider.future).then((_) {
        if (ref.mounted && ref.read(settingsProvider).receiveFromLan) {
          unawaited(_applyReceiveSetting(true));
        }
      });
    }
    return const ShareHubState();
  }

  /// "Receive from the local network" on/off: endpoint, discovery and (on
  /// Android) the foreground service with its notification.
  Future<void> _applyReceiveSetting(bool on) async {
    if (!ref.mounted) return;
    if (on) {
      if (isAndroid) {
        try {
          await Permission.notification.request();
        } on Object catch (e) {
          AppLog.d('notification permission not asked', e); // no activity yet
        }
      }
      await _ensureRunning();
      await _restoreService();
    } else {
      await _restoreService();
      _maybeStop();
    }
  }

  Future<void> enter() async {
    _users++;
    await _ensureRunning();
  }

  Future<void> leave() async {
    if (_users > 0) _users--;
    _maybeStop();
  }

  Future<void> _ensureRunning() async {
    if (_node?.running == true || _starting) return;
    _starting = true;
    try {
      final store = ref.read(settingsStoreProvider);
      final service =
          OfferService(
              deviceId: await store.deviceId(),
              deviceName: ref.read(deviceNameProvider),
            )
            ..acceptsPart = ((id, host, fp, key, part, parts) => _parts.accepts(id, host, fp, key, part, parts))
            ..onCancelled = ((o) => _parts.firstDone(o, ok: false))
            ..onIncoming = (o) {
              final fp = o.callerFingerprint;
              final trusted = ref.read(trustedDevicesProvider);
              o.trusted = fp != null && trusted.matches(o.fromId, fp);
              _publish();
              // The next part of a big playlist already confirmed: no question.
              if (_parts.handle(o)) return;
              // A trusted device with «accept automatically» needs no question.
              if (o.trusted && trusted.byId(o.fromId)!.autoAccept) {
                unawaited(accept(o));
                return;
              }
              _notices.surfaceIncoming(o);
            };
      final gate = ref.read(jamGateProvider);
      await gate.ready;
      final jam = JamHost(
        deviceId: service.deviceId,
        deviceName: service.deviceName,
        gate: gate,
        guestName: _l10n.jamGuest,
      )
        ..onRequest = _notices.surfaceJamRequest
        ..onAutoAccept = (r) => onJamAction?.call(r, true);
      final running = await _server.start(
        service: service,
        disposeJam: jam.dispose,
        extraRoutes: {
          '/jam': jam.buildRouter().call,
          '/continue': buildContinueFileRouter(leases),
          '/move': moveServer.fileRouter,
        },
        secureRoutes: (identity) => _secureRoutes(identity, service),
        speakerJamName: () => _speakerJamName,
        speakerJamRid: () => _speakerJamRid,
      );
      if (running == null) return;
      final discovery = running.discovery;
      _jam = jam;
      _service = service;
      _node = running.node;
      _discovery = discovery;
      // A Jam started after the beacon was built and before _discovery was set would be lost otherwise.
      discovery
        ..speakerJamName = _speakerJamName
        ..speakerJamRid = _speakerJamRid;
      _peerSub = discovery.peers.listen((_) => _publish());
      _changeSub = service.changes.listen((_) {
        _notices.clearStale();
        _publish();
        _maybeStop();
      });
      _jamSub = jam.changes.listen((_) => _maybeStop()); // the last waiting request gone lets the hub stop
      _sweep = QuietSweep(onQuiet: (q) => discovery.quiet = q, tick: () {
        service.expire();
        _publish();
        _maybeStop();
      });
      state = state.copyWith(active: true, clearError: true);
      _publish();
    } on Object catch (e, st) {
      AppLog.e('share hub start failed', e, st);
      await _shutdown();
    } finally {
      _starting = false;
    }
  }

  void _publish() {
    final s = _service;
    if (s == null || !ref.mounted) return;
    state = state.copyWith(
      peers: _discovery?.current ?? const [],
      incoming: s.incoming.values.toList()
        ..sort((a, b) => b.receivedAt.compareTo(a.receivedAt)),
      outgoing: s.outgoing.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    );
  }

  bool get _busy {
    final s = _service;
    if (s == null) return false;
    return s.hasOpenOutgoing || _offers.cancels.isNotEmpty || (_jam?.hosting ?? false) || (_jam?.waiting ?? false) || _sharingWith != null || leases.hasPending; // a fresh lease nobody fetched from yet holds the hub up for kContinueFirstFetch
  }

  void _maybeStop() {
    if (!ref.mounted) return;
    final wantsOn =
        _users > 0 || ref.read(settingsProvider).receiveFromLan || _busy;
    if (!wantsOn && _node != null) unawaited(_shutdown());
  }

  Future<void> _shutdown() async {
    await _teardown();
    if (ref.mounted) state = const ShareHubState();
  }

  /// Stops sockets and timers; safe to call from `onDispose` (touches no state).
  Future<void> _teardown() async {
    _lease.reset(); // the revoke callback must not start a second teardown
    _sweep?.cancel();
    _sweep = null;
    await _peerSub?.cancel();
    await _changeSub?.cancel();
    await _jamSub?.cancel();
    _peerSub = _changeSub = _jamSub = null;
    await _discovery?.dispose();
    await _node?.stop();
    _moveServer?.end(); // the move's token does not outlive the node; never built here (ref may be gone)
    _service?.dispose();
    _parts.dispose();
    _jam?.dispose();
    _jam = null;
    _discovery = null;
    _node = null;
    _service = null;
  }

  // ---- sending -------------------------------------------------------------

  /// Sends an offer (metadata only) to [peer]; the outcome says what travelled and what was dropped.
  /// With [playlistName] [tracks] are a playlist in order: it arrives as a playlist (D-760), shadow rows
  /// included (D-761), and over 500 tracks as several offers with the same key (D-762).
  Future<SendOutcome> sendOffer(Peer peer, List<Track> tracks, {String? playlistName}) =>
      _sending.sendOffer(peer, tracks, playlistName: playlistName);

  Future<void> cancelOutgoing(OutgoingOffer offer, Peer? peer) => _sending.cancelOutgoing(offer, peer);

  // ---- receiving -----------------------------------------------------------

  Future<void> decline(IncomingOffer o) => _offers.decline(o);

  Future<void> accept(IncomingOffer o) => _offers.accept(o);

  void clearFinished() {
    final s = _service;
    if (s == null) return;
    s.incoming.removeWhere(
      (_, o) =>
          o.status != OfferStatus.pending && o.status != OfferStatus.accepted,
    );
    s.outgoing.removeWhere((_, o) => !o.open);
    _publish();
  }

  // ---- pairing and playlist sync (HTTPS only) ------------------------------
  Map<String, Handler> _secureRoutes(DeviceIdentity identity, OfferService service) => hubSecureRoutes(
    read: ref.read,
    trusted: () => ref.read(trustedDevicesProvider),
    pairing: _pairing.serve(identity, service),
    onWant: _sync.offerWanted,
    continueHost: () => continueHost,
    hostOf: () => _host,
    move: moveServer.secureRouter,
  );

  /// The person here answers «Mandare tutto a NAME?» (set by the move screens); without it the move is declined.
  Future<bool> Function(String deviceName)? onMoveConfirm;

  /// The started move ended on the new device's side (set by the sending screen).
  void Function()? onMoveEnd;

  /// The old device's side of the move (I-15): trusted caller that is mine, a token for the files in clear.
  MoveServer? _moveServer;

  /// What the old device has sent so far, for the sending screen.
  final moveServed = ValueNotifier<MoveServed>(const MoveServed());
  MoveServer get moveServer => _moveServer ??= MoveServer(
    isTrusted: (fp) => ref.read(trustedDevicesProvider).byFingerprint(fp) != null,
    isMine: (fp) => ref.read(trustedDevicesProvider).byFingerprint(fp)?.mine ?? false,
    markMine: (fp) {
      final d = ref.read(trustedDevicesProvider).byFingerprint(fp);
      if (d != null) ref.read(trustedDevicesProvider.notifier).setMine(d.id, true);
    },
    nameOf: (fp) => ref.read(trustedDevicesProvider).byFingerprint(fp)?.name ?? '',
    confirm: (name) async => await onMoveConfirm?.call(name) ?? false,
    snapshot: () async => buildMoveSnapshot(
      ref.read(databaseProvider),
      podcastsDir: await ref.read(podcastsDirProvider.future),
      appVersion: kAppVersion,
      flavor: kEnableYoutube ? 'full' : 'lite',
    ),
    backup: (out) async => (await ref.read(backupServiceProvider.future)).createBackup(out),
    tempDir: () => Directory.systemTemp.createTemp('codecore-move'),
    appVersion: kAppVersion,
    flavor: kEnableYoutube ? 'full' : 'lite',
    schemaVersion: kSchemaVersion, // the constant: building the node must not open the database
  )
    ..onServed = ((s) => moveServed.value = s)
    ..onEnded = () => onMoveEnd?.call();

  /// «Continua qui» of this device, registered by its controller; null until that exists.
  ContinueHost? continueHost;

  ContinueHost get _host => continueHost ?? (throw const ContinueException(ContinueFailure.busy));

  /// The person here accepted (or refused) a pairing whose PIN was proven.
  bool acceptPairing(PairRequest r) => _pairing.accept(r);

  void rejectPairing(PairRequest r) => _pairing.reject(r);

  /// Our own fingerprint, for the pairing screens.
  String? get ownFingerprint => _identity?.fingerprint;

  /// Pairs with [peer] (PIN typed here, shown there). Saves it as trusted.
  Future<PairedPeer> pairWith(Peer peer, Future<String?> Function(String peerFingerprint, int? attemptsLeft) askPin) =>
      _pairing.pairWith(peer, askPin);

  /// Reads the playlists of the trusted [device] and plans what a sync does.
  Future<SyncPlan> planPlaylistSync(TrustedDevice device) => _sync.planPlaylistSync(device);

  /// Writes the playlists of [plan]; its collections only when [collections] (the user confirmed them). Returns
  /// how many playlists were written.
  Future<int> applyPlaylistSync(SyncPlan plan, {bool collections = false}) => _sync.applyPlaylistSync(plan, collections: collections);

  /// Applies the settings of [plan] whose keys the user picked ([keys]): they have no date, so none is applied by itself.
  void applySettingsSync(SyncPlan plan, Set<String> keys) => _sync.applySettingsSync(plan, keys);

  /// «Chiedi i brani mancanti»: the other device offers us the tracks of [plan] that it has. Returns how many it found.
  Future<int> askMissingTracks(TrustedDevice device, SyncPlan plan) => _sync.askMissingTracks(device, plan);

  Peer? _peerOf(String deviceId) {
    for (final p in state.peers) {
      if (p.id == deviceId) return p;
    }
    return null;
  }
}

final shareHubProvider = NotifierProvider<ShareHubNotifier, ShareHubState>(
  ShareHubNotifier.new,
);

/// New pending offers, for the app-wide accept/decline dialog.
final pairRequestsProvider = StreamProvider<PairRequest>(
  (ref) => ref.watch(shareHubProvider.notifier).pairRequests,
);

final shareOffersProvider = StreamProvider<IncomingOffer>(
  (ref) => ref.watch(shareHubProvider.notifier).newIncoming,
);

/// Starts listening at launch when "receive from the local network" is on.
final shareAutoStartProvider = Provider<void>((ref) {
  // Creating the hub is enough: it applies the saved setting by itself.
  ref.read(shareHubProvider);
});

final shareNotifierProvider = Provider<ShareNotifier>(
  (ref) => createShareNotifier(),
);
