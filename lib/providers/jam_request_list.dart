import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/jam/jam_host.dart';
import 'jam_gate_providers.dart';
import 'jam_providers.dart';
import 'share_hub.dart';

export 'jam_requests_open.dart';

/// The join requests to show ([JamHost.pending] order) and how many still wait.
typedef JamRequestList = ({List<JamRequest> requests, int waiting});

/// Follows [JamHost.changes], no timer of its own; the answers go through the
/// Jam controller and the gate.
class JamRequestListNotifier extends Notifier<JamRequestList> {
  @override
  JamRequestList build() {
    // The hub gets its Jam when it starts.
    ref.watch(shareHubProvider.select((s) => s.active));
    final host = ref.read(shareHubProvider.notifier).jamHost;
    if (host != null) {
      final sub = host.changes.listen((_) => state = _read(host));
      ref.onDispose(sub.cancel);
    }
    return _read(host);
  }

  static JamRequestList _read(JamHost? host) {
    final requests = host?.pending ?? const <JamRequest>[];
    return (
      requests: requests,
      waiting: requests.where((r) => r.status == JamRequestStatus.pending).length,
    );
  }

  Future<void> accept(JamRequest r) => ref.read(jamProvider.notifier).acceptRequest(r);

  /// «Accetta sempre»: only a proven friend can be remembered.
  Future<void> acceptAlways(JamRequest r) {
    if (r.friend) ref.read(jamGateProvider).alwaysAccept(r.fromId, r.fromName);
    return accept(r);
  }

  void decline(JamRequest r) => ref.read(jamProvider.notifier).decline(r);

  /// [r] may have been replaced while the menu was open: whatever that person has waiting goes.
  void _declineAllFrom(JamRequest r) {
    final now = ref.read(shareHubProvider.notifier).jamHost?.pending ?? const <JamRequest>[];
    for (final q in {r, ...now.where((q) => q.fromId == r.fromId)}) {
      decline(q);
    }
  }

  /// [duration] null: until the end of the Jam. The request is declined too.
  void suspend(JamRequest r, Duration? duration) {
    ref.read(jamGateProvider).suspend(r.fromId, r.fromName, duration);
    _declineAllFrom(r);
  }

  void block(JamRequest r) {
    ref.read(jamGateProvider).block(r.fromId, r.fromName);
    _declineAllFrom(r);
  }
}

final jamRequestListProvider =
    NotifierProvider<JamRequestListNotifier, JamRequestList>(JamRequestListNotifier.new);
