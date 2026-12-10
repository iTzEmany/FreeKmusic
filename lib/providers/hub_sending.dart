import '../core/app_log.dart';
import '../data/db/app_database.dart' show Track;
import '../services/share/discovery.dart';
import '../services/share/lan_client.dart';
import '../services/share/lan_server.dart' show ShareEntry;
import '../services/share/offer_node.dart';
import '../services/share/offers.dart';
import 'send_outcome.dart';

/// Sending: an offer to a device (metadata only, the receiver fetches the files), and cancelling it. Port style:
/// the owner passes functions, never the notifier.
class HubSending {
  HubSending({
    required this.ensureRunning,
    required this.service,
    required this.node,
    required this.lan,
    required this.pinOf,
    required this.entries,
    required this.publish,
    required this.failed,
  });

  final Future<void> Function() ensureRunning;
  final OfferService? Function() service;
  final OfferNode? Function() node;

  /// The LAN client, read at each call (it gets its identity when the hub starts).
  final LanClient Function() lan;
  final String? Function(String id) pinOf;

  /// What of [tracks] can travel (with the shadow rows of a playlist when asked).
  final Future<({List<ShareEntry> entries, int missing, int unsupported, int shadow})> Function(List<Track> tracks, bool withShadow) entries;

  /// The offers changed: the hub publishes its state.
  final void Function() publish;

  /// An error the person should see.
  final void Function(LanError e) failed;

  /// Sends an offer (metadata only) to [peer]; the outcome says what travelled and what was dropped.
  /// With [playlistName] [tracks] are a playlist in order: it arrives as a playlist (D-760), shadow rows
  /// included (D-761), and over 500 tracks as several offers with the same key (D-762).
  Future<SendOutcome> sendOffer(Peer peer, List<Track> tracks, {String? playlistName}) async {
    await ensureRunning();
    final service = this.service();
    final node = this.node();
    if (service == null || node == null || node.port == null) return SendOutcome.unreachable(tracks.length);
    final built = await entries(tracks, playlistName != null);
    final shared = built.entries;
    var sent = 0, refused = 0;
    SendOutcome outcome(SendStatus s) => SendOutcome(
      s,
      total: tracks.length,
      sent: sent,
      missing: built.missing,
      unsupported: built.unsupported + refused,
      shadow: built.shadow,
    );
    if (shared.isEmpty) return outcome(SendStatus.nothingToSend);
    final parts = playlistName == null ? [shared] : splitParts(shared);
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
        await lan()
            .sendOffer(
              peer.host,
              peer.port,
              payload,
              tlsPort: peer.tlsPort,
              pin: pinOf(peer.id),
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
        failed(e.error);
        service.notify();
        // The parts already out stay: the receiver gets them as a shorter playlist.
        break;
      }
    }
    publish();
    return outcome(sent > 0 || refused > 0 ? SendStatus.sent : SendStatus.unreachable);
  }

  Future<void> cancelOutgoing(OutgoingOffer offer, Peer? peer) async {
    if (!offer.open) return;
    offer.status = OfferStatus.cancelled;
    service()?.notify();
    if (peer != null) {
      try {
        await lan()
            .offerAction(
              peer.host,
              peer.port,
              offer.offerId,
              'cancel',
              offer.token,
              tlsPort: peer.tlsPort,
              pin: pinOf(peer.id),
            );
      } on LanException {
        // The receiver may be gone; the offer is closed on our side anyway.
      }
    }
  }
}
