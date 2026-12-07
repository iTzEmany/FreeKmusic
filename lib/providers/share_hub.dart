import 'dart:async';
import 'dart:io';
import 'dart:ui' show AppLifecycleState, Locale;

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart' show Handler;
import 'package:permission_handler/permission_handler.dart';

import '../core/app_log.dart';
import '../data/db/app_database.dart';
import 'device_inventory_providers.dart';
import '../data/repositories/playlist_sync_repository.dart';
import '../services/jam/jam_host.dart';
import 'jam_gate_providers.dart';
import '../services/share/device_identity.dart';
import '../services/share/discovery.dart';
import '../services/backup/user_data.dart' show TrackRef;
import '../services/share/lan_client.dart';
import '../l10n/app_localizations.dart';
import '../services/share/offers.dart';
import '../services/share/playlist_parts.dart';
import '../services/share/received_playlist.dart';
import '../services/share/received_meta.dart';
import '../services/share/pairing.dart';
import '../services/share/pairing_client.dart';
import '../services/share/continue_leases.dart';
import '../services/share/continue_routes.dart';
import '../services/share/move_manifest.dart';
import '../services/share/move_routes.dart';
import '../services/share/sync_client.dart';
import '../core/app_info.dart';
import '../core/constants.dart' show kEnableYoutube;
import 'backup_providers.dart';
import 'podcast_providers.dart' show podcastsDirProvider;
import '../services/share/sync_routes.dart';
import '../services/share/playlist_sync.dart';
import '../services/share/settings_sync.dart';
import '../services/share/trusted_devices.dart';
import '../services/share/share_notifier.dart';
import '../core/paths.dart';
import '../services/online/media_publisher.dart';
import '../core/platform.dart';
import 'database_providers.dart';
import 'desktop_notifier_providers.dart';
import 'online_providers.dart' show afterReceive, creditsRepositoryProvider;
import 'library_providers.dart';
import 'settings_providers.dart';
import 'share_providers.dart';
import 'youtube_providers.dart';
import 'startup_providers.dart';

class ShareHubState {
  const ShareHubState({
    this.active = false,
    this.peers = const [],
    this.incoming = const [],
    this.outgoing = const [],
    this.error,
  });

  final bool active;
  final List<Peer> peers;
  final List<IncomingOffer> incoming;
  final List<OutgoingOffer> outgoing;
  final LanError? error;

  ShareHubState copyWith({
    bool? active,
    List<Peer>? peers,
    List<IncomingOffer>? incoming,
    List<OutgoingOffer>? outgoing,
    LanError? error,
    bool clearError = false,
  }) => ShareHubState(
    active: active ?? this.active,
    peers: peers ?? this.peers,
    incoming: incoming ?? this.incoming,
    outgoing: outgoing ?? this.outgoing,
    error: clearError ? null : (error ?? this.error),
  );
}

/// Where received files are written: Android 11+ refuses the public folder, so the work folder.
Future<Directory> receiveDir(String publicBase) async {
  final through = await publishesToMediaStore();
  final dir = Directory(p.join(through ? (await downloadWorkDir()).path : publicBase, 'Ricevuti'));
  // Once per session and folder (a leftover `.part` never completes); a failed sweep is not cached, the next receive retries.
  await (_staleReceive[dir.path] ??= dir.create(recursive: true).then(removeStalePartFiles)).onError<Object>((e, st) { _staleReceive.remove(dir.path); Error.throwWithStackTrace(e, st); });
  return dir;
}

final _staleReceive = <String, Future<void>>{};

/// Publishes a received file (a no-op below Android 11); a refused publish drops the work copy.
Future<String> publishReceived(T Function<T>(ProviderListenable<T>) read, String path) async {
  try {
    return await read(mediaPublisherProvider).publish(path);
  } on Object {
    try {
      await File(path).delete();
    } on FileSystemException catch (e, st) {
      AppLog.w('work copy not removed: $path', e, st);
    }
    rethrow;
  }
}

/// Owns the offer endpoint and the discovery beacon. It runs while someone
/// needs it (Share screen open, "receive from LAN" on) or an outgoing offer
/// is still open, so the sender can leave the screen.
class ShareHubNotifier extends Notifier<ShareHubState> {
  OfferService? _service;
  DeviceIdentity? _identity;
  PairingServer? _pairing;
  final _pairRequests = StreamController<PairRequest>.broadcast();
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
  StreamSubscription<void>? _changeSub;
  Timer? _sweep;
  int _users = 0;
  bool _starting = false;
  final _cancels = <String, CancelToken>{};
  late final _parts = PlaylistParts(accept: accept, decline: decline);
  final _newIncoming = StreamController<IncomingOffer>.broadcast();
  final _notified = <String>{}; // offers currently shown as notifications

  final _newJamRequests = StreamController<JamRequest>.broadcast();

  /// New pending offers (the shell turns them into a dialog).
  Stream<IncomingOffer> get newIncoming => _newIncoming.stream;

  /// Someone asked to pair: show the PIN and their fingerprint (see `acceptPairing`).
  Stream<PairRequest> get pairRequests => _pairRequests.stream;

  /// New Jam requests (dialog in the foreground, notification otherwise).
  Stream<JamRequest> get newJamRequests => _newJamRequests.stream;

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

  /// Name of the device fetching files from this one (172.2), null when none does; '' when it is unknown (the
  /// receiving text stays, but the node is kept up).
  String? _sharingWith;
  Timer? _leaseSweep;
  bool _revokingAll = false;

  /// Lease expiry has no event: look every minute while one is live.
  void _onLeaseGranted() {
    if (!ref.mounted) return;
    _leaseSweep ??= Timer.periodic(const Duration(minutes: 1), (_) => _onLeasesRevoked());
  }

  void _onLeaseServed(String id) {
    if (!ref.mounted || _sharingWith != null) return;
    final fp = leases.peerOf(id);
    final d = fp == null ? null : ref.read(trustedDevicesProvider).byFingerprint(fp);
    final peer = d == null ? null : _peerOf(d.id)?.name;
    _sharingWith = d?.name ?? peer ?? '';
    unawaited(_restoreService());
  }

  /// A lease was revoked or expired: with none left, the sharing notice goes and the hub may idle-stop.
  void _onLeasesRevoked() {
    if (_revokingAll || !ref.mounted || !leases.isEmpty) return;
    _leaseSweep?.cancel();
    _leaseSweep = null;
    if (_sharingWith != null) {
      _sharingWith = null;
      unawaited(_restoreService());
    }
    _maybeStop();
  }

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
      lookupAppLocalizations(Locale(ref.read(settingsProvider).language));

  @override
  ShareHubState build() {
    ref.onDispose(_teardown);
    final platform = ref.read(shareNotifierProvider);
    platform.onOfferAction = _onNotificationAction;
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
    platform.onAppResumed = _onResume;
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

  void _onNotificationAction(String offerId, bool accept) {
    final req = _jam?.requests[offerId];
    if (req != null) {
      _notified.remove(offerId);
      onJamAction?.call(req, accept);
      return;
    }
    final o = _service?.incoming[offerId];
    if (o == null || o.status != OfferStatus.pending) return;
    _notified.remove(offerId);
    accept ? this.accept(o) : decline(o);
  }

  void _onResume() {
    // Offers that arrived while in the background become a normal dialog.
    for (final id in _notified.toList()) {
      final o = _service?.incoming[id];
      _platform.clearOffer(id);
      if (o != null && o.status == OfferStatus.pending) _newIncoming.add(o);
      final r = _jam?.requests[id];
      if (r != null && r.status == JamRequestStatus.pending) {
        _newJamRequests.add(r);
      }
    }
    _notified.clear();
  }

  Future<void> _surfaceIncoming(IncomingOffer o) async {
    final l = _l10n;
    final title = o.trusted ? l.incomingTrustedTitle(o.fromName) : l.incomingTitle(o.fromName);
    final mb = (o.totalBytes / 1048576).toStringAsFixed(1);
    final body = o.items.isEmpty && o.streams.isNotEmpty
        ? l.incomingStreams(o.streams.length)
        : l.incomingBody(o.items.length, mb);
    // The computer (D-874): the dialog is queued below; a window not in front also gets a system notice.
    final desktop = ref.read(desktopNotifierProvider);
    if (desktop != null && SchedulerBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      desktop.show(title: title, body: body).ignore(); // never throws
    }
    if (await _platform.isForeground()) {
      _newIncoming.add(o);
      return;
    }
    _notified.add(o.offerId);
    _platform.showOffer(
      offerId: o.offerId,
      title: title,
      body: body,
      accept: l.accept,
      decline: l.decline,
    );
  }

  Future<void> _surfaceJamRequest(JamRequest r) async {
    if (await _platform.isForeground()) {
      _newJamRequests.add(r);
      return;
    }
    final l = _l10n;
    _notified.add(r.id);
    _platform.showOffer(
      offerId: r.id,
      title: l.jamIncomingTitle(r.fromName),
      body: l.jamIncomingBody,
      accept: l.accept,
      decline: l.decline,
    );
  }

  void _clearStaleNotifications() {
    final s = _service;
    if (s == null) return;
    for (final id in _notified.toList()) {
      final r = _jam?.requests[id];
      if (r != null) {
        if (r.status != JamRequestStatus.pending) {
          _notified.remove(id);
          _platform.clearOffer(id);
        }
        continue;
      }
      final o = s.incoming[id];
      if (o == null || o.status != OfferStatus.pending) {
        _notified.remove(id);
        _platform.clearOffer(id);
      }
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
              _surfaceIncoming(o);
            };
      final gate = ref.read(jamGateProvider);
      await gate.ready;
      final jam = JamHost(
        deviceId: service.deviceId,
        deviceName: service.deviceName,
        gate: gate,
      )
        ..onRequest = _surfaceJamRequest
        ..onAutoAccept = (r) => onJamAction?.call(r, true);
      // HTTPS needs the device identity; without it (it could not be made) the
      // hub runs plain HTTP as before (R59).
      DeviceIdentity? identity;
      try {
        identity = await DeviceIdentity.loadOrCreate(Directory(await appSupportDir()));
        if (identity.regenerated) {
          AppLog.w('device identity was remade: paired devices must pair again');
        }
      } on Object catch (e, st) {
        AppLog.w('no device identity: plain HTTP only', e, st);
      }
      ref.read(lanClientProvider).identity = identity;
      _identity = identity;
      final node = OfferNode(
        service,
        extraRoutes: {
          '/jam': jam.buildRouter().call,
          '/continue': buildContinueFileRouter(leases),
          '/move': moveServer.fileRouter,
        },
        identity: identity,
        secureRoutes: identity == null ? const {} : _secureRoutes(identity, service),
      );
      final port = await node.start();
      final discovery = LanDiscovery(
        deviceId: service.deviceId,
        deviceName: service.deviceName,
      );
      discovery.speakerJamName = _speakerJamName;
      discovery.speakerJamRid = _speakerJamRid;
      await discovery.start(port, tlsPort: node.tlsPort);
      if (!ref.mounted) {
        await discovery.dispose();
        await node.stop();
        service.dispose();
        jam.dispose();
        return;
      }
      _jam = jam;
      _service = service;
      _node = node;
      _discovery = discovery;
      _peerSub = discovery.peers.listen((_) => _publish());
      _changeSub = service.changes.listen((_) {
        _clearStaleNotifications();
        _publish();
        _maybeStop();
      });
      _sweep = Timer.periodic(const Duration(seconds: 5), (_) {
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
    return s.hasOpenOutgoing || _cancels.isNotEmpty || (_jam?.hosting ?? false) || _sharingWith != null || leases.hasPending; // a fresh lease nobody fetched from yet holds the hub up for kContinueFirstFetch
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
    _leaseSweep?.cancel();
    _leaseSweep = null;
    _sharingWith = null;
    _revokingAll = true; // the revoke callback must not start a second teardown
    try {
      leases.revokeAll();
    } finally {
      _revokingAll = false;
    }
    _sweep?.cancel();
    _sweep = null;
    await _peerSub?.cancel();
    await _changeSub?.cancel();
    _peerSub = _changeSub = null;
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

  /// The fingerprint saved for a paired device, null if [id] is not paired.
  String? _pinOf(String id) => ref.read(trustedDevicesProvider).byId(id)?.fingerprint;

  // ---- sending -------------------------------------------------------------

  /// Sends an offer (metadata only) to [peer]; the outcome says what travelled and what was dropped.
  /// With [playlistName] [tracks] are a playlist in order: it arrives as a playlist (D-760), shadow rows
  /// included (D-761), and over 500 tracks as several offers with the same key (D-762).
  Future<SendOutcome> sendOffer(Peer peer, List<Track> tracks, {String? playlistName}) async {
    await _ensureRunning();
    final service = _service;
    final node = _node;
    if (service == null || node == null || node.port == null) return SendOutcome.unreachable(tracks.length);
    final built = await buildShareEntriesCounted(ref, tracks, withShadow: playlistName != null);
    final entries = built.entries;
    var sent = 0, refused = 0;
    SendOutcome outcome(SendStatus s) => SendOutcome(
      s,
      total: tracks.length,
      sent: sent,
      missing: built.missing,
      unsupported: built.unsupported + refused,
      shadow: built.shadow,
    );
    if (entries.isEmpty) return outcome(SendStatus.nothingToSend);
    final parts = playlistName == null ? [entries] : splitParts(entries);
    // The receiver refuses a longer name (and then the offer would arrive as loose tracks).
    final name = playlistName != null && playlistName.length > 200 ? playlistName.substring(0, 200) : playlistName;
    final key = newToken();
    for (var i = 0; i < parts.length; i++) {
      final offer = service.createOutgoing(
        toId: peer.id,
        toName: peer.name,
        entries: parts[i],
        playlist: name == null ? null : (key: key, name: name, part: i + 1, parts: parts.length),
      );
      final payload = service.offerPayload(offer, node.port!, tlsPort: node.tlsPort);
      try {
        await ref
            .read(lanClientProvider)
            .sendOffer(
              peer.host,
              peer.port,
              payload,
              tlsPort: peer.tlsPort,
              pin: _pinOf(peer.id),
            );
        sent += parts[i].length;
      } on LanException catch (e) {
        // An older receiver answers 400 to a part of only unsaved rows (nothing it can read): the part is
        // unsupported there, the next ones may still go.
        if (e.error == LanError.failed && (payload['items'] as List).isEmpty && !payload.containsKey('streams')) {
          AppLog.w('send offer to ${peer.name}: part ${i + 1} refused (shadow rows only)', e);
          offer.status = OfferStatus.failed;
          refused += parts[i].length;
          service.notify();
          continue;
        }
        AppLog.w('send offer to ${peer.name} failed', e);
        offer.status = OfferStatus.failed;
        state = state.copyWith(error: e.error);
        service.notify();
        // The parts already out stay: the receiver gets them as a shorter playlist.
        break;
      }
    }
    _publish();
    return outcome(sent > 0 || refused > 0 ? SendStatus.sent : SendStatus.unreachable);
  }

  Future<void> cancelOutgoing(OutgoingOffer offer, Peer? peer) async {
    if (!offer.open) return;
    offer.status = OfferStatus.cancelled;
    _service?.notify();
    if (peer != null) {
      try {
        await ref
            .read(lanClientProvider)
            .offerAction(
              peer.host,
              peer.port,
              offer.offerId,
              'cancel',
              offer.token,
              tlsPort: peer.tlsPort,
              pin: _pinOf(peer.id),
            );
      } on LanException {
        // The receiver may be gone; the offer is closed on our side anyway.
      }
    }
  }

  // ---- receiving -----------------------------------------------------------

  Future<void> decline(IncomingOffer o) async {
    o.status = OfferStatus.declined;
    _parts.firstDone(o, ok: false);
    _service?.notify();
    try {
      await ref
          .read(lanClientProvider)
          .offerAction(o.fromHost, o.fromPort, o.offerId, 'decline', o.token,
              tlsPort: o.fromTlsPort, pin: _pinOf(o.fromId));
    } on LanException catch (e) {
      AppLog.w('decline not delivered: $e');
    }
  }

  Future<void> accept(IncomingOffer o) async {
    if (o.status != OfferStatus.pending) return;
    final client = ref.read(lanClientProvider);
    try {
      await client.offerAction(
        o.fromHost,
        o.fromPort,
        o.offerId,
        'accept',
        o.token,
        tlsPort: o.fromTlsPort,
        pin: _pinOf(o.fromId),
      );
    } on LanException catch (e) {
      AppLog.w('offer accept failed: $e');
      o.status = OfferStatus.failed;
      state = state.copyWith(error: e.error);
      _service?.notify();
      _parts.firstDone(o, ok: false);
      return;
    }
    o.status = OfferStatus.accepted;
    _parts.answered(o);
    _service?.notify();
    final cancel = _cancels[o.offerId] = CancelToken();
    final saved = <String>[];
    final savedItems = <String, OfferItem>{};
    var reached = false;
    var doneSent = false;
    try {
      // Only files need a folder: an offer of streams alone saves rows.
      final base = o.items.isEmpty
          ? null
          : await resolveDownloadFolder(
              ref.read(folderRepositoryProvider),
              location: ref.read(settingsProvider).downloadLocation,
            );
      if (base == null && o.items.isNotEmpty) {
        AppLog.w('offer: no destination folder');
        throw const LanException(LanError.failed);
      }
      // Android 11+: scoped storage refuses files straight in Music, so receive in the work folder and publish.
      final out = base == null ? Directory('') : await receiveDir(base.$1.path); // streams only: no folder (an empty path = the cwd)
      Object? failure;
      StackTrace? failureSt;
      try {
      for (final item in o.items) {
        if (cancel.isCancelled) break;
        await for (final e in client.downloadOfferItem(
          o.fromHost,
          o.fromPort,
          o.offerId,
          o.token,
          item,
          out,
          cancel: cancel,
        )) {
          if (e.path != null) {
            final path = await publishReceived(ref.read, e.path!);
            saved.add(path);
            savedItems[path] = item;
          } else if (e.fraction - o.fileProgress >= 0.02) {
            o.fileProgress = e.fraction; // throttled: each notify republishes the hub state
            _service?.notify();
          }
        }
        o.fileProgress = 0;
        o.received++;
        _service?.notify();
      }
      } on Object catch (e, st) {
        // Files already published still get their row and tags; the offer fails after that.
        failure = e;
        failureSt = st; o.fileProgress = 0;
      }
      if (saved.isNotEmpty && base != null) {
        await ref
            .read(libraryScannerProvider)
            .scanFiles(base.$2, saved)
            .drain<void>();
        for (final entry in savedItems.entries) {
          final item = entry.value;
          await applyReceivedPackage(
            ref.read(trackRepositoryProvider),
            ref.read(coverStoreProvider),
            entry.key,
            item.meta,
            credits: ref.read(creditsRepositoryProvider),
            fetchCover: item.hasCover
                ? () => client.downloadOfferCover(
                      o.fromHost, o.fromPort, o.offerId, o.token, item.id)
                : null,
          );
          final row =
              await ref.read(trackRepositoryProvider).byPath(entry.key);
          if (row != null) afterReceive(ref.read, row.id);
        }
      }
      final pl = o.playlist;
      var playlistOk = true;
      // Shadow rows live only in the playlist (D-761): they are not saved to the library.
      final saveable = [for (final s in o.streams) if (!s.shadow) s];
      if (saveable.isNotEmpty && !cancel.isCancelled) {
        final index = await ref.read(downloadIndexProvider.future);
        await saveReceivedStreams(
          ref.read(trackRepositoryProvider),
          saveable,
          hasFile: (r) => index.contains(r.id, source: r.source),
          credits: ref.read(creditsRepositoryProvider),
        );
      }
      // A failed offer writes no playlist: it would be missing songs.
      if (pl != null && !cancel.isCancelled && failure == null) {
        try {
          final id = await writeReceivedPlaylist(
            playlist: pl,
            items: o.items,
            streams: o.streams,
            pathOfItem: {for (final e in savedItems.entries) e.value.id: e.key},
            tracks: ref.read(trackRepositoryProvider),
            playlists: ref.read(playlistRepositoryProvider),
            resolver: await PlaylistSyncRepository(ref.read(databaseProvider)).resolver(),
            credits: ref.read(creditsRepositoryProvider),
            appendTo: _parts.playlistFor(o),
          );
          if (id != null) _parts.wrote(o, id);
        } on Object catch (e, st) {
          AppLog.w('received playlist not written', e, st);
          playlistOk = false; state = state.copyWith(error: LanError.failed); // songs arrived, playlist did not: not «done»
        }
      }
      if (failure != null) Error.throwWithStackTrace(failure, failureSt!);
      reached = !cancel.isCancelled;
      o.status = o.received == o.items.length && playlistOk ? OfferStatus.done : OfferStatus.failed;
      doneSent = true;
      try {
        await client.offerAction(
          o.fromHost,
          o.fromPort,
          o.offerId,
          'done',
          o.token,
          tlsPort: o.fromTlsPort,
          pin: _pinOf(o.fromId),
        );
      } on LanException {
        // Informational only.
      }
    } on LanException catch (e) {
      AppLog.w('offer download failed: $e');
      o.status = OfferStatus.failed;
      state = state.copyWith(error: e.error);
    } on Object catch (e, st) {
      // A disk or publish error must not leave the offer «accepted» forever.
      AppLog.w('offer download failed: $e', e, st);
      o.status = OfferStatus.failed;
      state = state.copyWith(error: LanError.failed);
      if (!doneSent) {
        try {
          await client.offerAction(o.fromHost, o.fromPort, o.offerId, 'done', o.token,
              tlsPort: o.fromTlsPort, pin: _pinOf(o.fromId));
        } on LanException {
          // Informational only.
        }
      }
    } finally {
      _cancels.remove(o.offerId);
      _parts.firstDone(o, ok: reached);
      _service?.notify();
    }
  }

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
  Map<String, Handler> _secureRoutes(DeviceIdentity identity, OfferService service) {
    final pairing = PairingServer(
      ownFingerprint: identity.fingerprint,
      ownId: service.deviceId,
      ownName: service.deviceName,
    )
      ..onRequest = _pairRequests.add
      ..onPaired = (r) => ref.read(trustedDevicesProvider.notifier).add(TrustedDevice(
            id: r.deviceId,
            name: r.name,
            fingerprint: r.fingerprint,
            pairedAt: DateTime.now().millisecondsSinceEpoch,
          ));
    _pairing = pairing;
    final sync = PlaylistSyncRepository(ref.read(databaseProvider));
    return {
      '/pair': pairing.buildRouter().call,
      '/sync': buildSyncRouter(
        export: sync.export,
        exportInventory: sync.inventory,
        exportFavorites: sync.favorites,
        exportStreams: sync.streams,
        exportTombstones: sync.tombstones,
        exportSettings: () async => syncedSettings(ref.read(settingsProvider)),
        // With the history off here nothing is sent: the listens of this device are not recorded, nor shared.
        exportPlays: () async => ref.read(settingsProvider).recordHistory ? sync.plays() : const [],
        exportTags: sync.tags,
        exportTexts: sync.texts,
        isTrusted: (fp) => ref.read(trustedDevicesProvider).byFingerprint(fp) != null,
        isMine: (fp) => ref.read(trustedDevicesProvider).byFingerprint(fp)?.mine ?? false,
        onWant: _offerWanted,
      ).call,
      '/continue': buildContinueRouter(
        isMine: (fp) => ref.read(trustedDevicesProvider).byFingerprint(fp)?.mine ?? false,
        jamActive: () => continueHost?.jamActive ?? false,
        snapshot: ({leaseFor}) async => continueHost?.currentSnapshot(leaseFor: leaseFor),
        now: () async => continueHost?.nowPlaying(),
        onTake: (s, fp, host) => _host.acceptTake(s, fp, host),
        onRelease: (fp) => _host.handleRelease(fp),
      ),
      '/move': moveServer.secureRouter,
    };
  }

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

  /// Files this device lets an arrival fetch over the LAN (`/continue/<lease>/file/<n>`).
  late final leases = ContinueLeases()
    ..onServed = _onLeaseServed
    ..onGranted = _onLeaseGranted
    ..onRevoked = _onLeasesRevoked;

  ContinueHost get _host => continueHost ?? (throw const ContinueException(ContinueFailure.busy));

  /// The person here accepted (or refused) a pairing whose PIN was proven.
  bool acceptPairing(PairRequest r) => _pairing?.accept(r.id) ?? false;

  void rejectPairing(PairRequest r) => _pairing?.reject(r.id);

  /// Our own fingerprint, for the pairing screens.
  String? get ownFingerprint => _identity?.fingerprint;

  Peer? _peerOf(String deviceId) {
    for (final p in state.peers) {
      if (p.id == deviceId) return p;
    }
    return null;
  }

  /// Pairs with [peer] (PIN typed here, shown there). Saves it as trusted.
  Future<PairedPeer> pairWith(
    Peer peer,
    Future<String?> Function(String peerFingerprint, int? attemptsLeft) askPin,
  ) async {
    await _ensureRunning();
    final identity = _identity, tls = peer.tlsPort, service = _service;
    if (identity == null || tls == null || service == null) throw const PairingException(PairingError.failed);
    final paired = await PairingClient(ref.read(lanClientProvider), identity).pair(
      peer.host,
      tls,
      ownId: service.deviceId,
      ownName: service.deviceName,
      askPin: askPin,
    );
    ref.read(trustedDevicesProvider.notifier).add(TrustedDevice(
          id: paired.id,
          name: paired.name,
          fingerprint: paired.fingerprint,
          pairedAt: DateTime.now().millisecondsSinceEpoch,
        ));
    return paired;
  }

  /// Reads the playlists of the trusted [device] and plans what a sync does.
  Future<SyncPlan> planPlaylistSync(TrustedDevice device) async {
    await _ensureRunning();
    final peer = _peerOf(device.id);
    if (peer?.tlsPort == null) throw const SyncException(SyncError.unreachable);
    final repo = PlaylistSyncRepository(ref.read(databaseProvider));
    final client = SyncClient(ref.read(lanClientProvider));
    final remote = await client.playlists(peer!.host, peer.tlsPort!, pin: device.fingerprint);
    final resolver = await repo.resolver(caseInsensitive: Platform.isWindows);
    final side = await client.collections(
      peer.host,
      peer.tlsPort!,
      pin: device.fingerprint,
      mine: device.mine,
      keepTexts: (page) => repo.newTexts(page, resolver),
    );
    final inventory = device.mine ? await _fetchInventory(client, device, peer) : null;
    final settings = ref.read(settingsProvider);
    final index = await ref.read(downloadIndexProvider.future);
    final plan = await repo.plan(
      remote,
      side,
      resolver: resolver,
      settings: syncedSettings(settings),
      mine: device.mine,
      history: settings.recordHistory,
      hasFile: (k) => index.pathForKey(k) != null,
    );
    // Saved only when the user applies this plan: «Annulla» leaves the old copy.
    if (inventory != null) _pendingInventory = (plan: plan, device: device, refs: inventory);
    return plan;
  }

  ({SyncPlan plan, TrustedDevice device, List<TrackRef> refs})? _pendingInventory;

  /// What [device] holds, for the rules «non presente su…» (D-796); null on a failure.
  Future<List<TrackRef>?> _fetchInventory(SyncClient client, TrustedDevice device, Peer peer) async {
    try {
      return await client.inventory(peer.host, peer.tlsPort!, pin: device.fingerprint);
    } on Object catch (e, st) {
      AppLog.w('sync: the inventory of ${device.name} was not read', e, st);
      return null;
    }
  }

  Future<void> _saveInventory(({SyncPlan plan, TrustedDevice device, List<TrackRef> refs}) p) async {
    try {
      // A revoke (or un-mark) since the fetch must not be undone by this late save.
      if (ref.read(trustedDevicesProvider).byId(p.device.id)?.mine != true) return;
      final resolver = await PlaylistSyncRepository(ref.read(databaseProvider)).resolver(caseInsensitive: Platform.isWindows);
      await ref.read(deviceInventoryRepositoryProvider).replace(p.device.id, p.device.name, p.refs, resolver);
    } on Object catch (e, st) {
      AppLog.w('sync: the inventory of ${p.device.name} was not saved', e, st);
    }
  }

  /// Writes the playlists of [plan]; its collections only when [collections] (the user confirmed them). Returns
  /// how many playlists were written.
  Future<int> applyPlaylistSync(
    SyncPlan plan, {
    bool collections = false,
  }) async {
    final index = await ref.read(downloadIndexProvider.future);
    final repo = PlaylistSyncRepository(ref.read(databaseProvider));
    final written = await repo.apply(
      plan,
      applyCollections: collections,
      hasFile: (k) => index.pathForKey(k) != null,
      resolver: collections ? await repo.resolver(caseInsensitive: Platform.isWindows) : null,
    );
    final pending = _pendingInventory;
    if (pending != null && identical(pending.plan, plan)) {
      _pendingInventory = null;
      await _saveInventory(pending);
    }
    return written;
  }

  /// Applies the settings of [plan] whose keys the user picked ([keys]): they have no date, so none is applied by itself.
  void applySettingsSync(SyncPlan plan, Set<String> keys) => ref
      .read(settingsProvider.notifier)
      .update((s) => applySettings(s, [for (final c in plan.collections.settings) if (keys.contains(c.key)) c]));

  /// «Chiedi i brani mancanti»: the other device offers us the tracks of [plan]
  /// that it has. Returns how many it found.
  Future<int> askMissingTracks(TrustedDevice device, SyncPlan plan) async {
    final peer = _peerOf(device.id);
    final node = _node;
    if (peer?.tlsPort == null || node?.port == null) throw const SyncException(SyncError.unreachable);
    final refs = plan.missing.take(kMaxWantedTracks).toList();
    if (refs.isEmpty) return 0;
    return SyncClient(ref.read(lanClientProvider)).want(
      peer!.host,
      peer.tlsPort!,
      refs,
      pin: device.fingerprint,
      port: node!.port!,
      tlsPortHere: node.tlsPort,
    );
  }

  /// A trusted device asked for these tracks: find them here and offer them back.
  Future<int> _offerWanted(String host, String fingerprint, TrackRequest request) async {
    final device = ref.read(trustedDevicesProvider).byFingerprint(fingerprint);
    if (device == null) return 0;
    final resolver = await PlaylistSyncRepository(ref.read(databaseProvider)).resolver();
    final ids = <int>{
      for (final t in request.refs) ?resolver.resolve(t),
    }.toList();
    if (ids.isEmpty) return 0;
    final tracks = await ref.read(trackRepositoryProvider).getByIds(ids);
    final to = Peer(
      id: device.id,
      name: device.name,
      host: host,
      port: request.port,
      tlsPort: request.tlsPort,
      platform: 'other',
    );
    return (await sendOffer(to, tracks)).sent;
  }
}

enum SendStatus { sent, nothingToSend, unreachable }

/// Result of [ShareHubNotifier.sendOffer]: [sent] tracks travelled out of [total]; the rest were dropped by reason.
class SendOutcome {
  const SendOutcome(this.status, {required this.total, this.sent = 0, this.missing = 0, this.unsupported = 0, this.shadow = 0});
  const SendOutcome.unreachable(int total) : this(SendStatus.unreachable, total: total);

  final SendStatus status;
  final int total, sent, missing, unsupported, shadow;

  /// Everything went (no dropped track).
  bool get complete => status == SendStatus.sent && sent == total;

  /// The ready-to-show message for a sheet or tab; a single shared drop reason is named.
  String message(AppLocalizations l, String peerName) {
    switch (status) {
      case SendStatus.unreachable:
        return l.shareErrUnreachable;
      case SendStatus.nothingToSend:
        return l.offerNothingToSend;
      case SendStatus.sent:
        if (complete) return l.offerSent(peerName);
        final n = total - sent;
        // One shared reason names it; mixed reasons say only how many could not go.
        if (n == missing) return l.offerPartialMissing(sent, total, peerName, n);
        if (n == unsupported) return l.offerPartialUnsupported(sent, total, peerName, n);
        if (n == shadow) return l.offerPartialShadow(sent, total, peerName, n);
        return l.offerPartialMixed(sent, total, peerName, n);
    }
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
