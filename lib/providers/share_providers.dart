import 'dart:io';

import '../services/share/device_identity.dart';
import '../core/paths.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:path/path.dart' as p;

import '../core/app_log.dart';
import '../core/fire_and_log.dart';
import '../data/repositories/track_kinds.dart';
import '../data/db/app_database.dart';
import '../services/share/lan_client.dart';
import '../services/share/received_meta.dart';
import '../services/share/lan_server.dart';
import '../data/sync/track_meta.dart';
import '../data/repositories/stream_key.dart' show keyOfStreamPath;
import '../services/share/trusted_devices.dart';
import 'database_providers.dart';
import 'device_inventory_providers.dart';
import 'library_providers.dart';
import 'online_providers.dart' show creditsRepositoryProvider;
import 'settings_providers.dart';
import 'settings_save.dart';

final lanClientProvider = Provider<LanClient>((ref) => LanClient());

final lanServerProvider = Provider<LanServer>((ref) {
  final s = LanServer();
  ref.onDispose(s.stop);
  return s;
});

/// Name the OS gives the device (overridden at start-up on Android, where the
/// hostname is just "localhost").
final systemDeviceNameProvider = Provider<String>(
  (ref) => Platform.localHostname,
);

/// Phone model (Android only, empty elsewhere): the name when the OS has only a generic one.
final systemDeviceModelProvider = Provider<String>((ref) => '');

/// Names Android gives out of the box: no one chose them, so they say nothing about the phone.
const _genericDeviceNames = {'telefono', 'phone', 'smartphone', 'handy', 'teléfono', 'téléphone', 'telefone', 'android', 'localhost'};

final deviceNameProvider = Provider<String>((ref) {
  bool real(String n) => n.isNotEmpty && !_genericDeviceNames.contains(n.toLowerCase());
  // A generic saved name (stored by an older version from the system one) counts as none.
  final custom = ref.watch(settingsProvider.select((s) => s.deviceName))?.trim() ?? '';
  if (real(custom)) return custom;
  final system = ref.watch(systemDeviceNameProvider).trim();
  if (real(system)) return system;
  final model = ref.watch(systemDeviceModelProvider).trim();
  return model.isEmpty ? 'FreeKmusic' : model;
});

/// Local LAN address: the Wi-Fi IP when the OS reports it, otherwise the
/// first non-loopback IPv4 interface.
Future<String?> localIpAddress() async {
  try {
    final wifi = await NetworkInfo().getWifiIP();
    if (wifi != null && wifi.isNotEmpty) return wifi;
  } on Object catch (e, st) {
    AppLog.w('wifi ip lookup failed', e, st);
  }
  final ifaces = await NetworkInterface.list(
    type: InternetAddressType.IPv4,
    includeLoopback: false,
  );
  for (final i in ifaces) {
    for (final a in i.addresses) {
      if (!a.isLoopback) return a.address;
    }
  }
  return null;
}

/// The entries that travel plus how many tracks were dropped, by reason.
class ShareEntries {
  const ShareEntries(this.entries, {this.missing = 0, this.unsupported = 0, this.shadow = 0});
  final List<ShareEntry> entries;

  /// File flagged missing; stream that is not YouTube; stream row not saved (shadow).
  final int missing, unsupported, shadow;
}

/// Tracks -> shareable entries (paths stay on this side of the connection).
Future<List<ShareEntry>> buildShareEntries(Ref ref, List<Track> tracks, {bool withShadow = false}) async =>
    (await buildShareEntriesCounted(ref, tracks, withShadow: withShadow)).entries;

/// Like [buildShareEntries], also counting the dropped tracks by reason. With [withShadow] (a playlist travels,
/// D-761) the YouTube shadow rows go too, marked `shadow`.
Future<ShareEntries> buildShareEntriesCounted(Ref ref, List<Track> tracks, {bool withShadow = false}) async {
  final dir = ref.read(coversDirProvider);
  String? coverPath(Track t) {
    final k = t.coverKey;
    if (k == null) return null;
    for (final ext in const ['jpg', 'png']) {
      final f = File(p.join(dir.path, '$k.$ext'));
      if (f.existsSync()) return f.path;
    }
    return null;
  }

  final credits = ref.read(creditsRepositoryProvider);
  final entries = <ShareEntry>[];
  var missing = 0, unsupported = 0, shadow = 0;
  final extra = await credits.portableOfMany([for (final t in tracks) t.id]);
  for (final t in tracks) {
    // A saved stream has no file: only its key and metadata travel (D-674); a shadow row is not offered.
    final streamKey = t.kind == kStreamKind ? keyOfStreamPath(t.path) : null;
    // Only YouTube keys travel: a SoundCloud id has no link the receiver can replay.
    if (t.missing) {
      missing++;
      continue;
    }
    final isShadow = t.kind == kStreamKind && !t.saved;
    if (isShadow && !(withShadow && streamKey != null && streamKey.startsWith('youtube:'))) {
      shadow++;
      continue;
    }
    if (t.kind == kStreamKind && (streamKey == null || !streamKey.startsWith('youtube:'))) {
      unsupported++;
      continue;
    }
    if (t.kind == kEpisodeKind && isRemoteEpisodePath(t.path)) {
      unsupported++; // no file to serve: the receiver would get a 404
      continue;
    }
    final c = extra[t.id]!;
    entries.add(ShareEntry(
      id: t.id,
      path: streamKey == null ? t.path : '',
      streamKey: streamKey,
      shadow: isShadow,
      title: t.title,
      artist: t.artist,
      album: t.album,
      sizeBytes: t.sizeBytes,
      durationMs: t.durationMs,
      ext: t.format,
      coverPath: coverPath(t),
      meta: TrackMeta.fromTrack(t, credits: c.credits, details: c.details),
    ));
  }
  return ShareEntries(entries, missing: missing, unsupported: unsupported, shadow: shadow);
}

class ShareController {
  ShareController(this._ref);

  final Ref _ref;

  Future<ShareInfo?> startSharing(List<int>? ids) async {
    final repo = _ref.read(trackRepositoryProvider);
    final tracks = ids == null
        ? await repo.watchTracks().first
        : await repo.getByIds(ids);
    final entries = await buildShareEntries(_ref, tracks);
    final host = await localIpAddress();
    if (host == null) return null;
    return _ref
        .read(lanServerProvider)
        .start(
          entries: entries,
          host: host,
          deviceName: _ref.read(deviceNameProvider),
          identity: await _ref.read(ownIdentityProvider.future),
        );
  }

  Future<void> stopSharing() => _ref.read(lanServerProvider).stop();

  /// Gives a received file the sender's metadata and cover (never throws).
  Future<void> applyReceived(String path, TrackMeta? meta, {Future<ReceivedCover?> Function()? fetchCover}) =>
      applyReceivedPackage(_ref.read(trackRepositoryProvider), _ref.read(trackWriteRepositoryProvider), _ref.read(coverRowsRepositoryProvider), _ref.read(coverStoreProvider), path, meta,
          fetchCover: fetchCover, credits: _ref.read(creditsRepositoryProvider));
}

final shareControllerProvider = Provider<ShareController>(
  (ref) => ShareController(ref),
);


/// The devices the user paired with, saved on every change.
class TrustedDevicesNotifier extends Notifier<TrustedDevices> {
  @override
  TrustedDevices build() =>
      TrustedDevices.decode(ref.read(settingsStoreProvider).readTrustedDevicesRaw());

  void _set(TrustedDevices next) {
    state = next;
    fireAndLog(persistOrWarn(ref, () => ref.read(settingsStoreProvider).writeTrustedDevicesRaw(next.encode()), 'the trusted devices'), 'save trusted devices');
  }

  void add(TrustedDevice device) => _set(state.add(device));

  void revoke(String id) => _set(state.revoke(id));

  /// [revoke], and forgets what the device held (its inventory is a cache of a trusted device).
  Future<void> revokeAndForget(String id) {
    revoke(id);
    return _forget(id);
  }

  Future<void> _forget(String id) async {
    try {
      await ref.read(deviceInventoryRepositoryProvider).remove(id);
    } on Object catch (e, st) {
      AppLog.w('could not forget the inventory of $id', e, st);
    }
  }

  void setAutoAccept(String id, bool value) => _set(state.setAutoAccept(id, value));

  /// Un-marking also forgets the inventory: a device that is not mine any more is not read, so it would only go stale.
  Future<void> setMine(String id, bool value) {
    _set(state.setMine(id, value));
    return value ? Future.value() : _forget(id);
  }
}

final trustedDevicesProvider =
    NotifierProvider<TrustedDevicesNotifier, TrustedDevices>(TrustedDevicesNotifier.new);

/// The paired devices the user marked as their own (D-668).
final myDevicesProvider = Provider<List<TrustedDevice>>(
  (ref) => [for (final d in ref.watch(trustedDevicesProvider).all) if (d.mine) d],
);

/// This device's identity (made on first use); null if it could not be made.
final ownIdentityProvider = FutureProvider<DeviceIdentity?>((ref) async {
  try {
    return await DeviceIdentity.loadOrCreate(Directory(await appSupportDir()));
  } on Object catch (e, st) {
    AppLog.w('no device identity', e, st);
    return null;
  }
}, retry: (_, _) => null);
