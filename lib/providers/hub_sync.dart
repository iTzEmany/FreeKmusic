import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../core/app_log.dart';
import '../data/backup/user_data.dart' show TrackRef;
import '../data/db/app_database.dart' show Track;
import '../data/repositories/playlist_sync_repository.dart';
import '../data/sync/playlist_sync.dart';
import '../data/sync/settings_sync.dart';
import '../services/online/ytdlp/download_index.dart';
import '../services/share/discovery.dart';
import '../services/share/lan_client.dart' show LanClient;
import '../services/share/offer_node.dart';
import '../services/share/sync_client.dart';
import '../services/share/sync_routes.dart';
import '../services/share/trusted_devices.dart';
import 'database_providers.dart';
import 'device_inventory_providers.dart';
import 'send_outcome.dart';
import 'settings_providers.dart';

/// Playlist sync with a paired device: read what it holds, plan, apply, ask for the missing tracks, and answer
/// the same ask from the other side. Port style: the owner passes functions, never the notifier.
class HubSync {
  HubSync({
    required this.read,
    required this.lan,
    required this.trusted,
    required this.downloadIndex,
    required this.ensureRunning,
    required this.peerOf,
    required this.node,
    required this.sendOffer,
  });

  final T Function<T>(ProviderListenable<T>) read;

  /// Providers of the share and download side, passed as values: this file stays out of the import cycle.
  final ProviderListenable<LanClient> lan;
  final ProviderListenable<TrustedDevices> trusted;
  final ProviderListenable<Future<DownloadIndex>> downloadIndex;
  final Future<void> Function() ensureRunning;
  final Peer? Function(String deviceId) peerOf;
  final OfferNode? Function() node;
  final Future<SendOutcome> Function(Peer peer, List<Track> tracks) sendOffer;

  /// Reads the playlists of the trusted [device] and plans what a sync does.
  Future<SyncPlan> planPlaylistSync(TrustedDevice device) async {
    await ensureRunning();
    final peer = peerOf(device.id);
    if (peer?.tlsPort == null) throw const SyncException(SyncError.unreachable);
    final repo = PlaylistSyncRepository(read(databaseProvider));
    final client = SyncClient(read(lan));
    final remote = await client.playlists(peer!.host, peer.tlsPort!, pin: device.fingerprint);
    final resolver = await repo.resolver(caseInsensitive: Platform.isWindows);
    final side = await client.collections(
      peer.host,
      peer.tlsPort!,
      pin: device.fingerprint,
      mine: device.mine,
      keepTexts: (page) => repo.newTexts(page, resolver),
    );
    final inventory = device.mine ? await _fetchInventory(client, device, peer) : null;
    final settings = read(settingsProvider);
    final index = await read(downloadIndex);
    final plan = await repo.plan(
      remote,
      side,
      resolver: resolver,
      settings: syncedSettings(settings),
      mine: device.mine,
      history: settings.recordHistory,
      hasFile: (k) => index.pathForKey(k) != null,
    );
    // Saved only when the user applies this plan: «Annulla» leaves the old copy.
    if (inventory != null) _pendingInventory = (plan: plan, device: device, refs: inventory);
    return plan;
  }

  ({SyncPlan plan, TrustedDevice device, List<TrackRef> refs})? _pendingInventory;

  /// What [device] holds, for the rules «non presente su…» (D-796); null on a failure.
  Future<List<TrackRef>?> _fetchInventory(SyncClient client, TrustedDevice device, Peer peer) async {
    try {
      return await client.inventory(peer.host, peer.tlsPort!, pin: device.fingerprint);
    } on Object catch (e, st) {
      AppLog.w('sync: the inventory of ${device.name} was not read', e, st);
      return null;
    }
  }

  Future<void> _saveInventory(({SyncPlan plan, TrustedDevice device, List<TrackRef> refs}) p) async {
    try {
      // A revoke (or un-mark) since the fetch must not be undone by this late save.
      if (read(trusted).byId(p.device.id)?.mine != true) return;
      final resolver = await PlaylistSyncRepository(read(databaseProvider)).resolver(caseInsensitive: Platform.isWindows);
      await read(deviceInventoryRepositoryProvider).replace(p.device.id, p.device.name, p.refs, resolver);
    } on Object catch (e, st) {
      AppLog.w('sync: the inventory of ${p.device.name} was not saved', e, st);
    }
  }

  /// Writes the playlists of [plan]; its collections only when [collections] (the user confirmed them). Returns
  /// how many playlists were written.
  Future<int> applyPlaylistSync(
    SyncPlan plan, {
    bool collections = false,
  }) async {
    final index = await read(downloadIndex);
    final repo = PlaylistSyncRepository(read(databaseProvider));
    final written = await repo.apply(
      plan,
      applyCollections: collections,
      hasFile: (k) => index.pathForKey(k) != null,
      resolver: collections ? await repo.resolver(caseInsensitive: Platform.isWindows) : null,
    );
    final pending = _pendingInventory;
    if (pending != null && identical(pending.plan, plan)) {
      _pendingInventory = null;
      await _saveInventory(pending);
    }
    return written;
  }

  /// Applies the settings of [plan] whose keys the user picked ([keys]): they have no date, so none is applied by itself.
  void applySettingsSync(SyncPlan plan, Set<String> keys) => read(settingsProvider.notifier)
      .update((s) => applySettings(s, [for (final c in plan.collections.settings) if (keys.contains(c.key)) c]));

  /// «Chiedi i brani mancanti»: the other device offers us the tracks of [plan]
  /// that it has. Returns how many it found.
  Future<int> askMissingTracks(TrustedDevice device, SyncPlan plan) async {
    final peer = peerOf(device.id);
    final node = this.node();
    if (peer?.tlsPort == null || node?.port == null) throw const SyncException(SyncError.unreachable);
    final refs = plan.missing.take(kMaxWantedTracks).toList();
    if (refs.isEmpty) return 0;
    return SyncClient(read(lan)).want(
      peer!.host,
      peer.tlsPort!,
      refs,
      pin: device.fingerprint,
      port: node!.port!,
      tlsPortHere: node.tlsPort,
    );
  }

  /// A trusted device asked for these tracks: find them here and offer them back.
  Future<int> offerWanted(String host, String fingerprint, TrackRequest request) async {
    final device = read(trusted).byFingerprint(fingerprint);
    if (device == null) return 0;
    final resolver = await PlaylistSyncRepository(read(databaseProvider)).resolver();
    final ids = <int>{
      // Of equal copies one is enough (the lowest id).
      for (final t in request.refs)
        ?(resolver.resolve(t) ?? switch (resolver.equalCopies(t)) {
          (:final ids, sure: true) => ids.first,
          _ => null,
        }),
    }.toList();
    if (ids.isEmpty) return 0;
    final tracks = await read(trackRepositoryProvider).getByIds(ids);
    final to = Peer(
      id: device.id,
      name: device.name,
      host: host,
      port: request.port,
      tlsPort: request.tlsPort,
      platform: 'other',
    );
    return (await sendOffer(to, tracks)).sent;
  }
}
