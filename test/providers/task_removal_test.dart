// «Removed from the recents» (Android, D-1150): what stops, what goes on, what waits for the Jam.
import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart' show trackRepositoryProvider;
import 'package:codecore/providers/jam_hold.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/library_providers.dart' show libraryQueriesProvider;
import 'package:codecore/providers/player_streams.dart' show audioHandlerProvider, playbackPersistenceProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart' show deviceNameProvider;
import 'package:codecore/providers/task_removal_wiring.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/audio/playback_persistence.dart';
import 'package:codecore/services/jam/jam_guest.dart';
import 'package:codecore/services/jam/jam_host.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/services/share/discovery.dart' show Peer;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_backend.dart';
import '../support/temp_dir.dart';

class _Hub extends ShareHubNotifier {
  JamHost? host; // none unless a test asks for requests
  @override
  JamHost? get jamHost => host;
  @override
  int? get port => 4000;
  @override
  ShareHubState build() => const ShareHubState();
  @override
  Future<void> holdJam({bool remote = false}) async {} // no server, no sockets
  @override
  Future<void> releaseJam({bool remote = false}) async {}
}

/// Accepting starts no Jam (the request is gone meanwhile).
class _GoneHost extends JamHost {
  _GoneHost() : super(deviceId: 'h', deviceName: 'H');
  @override
  JamState? accept(String id) {
    requests.remove(id); // silently: only the accept itself can tell the removal
    return null;
  }
}

class _Guest implements JamGuest {
  _Guest(this.answer);
  final Completer<JamJoinOutcome> answer;
  @override
  Future<JamJoinOutcome> join({required String host, required int port, required String ownDeviceId,
          required String ownName, required int ownPort, Duration timeout = Duration.zero}) =>
      answer.future;
  @override
  Future<void> dispose() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late FakeBackend backend;
  late CodecoreAudioHandler handler;
  late SettingsStore store;
  late ProviderContainer c;
  late List<int> ids;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = SettingsStore(await SharedPreferences.getInstance());
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    backend = FakeBackend();
    handler = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db),
        streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
    addTearDown(handler.dispose);
    ids = [
      for (var i = 0; i < 2; i++)
        await db.into(db.tracks).insert(TracksCompanion.insert(
            path: '/m/t$i.mp3', title: 'Song $i', albumKey: 'k', format: 'mp3',
            sizeBytes: 1, mtimeMs: 1, addedAt: i, durationMs: const Value(190000))),
    ];
    final persistence = PlaybackPersistence(handler, store);
    c = ProviderContainer(overrides: [
      settingsStoreProvider.overrideWithValue(store),
      shareHubProvider.overrideWith(_Hub.new),
      deviceNameProvider.overrideWithValue('PC'),
      libraryQueriesProvider.overrideWithValue(LibraryQueries(db)),
      trackRepositoryProvider.overrideWithValue(TrackRepository(db)),
      audioHandlerProvider.overrideWithValue(handler),
      playbackPersistenceProvider.overrideWithValue(persistence),
      jamCacheDirProvider.overrideWith((ref) => tempDir()),
      jamBackendFactoryProvider.overrideWithValue(FakeBackend.new),
      jamReleasedProvider.overrideWithValue(handler.taskRemoval.jamOver),
      jamSettledProvider.overrideWithValue(handler.taskRemoval.recheck),
    ]);
    addTearDown(c.dispose);
    persistence.start(); // as main does: the saved position follows the player's
    addTearDown(persistence.dispose);
    final listener = wireTaskRemoval(c, handler, save: persistence.flush);
    addTearDown(listener.dispose);
    await handler.restore([for (final i in ids) QueueId(i)], 1, const Duration(minutes: 1));
    backend.posC.add(const Duration(minutes: 1));
    await pumpEventQueue();
  });

  AudioProcessingState session() => handler.playbackState.value.processingState;

  /// The audio service ends on `idle`; queue, track and saved place stay.
  void expectStopped() {
    expect(session(), AudioProcessingState.idle);
    expect(handler.playbackState.value.playing, isFalse);
    expect(backend.playing, isFalse);
    expect(handler.currentTrack?.id, ids[1]);
    final saved = store.readPlayback();
    expect(saved.queueIds, ids);
    expect(saved.index, 1);
    expect(saved.positionMs, const Duration(minutes: 1).inMilliseconds);
  }

  Future<JamController> jam(JamRole role) async {
    final j = c.read(jamProvider.notifier);
    await j.debugBegin(role, const JamState(version: 1, hostDeviceId: 'h', outputDeviceId: 'h'));
    await pumpEventQueue();
    return j;
  }

  Future<void> remove() async {
    await handler.onTaskRemoved();
    await pumpEventQueue();
  }

  test('removed while playing: the music stops and the place is saved', () async {
    await handler.play();
    await pumpEventQueue();
    expect(backend.playing, isTrue);
    await remove();
    expectStopped();
  });

  test('removed while paused: the service ends', () async {
    expect(session(), AudioProcessingState.ready);
    await remove();
    expectStopped();
  });

  for (final role in JamRole.values) {
    test('removed with a Jam as ${role.name}: nothing stops, until the Jam ends', () async {
      final j = await jam(role);
      await remove();
      expect(session(), AudioProcessingState.ready);
      expect(c.read(jamProvider).active, isTrue);

      await j.debugFinish();
      await pumpEventQueue();
      expectStopped();
    });
  }

  test('opened again before the Jam ends: the pending stop is dropped', () async {
    final j = await jam(JamRole.host);
    await remove();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await j.debugFinish();
    await pumpEventQueue();
    expect(session(), AudioProcessingState.ready);
  });

  test('a Jam that ends with the app open stops nothing', () async {
    final j = await jam(JamRole.host);
    await j.debugFinish();
    await pumpEventQueue();
    expect(session(), AudioProcessingState.ready);
  });

  test('removed with only an invitation open: it is closed and everything stops', () async {
    final j = c.read(jamProvider.notifier);
    await j.invite();
    expect(c.read(jamProvider).inviting, isTrue);
    await remove();
    expect(c.read(jamProvider).inviting, isFalse);
    expectStopped();
  });

  _Hub hub() => c.read(shareHubProvider.notifier) as _Hub;

  /// A host whose invitation is open and has [requests] waiting.
  Future<JamHost> invited(List<String> requests, {JamHost? host}) async {
    final h = hub().host = host ?? JamHost(deviceId: 'h', deviceName: 'H');
    addTearDown(h.dispose);
    await c.read(jamProvider.notifier).invite();
    for (final id in requests) {
      final r = JamRequest(id: id, fromId: id, fromName: id, fromHost: '10.0.0.5', fromPort: 4000,
          token: 'tttttttt', receivedAt: DateTime.now());
      h.requests[id] = r;
    }
    return h;
  }

  test('removed with a request waiting: it survives, and the last refusal stops everything', () async {
    final host = await invited(['a', 'b']);
    await remove();
    expect(c.read(jamProvider).inviting, isTrue);
    expect(session(), AudioProcessingState.ready);
    host.decline('a');
    await pumpEventQueue();
    expect(session(), AudioProcessingState.ready, reason: 'b still waits');
    host.decline('b');
    await pumpEventQueue();
    expect(c.read(jamProvider).inviting, isFalse);
    expectStopped();
  });

  test('removed with a request waiting: it expires, everything stops', () async {
    final host = await invited(['a']);
    await remove();
    host.requests['a']!.status = JamRequestStatus.expired;
    host.forwarded(host.requests['a']!); // tells the listeners, as the host's timer does
    await pumpEventQueue();
    expectStopped();
  });

  test('removed with a request waiting: accept starts no Jam, everything stops', () async {
    final host = await invited(['a'], host: _GoneHost());
    await remove();
    await c.read(jamProvider.notifier).acceptRequest(host.requests['a']!);
    await pumpEventQueue();
    expectStopped();
  });

  test('removed with a request waiting: the hub goes away, everything stops', () async {
    final host = await invited(['a']);
    await remove();
    hub().host = null; // as the hub's teardown does, in the same turn as the dispose
    host.dispose();
    await pumpEventQueue();
    expectStopped();
  });

  test('removed while requesting, then refused: stops', () async {
    final answer = Completer<JamJoinOutcome>();
    hub().host = JamHost(deviceId: 'h', deviceName: 'H');
    addTearDown(hub().host!.dispose);
    final j = c.read(jamProvider.notifier)..guestFactory = (_) => _Guest(answer);
    final asked = j.request(const Peer(id: 'p', name: 'P', platform: 'android', host: '10.0.0.5', port: 4000));
    await pumpEventQueue();
    await remove();
    expect(session(), AudioProcessingState.ready);
    answer.complete(JamJoinOutcome.declined);
    await asked;
    await pumpEventQueue();
    expectStopped();
  });

  test('removed while a Jam is ending, the player still remote: stops at the end', () async {
    final j = await jam(JamRole.guest);
    expect(handler.hasRemote, isTrue);
    final ending = j.debugFinish();
    expect(c.read(jamProvider).phase, JamPhase.ended);
    await handler.onTaskRemoved();
    await ending;
    await pumpEventQueue();
    expectStopped();
  });

  test('a hold taken while the park runs is not lost', () async {
    final calls = <String>[];
    final parked = Completer<void>();
    final hold = JamHold(({remote = false}) async => calls.add('hold'), ({remote = false}) async => calls.add('release'),
        () => true, () => parked.future);
    await hold.hold();
    final releasing = hold.release();
    await hold.hold();
    parked.complete();
    await releasing;
    expect(calls, ['hold', 'hold', 'release']); // the hub counts holds: the new one stays
  });

  test('opened again while the stop is under way: it is abandoned', () async {
    final saving = Completer<void>();
    handler.taskRemoval.save = () => saving.future;
    await handler.play();
    final removing = handler.onTaskRemoved();
    await pumpEventQueue();
    handler.taskRemoval.reopened();
    await handler.play();
    saving.complete();
    await removing;
    await pumpEventQueue();
    expect(session(), AudioProcessingState.ready);
    expect(backend.playing, isTrue);
  });

  // Source guard, not a behaviour test: the hold on the engine is native (checked on the device).
  test('source guard: import and transfer services bind audio_service and unbind it', () async {
    String kt(String name) => File('android/app/src/main/kotlin/com/codecore/player/$name.kt').readAsStringSync();
    for (final name in ['ImportService', 'ReceiveService']) {
      expect(kt(name), contains('engine.take()'), reason: name);
      expect(kt(name), contains('engine.drop()'), reason: name);
    }
    expect(kt('AudioEngineHold'), contains('service.bindService('));
    expect(kt('AudioEngineHold'), contains('service.unbindService(this)'));
  });

  test('a save that fails is logged and the music stops anyway', () async {
    final log = <String>[];
    final old = debugPrint;
    debugPrint = (m, {wrapWidth}) => log.add(m ?? '');
    addTearDown(() => debugPrint = old);
    handler.taskRemoval.save = () async => throw const FileSystemException('disk full');
    await handler.play();
    await remove();
    expect(session(), AudioProcessingState.idle);
    expect(backend.playing, isFalse);
    expect(log.join('\n'), contains('save the queue failed'));
  });
}
