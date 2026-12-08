import 'dart:async';

import '../services/share/device_identity.dart';
import '../services/share/discovery.dart';
import '../services/share/lan_client.dart';
import '../services/share/offers.dart';
import '../services/share/pairing.dart';
import '../services/share/pairing_client.dart';
import '../services/share/trusted_devices.dart';

/// Pairing of this device with others: the server side (PIN asked here), the client side (PIN typed here), and the
/// fingerprint saved for a paired device. Port style: the owner passes functions, never the notifier.
class HubPairing {
  HubPairing({
    required this.trusted,
    required this.addTrusted,
    required this.lan,
    required this.ensureRunning,
    required this.identity,
    required this.service,
  });

  final TrustedDevices Function() trusted;
  final void Function(TrustedDevice device) addTrusted;
  final LanClient Function() lan;
  final Future<void> Function() ensureRunning;
  final DeviceIdentity? Function() identity;
  final OfferService? Function() service;

  final _requests = StreamController<PairRequest>.broadcast();
  PairingServer? _server;

  /// Someone asked to pair: show the PIN and their fingerprint (see [accept]).
  Stream<PairRequest> get requests => _requests.stream;

  /// The fingerprint saved for a paired device, null if [id] is not paired.
  String? pinOf(String id) => trusted().byId(id)?.fingerprint;

  /// The `/pair` server of this device; a paired device is saved as trusted.
  PairingServer serve(DeviceIdentity identity, OfferService service) {
    return _server = PairingServer(
      ownFingerprint: identity.fingerprint,
      ownId: service.deviceId,
      ownName: service.deviceName,
    )
      ..onRequest = _requests.add
      ..onPaired = (r) => _save(r.deviceId, r.name, r.fingerprint);
  }

  /// The person here accepted (or refused) a pairing whose PIN was proven.
  bool accept(PairRequest r) => _server?.accept(r.id) ?? false;

  void reject(PairRequest r) => _server?.reject(r.id);

  /// Pairs with [peer] (PIN typed here, shown there). Saves it as trusted.
  Future<PairedPeer> pairWith(
    Peer peer,
    Future<String?> Function(String peerFingerprint, int? attemptsLeft) askPin,
  ) async {
    await ensureRunning();
    final id = identity(), tls = peer.tlsPort, svc = service();
    if (id == null || tls == null || svc == null) throw const PairingException(PairingError.failed);
    final paired = await PairingClient(lan(), id).pair(
      peer.host,
      tls,
      ownId: svc.deviceId,
      ownName: svc.deviceName,
      askPin: askPin,
    );
    _save(paired.id, paired.name, paired.fingerprint);
    return paired;
  }

  void _save(String id, String name, String fingerprint) => addTrusted(TrustedDevice(
        id: id,
        name: name,
        fingerprint: fingerprint,
        pairedAt: DateTime.now().millisecondsSinceEpoch,
      ));
}
