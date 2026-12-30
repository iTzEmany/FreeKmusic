import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:shelf/shelf.dart' show Handler;

import '../data/repositories/playlist_sync_repository.dart';
import '../data/sync/settings_sync.dart';
import '../services/share/continue_routes.dart';
import '../services/share/pairing.dart';
import '../services/share/sync_routes.dart';
import '../services/share/trusted_devices.dart';
import 'database_providers.dart';
import 'settings_providers.dart';

/// The routes served only over HTTPS (pairing, sync, «Continua qui», move): one entry per route, each wired to
/// what answers it. Port style: the owner passes functions, never the notifier.
Map<String, Handler> hubSecureRoutes({
  required T Function<T>(ProviderListenable<T>) read,
  required TrustedDevices Function() trusted,
  required PairingServer pairing,
  required Future<int> Function(String host, String fingerprint, TrackRequest request) onWant,
  required ContinueHost? Function() continueHost,
  required ContinueHost Function() hostOf,
  required Handler move,
}) {
    final sync = PlaylistSyncRepository(read(databaseProvider));
    return {
      '/pair': pairing.buildRouter().call,
      '/sync': buildSyncRouter(
        export: sync.export,
        exportInventory: sync.inventory,
        exportFavorites: sync.favorites,
        exportStreams: sync.streams,
        exportTombstones: sync.tombstones,
        exportSettings: () async => syncedSettings(read(settingsProvider)),
        // With the history off here nothing is sent: the listens of this device are not recorded, nor shared.
        exportPlays: () async => read(settingsProvider).recordHistory ? sync.plays() : const [],
        exportExcluded: sync.excluded,
        exportTrims: sync.trims,
        exportTraits: sync.traits,
        exportTexts: sync.texts,
        isTrusted: (fp) => trusted().byFingerprint(fp) != null,
        isMine: (fp) => trusted().byFingerprint(fp)?.mine ?? false,
        onWant: onWant,
      ).call,
      '/continue': buildContinueRouter(
        isMine: (fp) => trusted().byFingerprint(fp)?.mine ?? false,
        jamActive: () => continueHost()?.jamActive ?? false,
        snapshot: ({leaseFor}) async => continueHost()?.currentSnapshot(leaseFor: leaseFor),
        now: () async => continueHost()?.nowPlaying(),
        onTake: (s, fp, host) => hostOf().acceptTake(s, fp, host),
        onRelease: (fp) => hostOf().handleRelease(fp),
      ),
      '/move': move,
    };
}
