import 'dart:io';

import 'package:shelf/shelf.dart' show Handler;

import '../../core/app_log.dart';
import 'device_identity.dart';
import 'discovery.dart';
import 'offer_node.dart';
import 'offers.dart';

/// What [HubServer.start] brought up; the owner keeps it until it stops it.
class HubRunning {
  const HubRunning({required this.service, required this.node, required this.discovery});
  final OfferService service;
  final OfferNode node;
  final LanDiscovery discovery;
}

/// Brings up the endpoint of the share hub: the device identity, the HTTP (and HTTPS) node with its routes and the
/// discovery beacon. Port style: the owner passes functions and values, never the notifier.
class HubServer {
  HubServer({required this.mounted, required this.appSupport, required this.identityLoaded});

  /// False once the owner is disposed: what was started is stopped again.
  final bool Function() mounted;

  /// The folder where the device identity lives.
  final Future<String> Function() appSupport;

  /// The identity is known (null = none could be made): the LAN client signs with it before the node starts.
  final void Function(DeviceIdentity? identity) identityLoaded;

  /// Starts the node for [service]; [disposeJam] ends the Jam endpoint when the owner went away meanwhile. [routes] get the identity (null without one: plain HTTP only).
  /// Null when the owner went away meanwhile (everything started is stopped again). Errors (busy port, TLS that does
  /// not start) go to the caller.
  Future<HubRunning?> start({
    required OfferService service,
    required void Function() disposeJam,
    required Map<String, Handler> extraRoutes,
    required Map<String, Handler> Function(DeviceIdentity identity) secureRoutes,
    String? Function()? speakerJamName,
    String? Function()? speakerJamRid,
  }) async {
    // HTTPS needs the device identity; without it (it could not be made) the
    // hub runs plain HTTP as before (R59).
    DeviceIdentity? identity;
    try {
      identity = await DeviceIdentity.loadOrCreate(Directory(await appSupport()));
      if (identity.regenerated) {
        AppLog.w('device identity was remade: paired devices must pair again');
      }
    } on Object catch (e, st) {
      AppLog.w('no device identity: plain HTTP only', e, st);
    }
    identityLoaded(identity);
    final node = OfferNode(
      service,
      extraRoutes: extraRoutes,
      identity: identity,
      secureRoutes: identity == null ? const {} : secureRoutes(identity),
    );
    final port = await node.start();
    final discovery = LanDiscovery(deviceId: service.deviceId, deviceName: service.deviceName);
    // Read now, after the awaits above: a Jam name set while the hub was starting is announced.
    discovery.speakerJamName = speakerJamName?.call();
    discovery.speakerJamRid = speakerJamRid?.call();
    await discovery.start(port, tlsPort: node.tlsPort);
    if (!mounted()) {
      await discovery.dispose();
      await node.stop();
      service.dispose();
      disposeJam();
      return null;
    }
    return HubRunning(service: service, node: node, discovery: discovery);
  }
}
