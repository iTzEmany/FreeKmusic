import '../services/share/discovery.dart';
import '../services/share/lan_client.dart';
import '../services/share/offers.dart';

/// What the Share screens show of the hub.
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
