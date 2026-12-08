import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_sync_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/device_inventory_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart';
import 'package:codecore/providers/youtube_providers.dart' show downloadIndexProvider;
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:codecore/services/share/discovery.dart' show Peer;
import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ShareHub.planPlaylistSync saves the inventory of a device of mine (D-796) and never lets it fail the sync.

const _peer = Peer(id: 'b', name: 'B', host: 'h', port: 1, platform: 'linux', tlsPort: 2);

class _Hub extends ShareHubNotifier {
  @override
  ShareHubState build() => const ShareHubState(peers: [_peer]);

  // Starting the hub publishes the (empty) discovery list: B stays in sight.
  @override
  set state(ShareHubState s) => super.state = s.copyWith(peers: const [_peer]);
}

class _Trusted extends TrustedDevicesNotifier {
  @override
  TrustedDevices build() => TrustedDevices([
        const TrustedDevice(id: 'b', name: 'B', fingerprint: 'fp-b', pairedAt: 1, mine: true),
      ]);
}

/// The other device: no collections route, an `/sync/inventory` answered by [inventory].
class _Client extends LanClient {
  SecureReply Function() inventory = () => const SecureReply(404, null, null);
  void Function()? duringInventory;

  @override
  Future<SecureReply> secureGet(String host, int tlsPort, String path, {String? pin, Duration? receiveTimeout}) async {
    if (path == '/sync/playlists') return const SecureReply(200, {'playlists': []}, null);
    if (path == '/sync/inventory') {
      duringInventory?.call();
      return inventory();
    }
    return const SecureReply(404, null, null);
  }
}

SecureReply _inv(List<Map<String, Object?>> tracks) => SecureReply(200, {'v': 1, 'tracks': tracks}, null);

void main() {
  late AppDatabase db;
  late _Client client;
  late ProviderContainer c;

  Future<void> setUpHub({bool mine = true}) async {
    SharedPreferences.setMockInitialValues({});
    final tmp = await Directory.systemTemp.createTemp('hubinv');
    addTearDown(() => tmp.delete(recursive: true));
    c = ProviderContainer(overrides: [
      settingsStoreProvider.overrideWithValue(SettingsStore(await SharedPreferences.getInstance())),
      databaseProvider.overrideWithValue(db),
      lanClientProvider.overrideWithValue(client),
      downloadIndexProvider.overrideWith((ref) => DownloadIndex(File('${tmp.path}/idx.json'))),
      shareHubProvider.overrideWith(_Hub.new),
      trustedDevicesProvider.overrideWith(() => mine ? _Trusted() : _NotMine()),
    ]);
    addTearDown(c.dispose);
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    client = _Client();
    await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/a.mp3', title: 'a', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
          artist: const Value('Art a'), durationMs: const Value(180000),
        ));
  });
  tearDown(() => db.close());

  TrustedDevice device() => c.read(trustedDevicesProvider).byId('b')!;
  Future<int> saved() async => (await db.select(db.deviceTracks).get()).length;
  final good = [
    {'title': 'a', 'artist': 'Art a', 'durationMs': 180000},
  ];

  test('a peer of mine: its inventory is saved when the plan is applied, not before', () async {
    await setUpHub();
    client.inventory = () => _inv(good);
    final hub = c.read(shareHubProvider.notifier);
    final plan = await hub.planPlaylistSync(device());
    expect(await db.select(db.deviceInventories).get(), isEmpty, reason: 'cancelling the preview saves nothing');
    await hub.applyPlaylistSync(plan);
    expect(await saved(), 1);
    expect((await db.select(db.deviceInventories).get()).single.deviceId, 'b');
  });

  test('a peer that is not mine: nothing is asked nor saved', () async {
    await setUpHub(mine: false);
    var asked = false;
    client.duringInventory = () => asked = true;
    client.inventory = () => _inv(good);
    await c.read(shareHubProvider.notifier).planPlaylistSync(device());
    expect(asked, isFalse);
    expect(await db.select(db.deviceInventories).get(), isEmpty);
  });

  test('a bad entry is skipped: the plan adds nothing from it, the rest of the inventory is kept (D-976)', () async {
    await setUpHub();
    client.inventory = () => _inv([
          {'title': 5},
          ...good,
        ]);
    final hub = c.read(shareHubProvider.notifier);
    final plan = await hub.planPlaylistSync(device());
    await hub.applyPlaylistSync(plan);
    expect(plan.toAdd, isEmpty);
    expect(await saved(), 1, reason: 'the good entry survives, the bad one is dropped');
  });

  test('a revoke during the fetch is not undone by the late save', () async {
    await setUpHub();
    client.inventory = () => _inv(good);
    client.duringInventory = () => c.read(trustedDevicesProvider.notifier).revoke('b');
    final hub = c.read(shareHubProvider.notifier);
    final plan = await hub.planPlaylistSync(const TrustedDevice(id: 'b', name: 'B', fingerprint: 'fp-b', pairedAt: 1, mine: true));
    await hub.applyPlaylistSync(plan);
    expect(await db.select(db.deviceInventories).get(), isEmpty);
  });

  test('setMine(false) forgets the inventory, setMine(true) keeps it; revokeAndForget forgets it', () async {
    await setUpHub();
    client.inventory = () => _inv(good);
    final n = c.read(trustedDevicesProvider.notifier);
    final hub = c.read(shareHubProvider.notifier);
    await hub.applyPlaylistSync(await hub.planPlaylistSync(device()));
    await n.setMine('b', true);
    expect(await saved(), 1);
    await n.setMine('b', false);
    expect(await db.select(db.deviceInventories).get(), isEmpty);
    expect(await saved(), 0);
    await c.read(deviceInventoryRepositoryProvider).replace('b', 'B', const [], await PlaylistSyncRepository(db).resolver());
    await n.revokeAndForget('b');
    expect(await db.select(db.deviceInventories).get(), isEmpty);
  });
}

class _NotMine extends TrustedDevicesNotifier {
  @override
  TrustedDevices build() => TrustedDevices([
        const TrustedDevice(id: 'b', name: 'B', fingerprint: 'fp-b', pairedAt: 1),
      ]);
}
