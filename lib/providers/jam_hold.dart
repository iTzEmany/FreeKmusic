import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Told when a Jam lets go of the app, before its Android service stops (D-1150). Set by main.
final jamReleasedProvider = Provider<Future<void> Function()?>((ref) => null);

/// Told when an accept ends without a Jam: nothing may be left to wait for (D-1150). Set by main.
final jamSettledProvider = Provider<Future<void> Function()?>((ref) => null);

/// The hub's Jam endpoint held open for a Jam, an invitation or a request: LAN, or remote
/// (the bridge). One hold at a time; [hold] may turn a LAN hold into a remote one.
class JamHold {
  JamHold(this._holdJam, this._releaseJam, this._mounted, this._released);

  final Future<void> Function() _released;

  final Future<void> Function({bool remote}) _holdJam;
  final Future<void> Function({bool remote}) _releaseJam;

  /// False once the provider is disposed: the hub is not touched then.
  final bool Function() _mounted;

  var _held = false;
  var _heldRemote = false;

  Future<void> hold({bool remote = false}) async {
    if (_held && remote && !_heldRemote) {
      // Held as a LAN Jam, now remote: take the remote hold first, no gap.
      await _holdJam(remote: true);
      _heldRemote = true;
      await _releaseJam();
      return;
    }
    if (_held) return;
    _held = true;
    _heldRemote = remote;
    await _holdJam(remote: remote);
  }

  Future<void> release() async {
    final held = _held, remote = _heldRemote;
    _held = false; // before awaiting: a hold() during the park takes its own
    if (_mounted()) await _released();
    if (held && _mounted()) await _releaseJam(remote: remote);
  }
}
