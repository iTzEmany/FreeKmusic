import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart';
import 'package:codecore/services/share/discovery.dart' show discoveryPort;
import 'package:codecore/services/share/hub_server.dart';
import 'package:codecore/services/share/offers.dart' show OfferService;
import 'package:codecore/services/share/share_notifier.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/temp_dir.dart';
import '../support/wait_until.dart';

/// 181.7 step 2: `ShareHubNotifier._ensureRunning` through `enter()`/`leave()`.
/// Loopback sockets only (ephemeral HTTP/HTTPS ports); the discovery beacon
/// binds its fixed UDP port, which the «busy port» case holds on purpose.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  late AppDatabase db;
  late Directory root;
  late ProviderContainer c;
  late ShareHubNotifier hub;

  Future<void> boot({bool noIdentityFolder = false}) async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    root = tempDir('hubrun');
    messenger.setMockMethodCallHandler(pathChannel, (_) async {
      if (noIdentityFolder) throw PlatformException(code: 'no-folder');
      return root.path;
    });
    c = ProviderContainer(overrides: [
      settingsStoreProvider.overrideWithValue(SettingsStore(await SharedPreferences.getInstance())),
      databaseProvider.overrideWithValue(db),
      shareNotifierProvider.overrideWithValue(NoopShareNotifier()),
    ]);
    c.listen(shareHubProvider, (_, _) {});
    hub = c.read(shareHubProvider.notifier);
    // Registered after tempDir so it runs before the dir is deleted.
    addTearDown(() async {
      await hub.leave(); // idempotent: the hub stops when nobody wants it
      c.dispose();
      messenger.setMockMethodCallHandler(pathChannel, null);
    });
  }

  /// Socket teardown is real I/O: on Windows it outlasts one event-queue turn.
  Future<void> stopped() async {
    await waitUntil(() => !c.read(shareHubProvider).active, reason: 'the hub stopped');
  }

  test('enter() brings the hub up with HTTPS (identity made); leave() takes it down', () async {
    await boot();
    await hub.enter();
    expect(c.read(shareHubProvider).active, isTrue);
    expect(c.read(lanClientProvider).identity, isNotNull);
    await hub.leave();
    await stopped();
    expect(c.read(shareHubProvider).active, isFalse);
  });

  test('two enters at once start one endpoint; it stays until the last user leaves', () async {
    await boot();
    await Future.wait([hub.enter(), hub.enter()]);
    expect(c.read(shareHubProvider).active, isTrue);
    await hub.leave();
    await pumpEventQueue();
    expect(c.read(shareHubProvider).active, isTrue, reason: 'one user is left');
    await hub.leave();
    await stopped();
    expect(c.read(shareHubProvider).active, isFalse);
  });

  test('the discovery port is busy: the hub still comes up (the beacon retries on its beat)', () async {
    await boot();
    // No reuse flags: the hub's own bind (reuseAddress) cannot share it.
    // If our own bind fails with SocketException, another process or test already holds the port: it is busy anyway, same assertions.
    try {
      final blocker = await RawDatagramSocket.bind(InternetAddress.anyIPv4, discoveryPort);
      addTearDown(blocker.close);
    } on SocketException {
      // port already busy: nothing to hold
    }
    await hub.enter();
    expect(c.read(shareHubProvider).active, isTrue);
  });

  test('no identity (the folder cannot be read): the hub runs plain HTTP, the client has no identity', () async {
    await boot(noIdentityFolder: true);
    await hub.enter();
    expect(c.read(shareHubProvider).active, isTrue);
    expect(c.read(lanClientProvider).identity, isNull);
  });

  test('a Jam name set while the hub is still starting is announced (read after the awaits)', () async {
    root = tempDir('hubrun-jam');
    String? name = 'before';
    final server = HubServer(
      mounted: () => true,
      // The identity folder is slow: the name changes during this await.
      appSupport: () async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        name = 'during';
        return root.path;
      },
      identityLoaded: (_) {},
    );
    final running = await server.start(
      service: OfferService(deviceId: 'x', deviceName: 'PC'),
      disposeJam: () {},
      extraRoutes: const {},
      secureRoutes: (_) => const {},
      speakerJamName: () => name,
      speakerJamRid: () => 'rid',
    );
    addTearDown(() async {
      await running!.discovery.dispose();
      await running.node.stop();
      running.service.dispose();
    });
    expect(running!.discovery.speakerJamName, 'during');
    expect(running.discovery.speakerJamRid, 'rid');
  });
}
