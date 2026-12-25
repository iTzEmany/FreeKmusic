// «Removed from the recents» (Android, D-1150): what stops, what goes on, what waits for the Jam.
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
import 'package:codecore/providers/task_removal_wiring.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/audio/playback_persistence.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_backend.dart';
import '../support/temp_dir.dart';

class _Hub extends ShareHubNotifier {
  @override
  ShareHubState build() => const ShareHubState();
  @override
  Future<void> holdJam({bool remote = false}) async {} // no server, no sockets
  @override
  Future<void> releaseJam({bool remote = false}) async {}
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
      libraryQueriesProvider.overrideWithValue(LibraryQueries(db)),
      trackRepositoryProvider.overrideWithValue(TrackRepository(db)),
      audioHandlerProvider.overrideWithValue(handler),
      playbackPersistenceProvider.overrideWithValue(persistence),
      jamCacheDirProvider.overrideWith((ref) => tempDir()),
      jamBackendFactoryProvider.overrideWithValue(FakeBackend.new),
      jamReleasedProvider.overrideWithValue(handler.taskRemoval.jamOver),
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

  // An import runs in Dart, its service is native: removing the app ends the music only, and the
  // service keeps the engine (bound to audio_service) until the import is over.
  test('an import or transfer in progress keeps the engine while the music stops', () async {
    await handler.play();
    await remove();
    expectStopped();
    for (final name in ['ImportService', 'ReceiveService']) {
      final kt = File('android/app/src/main/kotlin/com/codecore/player/$name.kt').readAsStringSync();
      expect(kt, contains('engine.take()'), reason: name);
      expect(kt, contains('engine.drop()'), reason: name);
    }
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
