import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/jam/jam_guest_link.dart';
import '../services/jam/jam_models.dart';
import '../services/jam/jam_state.dart';
import 'jam_ui_models.dart';

/// What the session's host can do: the commands newer than some hosts.
mixin JamCaps on Notifier<JamUiState> {
  Future<JamError?> send(JamCommand cmd);
  int jamNowMs();

  /// The link to the host (null when this device hosts).
  JamGuestLink? get guestLink;

  /// «Previous» as in the player (D-160): restart, or the item before. The host
  /// decides (R-95); a host from before `previous` answers `invalid` and we fall
  /// back to the rule on our own state.
  Future<JamError?> previous() async {
    final s = state.jam;
    if (s == null) return JamError.ended;
    final e = await send(const JamCommand.previous());
    return e == JamError.invalid ? send(jamPreviousCommand(s, jamNowMs())) : e;
  }

  /// Shuffle or repeat. `gone`: the host turned out not to know it (true once).
  Future<({JamError? error, bool gone})> sendMode(JamCommand cmd) async {
    final error = await send(cmd);
    if (!await _hostIsOld(error)) return (error: error, gone: false);
    final gone = state.active && !state.unsupported.contains(cmd.type);
    if (gone) state = state.copyWith(unsupported: {...state.unsupported, cmd.type});
    return (error: null, gone: gone);
  }

  /// An old host answers `invalid` on the LAN and nothing remotely (`notFound`
  /// after the wait). A dropped link or an ended session look alike, so it must
  /// also still answer a time probe.
  Future<bool> _hostIsOld(JamError? e) async {
    if (e != JamError.invalid && !(state.remote && e == JamError.notFound)) return false;
    return await guestLink?.probeHostTime(() => DateTime.now().millisecondsSinceEpoch) != null;
  }
}
