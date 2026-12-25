// What the host does with a track its output cannot play, and what a new Jam forgets.
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/library_providers.dart' show libraryQueriesProvider;
import 'package:codecore/providers/player_streams.dart' show audioHandlerProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/stream_providers.dart';
import 'package:codecore/providers/youtube_providers.dart' show downloadIndexProvider;
import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/stream/stream_cache.dart';
import 'package:codecore/services/jam/jam_host.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_backend.dart';
import '../support/temp_dir.dart';
import '../support/wait_until.dart';

class _Jam extends JamController {
  @override
  JamUiState build() {
    super.build();
    return const JamUiState();
  }

  void hideShuffle() => state = state.copyWith(unsupported: {JamCommandType.shuffle});
}

class _Hub extends ShareHubNotifier {
  _Hub(this.host);
  final JamHost host;

  @override
  ShareHubState build() => const ShareHubState();
  @override
  JamHost? get jamHost => host;
  @override
  String? get deviceId => 'h';
}

void main() {
  late JamHost host;
  late FakeBackend backend;
  late ProviderContainer c;
  late _Jam jam;
  late List<int> ids;
  late List<String> paths;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final handler = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db),
        streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
    addTearDown(handler.dispose);
    final dir = tempDir('fkm_jam_failed_');
    paths = [for (var i = 0; i < 3; i++) '${dir.path}/t$i.mp3'];
    ids = [
      for (var i = 0; i < 3; i++)
        await db.into(db.tracks).insert(TracksCompanion.insert(
            path: (File(paths[i])..writeAsStringSync('x')).path, title: 't$i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: i)),
    ];
    backend = FakeBackend();
    host = JamHost(deviceId: 'h', deviceName: 'PC')..open();
    addTearDown(host.dispose);
    c = ProviderContainer(overrides: [
      settingsStoreProvider.overrideWithValue(store),
      databaseProvider.overrideWithValue(db),
      streamCacheProvider.overrideWithValue(StreamCache(tempDir('fkm_jam_cache_'))),
      shareHubProvider.overrideWith(() => _Hub(host)),
      jamProvider.overrideWith(_Jam.new),
      libraryQueriesProvider.overrideWithValue(LibraryQueries(db)),
      trackRepositoryProvider.overrideWithValue(TrackRepository(db)),
      audioHandlerProvider.overrideWithValue(handler),
      downloadIndexProvider.overrideWith((ref) async => DownloadIndex(File('${dir.path}/idx.json'))),
      jamCacheDirProvider.overrideWith((ref) => tempDir()),
      jamBackendFactoryProvider.overrideWithValue(() => backend),
    ]);
    addTearDown(c.dispose);
    c.read(jamProvider);
    jam = c.read(jamProvider.notifier) as _Jam;
  });

  /// A host Jam on the tracks [order] (indexes of the files), [bad] ones unplayable.
  Future<List<int>> start(List<int> order, {Set<int> bad = const {}, JamRepeat rep = JamRepeat.off}) async {
    backend.failing.addAll([for (final i in bad) paths[i]]);
    for (final i in order) {
      host.apply(JamCommand.add(JamItem(id: 0, ownerDeviceId: 'h', title: 't$i', ext: 'mp3', ref: '${ids[i]}')));
    }
    host.apply(JamCommand.repeat(rep));
    await jam.debugBegin(JamRole.host, host.state!);
    host.changes.listen((_) {
      if (host.state case final s?) jam.debugState(s);
    });
    return [for (final i in host.state!.items) i.id];
  }

  Future<void> attempts(int n) async {
    await waitUntil(() => backend.loadClips.length >= n, reason: 'load $n');
    await pumpEventQueue();
  }

  Future<void> send(JamCommand cmd) async => jam.send(cmd);

  test('repeat one: a failed track is passed once', () async {
    final at = await start([0, 1, 2], bad: {0}, rep: JamRepeat.one);
    await send(const JamCommand.play());
    await waitUntil(() => host.state!.current!.id == at[1] && backend.loaded.contains(paths[1]), reason: 'jumped on');
    await pumpEventQueue();
    expect((host.state!.currentIndex, host.state!.playing), (1, true));
  });

  test('repeat one: the failed last track pauses', () async {
    final at = await start([0, 1], bad: {1}, rep: JamRepeat.one);
    await send(JamCommand.jump(at[1]));
    await waitUntil(() => !host.state!.playing, reason: 'paused');
    expect(host.state!.current!.id, at[1]);
  });

  test('repeat one: a paused Jam stays paused on the failed track', () async {
    final at = await start([0, 1, 2], bad: {1}, rep: JamRepeat.one);
    await attempts(1);
    await send(const JamCommand.next());
    host.apply(const JamCommand.pause());
    jam.debugState(host.state!);
    final before = backend.loadClips.length;
    await attempts(before);
    await pumpEventQueue(times: 100);
    expect((host.state!.current!.id, host.state!.playing), (at[1], false));
  });

  test('repeat all: one bad track never pauses the Jam, lap after lap', () async {
    final at = await start([0, 1], bad: {1}, rep: JamRepeat.all);
    await send(const JamCommand.play());
    for (var lap = 1; lap <= 5; lap++) {
      await waitUntil(() => backend.loaded.length >= lap, reason: 'lap $lap: the good track again');
      await pumpEventQueue();
      expect((host.state!.current!.id, host.state!.playing), (at[0], true), reason: 'lap $lap');
      // The end of a track this long into it.
      host.apply(const JamCommand.seek(20000));
      await pumpEventQueue();
      backend.stateC.add(BackendState.completed);
    }
  });

  test('repeat all: everything unplayable still stops', () async {
    await start([0, 1], bad: {0, 1}, rep: JamRepeat.all);
    await send(const JamCommand.play());
    await waitUntil(() => !host.state!.playing, reason: 'gave up');
    await pumpEventQueue(times: 100);
    expect(host.state!.playing, isFalse);
  });

  test('the sleep timer fade is this phone\'s own gain, given back at the end of it', () async {
    await start([0]);
    await attempts(1);
    await send(const JamCommand.play());
    await waitUntil(() => backend.playing, reason: 'playing');
    await jam.setFade(0.5);
    expect(backend.volumes.last, 0.5);
    jam.endFade();
    await pumpEventQueue();
    expect(backend.volumes.last, 1.0);
  });

  test('a new Jam shows the buttons an old host had hidden', () async {
    await start([0]);
    jam.hideShuffle();
    await jam.debugFinish();
    jam.reset();
    host = host..open();
    await jam.debugBegin(JamRole.host, host.state!);
    expect(c.read(jamProvider).unsupported, isEmpty);
  });

  test('after three failures in a row the Jam pauses on the fourth', () async {
    await start([0, 1, 2, 0, 1, 2]);
    await attempts(1);
    await send(const JamCommand.play());
    for (var i = 0; i < 4; i++) {
      expect((host.state!.currentIndex, host.state!.playing), (i, true));
      jam.itemFailed(host.state!.current!.id);
      await pumpEventQueue();
    }
    expect((host.state!.currentIndex, host.state!.playing), (3, false));
  });

  test('a fade ending in a pause keeps the gain until this phone is silent', () async {
    await start([0]);
    await attempts(1);
    await send(const JamCommand.play());
    await waitUntil(() => backend.playing, reason: 'playing');
    await jam.setFade(0.5);
    host.apply(const JamCommand.pause());
    jam.debugState(host.state!); // the player has not paused yet
    jam.endFade();
    expect((backend.playing, backend.volumes.last), (true, 0.5));
    await waitUntil(() => !backend.playing && backend.volumes.last == 1.0, reason: 'full volume once silent');
  });

}
