import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../data/db/app_database.dart';
import '../services/jam/jam_guest.dart';
import '../services/jam/jam_guest_link.dart';
import '../services/jam/jam_host.dart';
import '../services/jam/jam_models.dart';
import '../services/jam/remote/jam_invite.dart';
import '../services/jam/remote/jam_protocol.dart';
import '../services/jam/remote/remote_jam_guest.dart' show RemoteJamGuest;
import '../services/share/discovery.dart';
import 'database_providers.dart' show trackRepositoryProvider;
import 'jam_hold.dart' show jamSettledProvider;
import 'jam_broker_providers.dart' show jamCryptoProvider, remoteJamGuestFactoryProvider;
import 'jam_helpers.dart' show jamSeedTracks;
import 'jam_speaker.dart';
import 'player_streams.dart' show audioHandlerProvider;
import 'jam_ui_models.dart';

/// How a guest asks to enter a Jam, over the LAN or through the bridge: the request budget
/// (the host lets 2 per minute through), the join and what follows an answer.
class JamRequests {
  JamRequests(
    this.speaker,
    this._ref,
    this._getState,
    this._setState,
    this._getHost,
    this._getPort,
    this._deviceName,
    this._ownIdOf,
    this._now,
    this._guestFactory,
    this._getGuest,
    this._setGuest,
    this._startAsHost,
    this._hold,
    this._release,
    this._attach,
  );

  /// The waiting speaker Jam is given up when a request starts.
  final JamSpeaker speaker;
  final Ref Function() _ref;
  final JamUiState Function() _getState;
  final void Function(JamUiState) _setState;
  final JamHost? Function() _getHost;
  final int? Function() _getPort;
  final String Function() _deviceName;
  final String Function() _ownIdOf;
  final DateTime Function() _now;
  final JamGuest Function(JamHost) _guestFactory;
  final JamGuestLink? Function() _getGuest;
  final void Function(JamGuestLink?) _setGuest;
  final Future<void> Function({bool remote}) _hold;
  final Future<void> Function() _release;
  final Future<void> Function(JamGuestLink) _attach;
  final Future<void> Function(JamState, List<Track>, {bool speaker}) _startAsHost;

  JamUiState get state => _getState();
  set state(JamUiState s) => _setState(s);
  JamHost? get _host => _getHost();
  String get _ownId => _ownIdOf();
  Ref get ref => _ref();
  JamGuestLink? get _guest => _getGuest();
  set _guest(JamGuestLink? g) => _setGuest(g);

  /// When our requests left, per peer id (the host lets 2 per minute through).
  final _recentRequests = <String, List<DateTime>>{};

  /// The last request, to send again, and when the one now waiting left.
  Future<void> Function()? retry;
  DateTime? sentAt;

  /// Asks [peer] to start a Jam with this device (this device is the guest).
  Future<void> request(Peer peer) async {
    if (state.phase == JamPhase.requesting || state.active) return;
    retry = () => request(peer);
    // Third request within a minute: do not send it (the host would mute us anyway).
    final sentAt = _now();
    final recent = _recentFor(peer.id, sentAt);
    if (recent.length >= 2) {
      // The Jam screen reads this outcome when it opens (see JamScreen.initState).
      state = JamUiState.refused(JamJoinOutcome.tooSoon, peerName: peer.name, peerId: peer.id);
      return;
    }
    speaker.giveUpWait();
    this.sentAt = sentAt;
    state = JamUiState.requesting(peerName: peer.name, peerId: peer.id);
    await _hold();
    final host = _host, port = _getPort();
    if (host == null || port == null) {
      await _release();
      state = state.copyWith(
        phase: JamPhase.idle,
        outcome: JamJoinOutcome.unreachable,
      );
      return;
    }
    final guest = _guestFactory(host);
    _guest = guest;
    final outcome = await guest.join(
      host: peer.host,
      port: peer.port,
      ownDeviceId: _ownId,
      ownName: _deviceName(),
      ownPort: port,
    );
    await _joined(guest, outcome, recent, sentAt);
  }

  Future<void> _joined(JamGuestLink guest, JamJoinOutcome outcome, List<DateTime> recent, DateTime sentAt) async {
    // An unreachable device never saw the request: it does not count.
    if (outcome != JamJoinOutcome.unreachable) recent.add(sentAt);
    if (outcome != JamJoinOutcome.accepted) {
      _guest = null;
      await guest.dispose();
      await _release();
      state = state.copyWith(phase: JamPhase.idle, outcome: outcome, remote: false, searching: false);
      return;
    }
    await _attach(guest);
  }

  /// Asks to enter the remote Jam of [invite] (QR or code); null is a malformed
  /// code (no network). The counter is shared by all remote requests (R-147).
  Future<void> requestRemote(JamInvite? invite) async {
    if (state.phase == JamPhase.requesting || state.active) return;
    if (invite == null) {
      state = const JamUiState.refused(JamJoinOutcome.codeInvalid);
      return;
    }
    retry = () => requestRemote(invite);
    final sentAt = _now();
    final recent = _recentFor(_remoteKey, sentAt);
    if (recent.length >= 2) {
      state = const JamUiState.refused(JamJoinOutcome.tooSoon);
      return;
    }
    speaker.giveUpWait();
    this.sentAt = sentAt;
    state = const JamUiState.requesting(remote: true, searching: true);
    _remoteCancelled = false;
    RemoteJamGuest? guest;
    final JamJoinOutcome outcome;
    try {
      await _hold(remote: true);
      final protocol = JamProtocol(await ref.read(jamCryptoProvider.future));
      if (_remoteCancelled) {
        await _release();
        state = state.copyWith(phase: JamPhase.idle, remote: false, searching: false);
        return;
      }
      guest = ref.read(remoteJamGuestFactoryProvider)(protocol);
      _guest = guest;
      guest.onSent = () {
        if (state.phase != JamPhase.requesting) return;
        this.sentAt = _now();
        state = state.copyWith(searching: false);
      };
      outcome = await guest.join(invite, ownDeviceId: _ownId, ownName: _deviceName());
    } on Object catch (e, st) {
      AppLog.w('jam: remote request failed', e, st);
      _guest = null;
      await guest?.dispose();
      await _release();
      state = state.copyWith(phase: JamPhase.idle, outcome: JamJoinOutcome.unreachable, remote: false, searching: false);
      return;
    }
    await _joined(guest, outcome, recent, sentAt);
  }

  var _remoteCancelled = false;

  static const _remoteKey = '#remote';

  /// The user gave up a request still waiting.
  void cancel() {
    _remoteCancelled = true; // a request still loading its crypto
    _guest?.cancelJoin();
  }

  /// Requests sent to [key] in the last minute, older ones dropped.
  List<DateTime> _recentFor(String key, DateTime at) {
    final cutoff = at.subtract(const Duration(minutes: 1));
    return _recentRequests[key] = [
      for (final t in _recentRequests[key] ?? const <DateTime>[])
        if (t.isAfter(cutoff)) t,
    ];
  }

  /// The user accepted [req]: the host admits it directly; a guest forwards
  /// the invitation to the host.
  Future<void> acceptRequest(JamRequest req) async {
    final host = _host;
    if (host == null) return;
    host.expire();
    if (req.status != JamRequestStatus.pending) return; // answered or expired meanwhile
    if (state.active) {
      if (state.role == JamRole.host) {
        host.accept(req.id);
      } else if (await (_guest?.invite(req) ?? Future.value(false))) {
        host.forwarded(req);
      } else {
        host.decline(req.id);
      }
      return;
    }
    if (speaker.starting) return;
    speaker.starting = true;
    try {
      await _acceptFirst(host, req);
    } finally {
      speaker.starting = false;
      speaker.notify(); // the bridge re-evaluates (it may stay on)
      if (!state.active) await ref.read(jamSettledProvider)?.call();
    }
  }

  Future<void> _acceptFirst(JamHost host, JamRequest req) async {
    var s = host.accept(req.id);
    if (s == null) return;
    final asSpeaker = speaker.pending;
    speaker.pending = false;
    if (asSpeaker) {
      host.makeSpeaker();
      s = host.state ?? s;
    }
    state = state.copyWith(peerName: req.fromName, peerId: req.fromId);
    // Read before the Jam pauses the local player: what was queued here
    // becomes the Jam's starting queue.
    final seed = await jamSeedTracks(
      ref.read(audioHandlerProvider),
      ref.read(trackRepositoryProvider),
    );
    await _startAsHost(s, seed, speaker: asSpeaker);
  }
}
