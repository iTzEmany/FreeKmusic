import 'package:flutter/foundation.dart' show listEquals;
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
    final before = state.jam;
    final sent = send(cmd);
    // Remotely the probe leaves right behind the command: same link, same moment.
    final probe = state.remote ? _probe() : null;
    final error = await sent;
    // An old host answers `invalid` on the LAN and nothing remotely (`notFound` after the
    // wait). A dropped link or an ended session look alike, so it must also answer a time probe.
    if (error != JamError.invalid && !(state.remote && error == JamError.notFound)) return (error: error, gone: false);
    if (await (probe ?? _probe()) == null) return (error: error, gone: false);
    if (_worked(cmd, before)) return (error: null, gone: false); // only the answer was lost
    final gone = state.active && !state.unsupported.contains(cmd.type);
    if (gone) state = state.copyWith(unsupported: {...state.unsupported, cmd.type});
    return (error: null, gone: gone);
  }

  Future<Object?> _probe() async => await guestLink?.probeHostTime(() => DateTime.now().millisecondsSinceEpoch);

  /// The state shows the command took effect: an old host never sets `rep` nor shuffles.
  bool _worked(JamCommand cmd, JamState? before) {
    final now = state.jam;
    if (before == null || now == null) return false;
    if (cmd.type == JamCommandType.repeat) return now.rep != JamRepeat.off || before.rep != JamRepeat.off;
    final was = {for (final i in before.items) i.id};
    final kept = {for (final i in now.items) i.id};
    return !listEquals(
      [for (final i in before.items) if (kept.contains(i.id)) i.id],
      [for (final i in now.items) if (was.contains(i.id)) i.id],
    );
  }
}
