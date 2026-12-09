import 'dart:async';

import '../services/jam/jam_host.dart';
import '../services/jam/jam_models.dart';
import '../services/jam/speaker_jam.dart';
import 'jam_ui_models.dart';

/// The speaker's side of the Jam (D-218): a host Jam that waits for its first guest or plays on
/// another device, and the controller as [SpeakerJam] sees it ([SpeakerJamPort]).
class JamSpeaker implements SpeakerJamPort {
  JamSpeaker(this._state, this._setState, this._host, this._announce, this._ownId, this._deviceName, this._send, this._teardown,
      this._end, this._open, this._closeSilently);

  final JamUiState Function() _state;
  final void Function(JamUiState) _setState;
  final JamHost? Function() _host;
  /// Sets the name the LAN announces for the speaker's Jam (null: none).
  final void Function(String?) _announce;
  final String Function() _ownId;
  final String Function() _deviceName;
  final Future<JamError?> Function(JamCommand) _send;
  final Future<void> Function() _teardown;
  final Future<void> Function() _end;
  // The controller's own (overridable) methods: the port goes through them.
  final Future<bool> Function() _open;
  final Future<void> Function() _closeSilently;

  /// The speaker's Jam waits for its first guest: only the announcement is up and the
  /// player, the UI and the service are untouched (R-111).
  var pending = false;
  var _closing = false;

  /// A request is being accepted: the host Jam is on its way.
  var starting = false;

  /// «Continua sul telefono» was chosen: this Jam stays on the phone (D-263).
  var phoneOnly = false;

  // Never closed: a rebuild of the provider reuses this instance and its subscribers.
  final _changes = StreamController<void>.broadcast();

  /// Tells [SpeakerJam] (and the bridge) that something it reads changed.
  void notify() => _changes.add(null);

  /// Joining another Jam: the waiting speaker Jam is given up.
  void giveUpWait() {
    if (!pending) return;
    pending = false;
    _announce(null);
    notify();
  }

  /// A running host Jam becomes the speaker's (D-218). From idle the Jam only waits
  /// ("in attesa") until a request is accepted; a guest does nothing.
  /// False only when the hub has no Jam yet, so the caller can retry once it has.
  Future<bool> openSpeakerJam() async {
    final host = _host();
    if (host == null) return false;
    final state = _state();
    if (state.role == JamRole.guest || pending) return true;
    if (phoneOnly) return true; // «Continua sul telefono»: this Jam stays on the phone (D-263)
    if (state.active) {
      host.makeSpeaker();
    } else if (state.phase != JamPhase.idle || starting) {
      return true;
    } else {
      pending = true;
      notify();
    }
    _announce(_deviceName());
    return true;
  }

  /// The host stops waiting for the speaker and plays on the phone; the speaker coming
  /// back later does not turn this Jam into the speaker's again.
  Future<JamError?> continueOnPhone() async {
    final was = phoneOnly;
    phoneOnly = true; // before the send: the state change must already find it set
    final e = await _send(const JamCommand.continueOnPhone());
    if (e != null) {
      phoneOnly = was;
    } else {
      _announce(null); // the LAN announcement of the speaker's Jam stops
    }
    return e;
  }

  /// Closes the speaker's Jam with nobody in it, without any message (R-115, D-211).
  Future<void> closeSpeakerJamSilently() async {
    if (pending) {
      pending = false;
      _announce(null);
      notify();
      return;
    }
    final state = _state();
    if (_closing || !state.isHost || state.jam?.speaker != true) return;
    if (_host()?.memberIds.isNotEmpty ?? true) return;
    _closing = true;
    try {
      await _teardown();
      _setState(const JamUiState());
    } finally {
      _closing = false;
    }
  }

  @override
  SpeakerJamView get view {
    final state = _state();
    final j = state.jam;
    if (pending && state.phase == JamPhase.idle) {
      return const SpeakerJamView(role: SpeakerRole.host, speaker: true, iAmOutput: true);
    }
    final role = switch (state.phase) {
      JamPhase.idle => SpeakerRole.none,
      JamPhase.active => state.isHost ? SpeakerRole.host : SpeakerRole.guest,
      _ => SpeakerRole.busy,
    };
    return SpeakerJamView(
      role: role,
      speaker: j?.speaker ?? false,
      awaySince: j?.speakerAwaySince,
      guests: j == null ? 0 : j.participants.where((p) => p.id != j.hostDeviceId).length,
      iAmOutput: j != null && j.outputs.length == 1 && j.outputs.first == _ownId(),
    );
  }

  @override
  Stream<void> get changes => _changes.stream;
  @override
  Future<bool> open() => _open();
  @override
  Future<void> closeSilently() => _closeSilently();
  @override
  Future<void> send(JamCommand cmd) async {
    final e = await _send(cmd);
    if (e != null) throw StateError('jam $e'); // so SpeakerJam retries
  }

  @override
  Future<void> end() => _end();
}
