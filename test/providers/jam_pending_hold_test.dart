// A request waiting keeps what it needs up after the sheet is gone: real hub (loopback), Jam controller and bridge.
import 'dart:convert';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/services/audio/playback_persistence.dart';
import 'package:codecore/services/jam/remote/broker_entry.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/jam_broker_providers.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/jam_remote_providers.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/player_streams.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/jam/jam_guest.dart' show JamJoinOutcome;
import 'package:codecore/services/jam/jam_host.dart';
import 'package:codecore/services/jam/remote/jam_crypto.dart';
import 'package:codecore/services/jam/remote/jam_invite.dart';
import 'package:codecore/services/jam/remote/jam_protocol.dart';
import 'package:codecore/services/jam/remote/remote_jam_guest.dart';
import 'package:codecore/services/share/share_notifier.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart' show Request;
import 'package:shared_preferences/shared_preferences.dart';

import '../jam/remote/fakes.dart';
import '../support/fake_backend.dart';
import '../support/temp_dir.dart';
import '../support/wait_until.dart';

/// The real hub, counting who holds the Jam endpoint.
class _Hub extends ShareHubNotifier {
  int holds = 0, releases = 0;
  @override
  Future<void> holdJam({bool remote = false}) {
    holds++;
    return super.holdJam(remote: remote);
  }

  @override
  Future<void> releaseJam({bool remote = false}) {
    releases++;
    return super.releaseJam(remote: remote);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  late ProviderContainer c;
  late FakeNet net;
  late SodiumJamCrypto crypto;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    final store = SettingsStore(await SharedPreferences.getInstance());
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final root = tempDir('pending');
    final cache = tempDir('pending-cache');
    messenger.setMockMethodCallHandler(pathChannel, (_) async => root.path);
    addTearDown(() => messenger.setMockMethodCallHandler(pathChannel, null));
    final handler = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
    addTearDown(handler.dispose);
    crypto = await SodiumJamCrypto.create();
    net = FakeNet(kDefaultJamBrokers);
    c = ProviderContainer(overrides: [
      settingsStoreProvider.overrideWithValue(store),
      databaseProvider.overrideWithValue(db),
      deviceNameProvider.overrideWithValue('PC'),
      shareNotifierProvider.overrideWithValue(NoopShareNotifier()),
      shareHubProvider.overrideWith(_Hub.new),
      libraryQueriesProvider.overrideWithValue(LibraryQueries(db)),
      trackRepositoryProvider.overrideWithValue(TrackRepository(db)),
      audioHandlerProvider.overrideWithValue(handler),
      playbackPersistenceProvider.overrideWithValue(PlaybackPersistence(handler, store)),
      jamCacheDirProvider.overrideWith((ref) async => cache),
      jamBackendFactoryProvider.overrideWithValue(FakeBackend.new),
      jamStopGraceProvider.overrideWithValue(Duration.zero),
      jamCryptoProvider.overrideWith((_) async => crypto),
      mqttLinkFactoryProvider.overrideWithValue(() => FakeMqttLink(net)),
    ]);
    c.listen(shareHubProvider, (_, _) {});
    c.listen(jamProvider, (_, _) {});
    c.read(jamBridgeProvider);
    addTearDown(() async {
      await c.read(jamProvider.notifier).end();
      await waitUntil(() => !c.read(jamBridgeProvider).on, reason: 'bridge off');
      c.dispose();
      await pumpEventQueue();
    });
  });

  _Hub hub() => c.read(shareHubProvider.notifier) as _Hub;
  JamHost host() => hub().jamHost!;
  JamController jam() => c.read(jamProvider.notifier);
  Future<void> stopped() => waitUntil(() => !c.read(shareHubProvider).active, reason: 'the hub stopped');

  /// A LAN guest asking through the hub's own router (the server refuses loopback); returns how to read its answer.
  Future<Future<String?> Function()> lanAsk(String id) async {
    final router = host().buildRouter(clientIp: (_) => '10.0.0.5');
    final asked = await router.call(Request('POST', Uri.parse('http://pc/request'),
        body: jsonEncode({'fromId': id, 'fromName': id, 'port': 9, 'token': 'reqtoken-123'})));
    final rid = (jsonDecode(await asked.readAsString()) as Map)['requestId'];
    return () async {
      final r = await router.call(Request('GET', Uri.parse('http://pc/request/$rid'), headers: {'x-token': 'reqtoken-123'}));
      return (jsonDecode(await r.readAsString()) as Map)['status'] as String?;
    };
  }

  JamRequest put(String id, {DateTime? at}) {
    final r = JamRequest(id: id, fromId: id, fromName: id, fromHost: '10.0.0.5', fromPort: 4000, token: 'tttttttt', receivedAt: at ?? DateTime.now());
    host().requests[id] = r;
    host().forwarded(r); // tells the listeners
    return r;
  }

  test('LAN, «Dispositivi» closed with a request waiting: the hub stays and the guest gets in', () async {
    await hub().enter(); // the sheet
    final answer = await lanAsk('tel');
    await hub().leave(); // closed
    await pumpEventQueue();
    expect(c.read(shareHubProvider).active, isTrue);
    await jam().acceptRequest(host().pending.single);
    expect(await answer(), 'accepted');
    expect(c.read(jamProvider).active, isTrue);
  });

  test('LAN: the last waiting request gone lets the hub stop', () async {
    await hub().enter();
    await lanAsk('tel');
    await hub().leave();
    host().decline(host().pending.single.id);
    await stopped();
  });

  test('the invite sheet closed with a request waiting: bridge and hub stay, accept lets the guest in', () async {
    await jam().invite();
    await waitUntil(() => c.read(jamBridgeProvider).on, reason: 'bridge on');
    final answer = await lanAsk('tel');
    await jam().stopInviting();
    await pumpEventQueue();
    expect(c.read(jamBridgeProvider).on, isTrue);
    expect(c.read(shareHubProvider).active, isTrue);
    await jam().acceptRequest(host().pending.single);
    expect(await answer(), 'accepted');
    expect(c.read(jamProvider).active, isTrue);
    expect(c.read(jamBridgeProvider).on, isTrue);
  });

  test('remote: the code stops with the sheet, the guest already asking still gets in', () async {
    await jam().invite();
    await waitUntil(() => c.read(jamBridgeProvider).on, reason: 'bridge on');
    final bridge = c.read(jamBridgeProvider.notifier);
    await bridge.startCode();
    await waitUntil(() => bridge.code != null, reason: 'a code');
    final guest = RemoteJamGuest(protocol: JamProtocol(crypto), linkFactory: () => FakeMqttLink(net), brokers: kDefaultJamBrokers);
    addTearDown(guest.dispose);
    final outcome = guest.join(JamInvite.fromCode(bridge.code!)!, ownDeviceId: 'far', ownName: 'Far');
    await waitUntil(() => host().waiting, timeout: const Duration(seconds: 20), reason: 'asked');
    bridge.stopCode();
    await jam().stopInviting();
    expect(bridge.code, isNull);
    await pumpEventQueue();
    expect(c.read(jamBridgeProvider).on, isTrue);
    await jam().acceptRequest(host().pending.single);
    expect(await outcome, JamJoinOutcome.accepted);
    expect(c.read(jamProvider).active, isTrue);
  });

  test('several requests: the hold stays until the last, expiry releases exactly once', () async {
    await jam().invite();
    await waitUntil(() => c.read(jamBridgeProvider).on, reason: 'bridge on');
    final a = put('a');
    final b = put('b', at: DateTime.now().subtract(jamRequestTtl - const Duration(seconds: 1)));
    await jam().stopInviting();
    await jam().stopInviting(); // a second close adds nothing
    host().decline(a.id);
    await pumpEventQueue();
    expect(c.read(jamProvider).inviting, isTrue, reason: 'b still waits');
    b.status = JamRequestStatus.expired;
    host().forwarded(b);
    await stopped();
    expect(c.read(jamProvider).inviting, isFalse);
    expect(c.read(jamBridgeProvider).on, isFalse);
    expect(hub().holds, 2, reason: 'the invitation and the bridge');
    expect(hub().releases, 2);
  });

  test('the sheet reopened while a request waits keeps the invitation after the answer', () async {
    await jam().invite();
    await waitUntil(() => c.read(jamBridgeProvider).on, reason: 'bridge on');
    final a = put('a');
    await jam().stopInviting();
    await jam().invite(); // open again
    host().decline(a.id);
    await pumpEventQueue();
    expect(c.read(jamProvider).inviting, isTrue);
    await jam().stopInviting();
    await stopped();
    expect(hub().releases, hub().holds);
  });
}
