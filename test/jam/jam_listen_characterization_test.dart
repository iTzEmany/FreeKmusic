// Flipped by F-1556 (fase 251): what the phone plays in a Jam counts as a listen.
// The local player counts a play (`registerPlay`) after 30 s or half of a track, and since 251.4 the Jam
// does the same for what this phone plays: the count moves once, on the track the Jam played.
import 'dart:io';

import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart' show databaseProvider, trackRepositoryProvider;
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/library_providers.dart' show libraryQueriesProvider;
import 'package:codecore/providers/player_streams.dart' show audioHandlerProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/stream_providers.dart' show streamCacheProvider;
import 'package:codecore/providers/youtube_providers.dart' show downloadIndexProvider;
import 'package:codecore/services/audio/audio_backend.dart' show BackendState;
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/stream/stream_cache.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_backend.dart';
import '../support/temp_dir.dart';
import '../support/wait_until.dart';

class _Jam extends JamController {
  @override
  String get ownId => 'h';

  @override
  JamUiState build() {
    super.build();
    return const JamUiState();
  }
}

class _Hub extends ShareHubNotifier {
  @override
  ShareHubState build() => const ShareHubState();
}

void main() {
  late FakeBackend backend;
  late CodecoreAudioHandler handler;
  late AppDatabase db;
  late ProviderContainer c;
  late List<int> ids;
  final jamBackends = <FakeBackend>[];

  Future<int> plays(int id) async => (await (db.select(db.tracks)..where((t) => t.id.equals(id))).getSingle()).playCount;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    backend = FakeBackend();
    handler = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db),
        streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
    addTearDown(handler.dispose);
    ids = [
      for (var i = 0; i < 2; i++)
        await db.into(db.tracks).insert(TracksCompanion.insert(
              path: '/m/t$i.mp3', title: 'Song $i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1,
              addedAt: i, durationMs: const Value(190000))),
    ];
    jamBackends.clear();
    c = ProviderContainer(overrides: [
      settingsStoreProvider.overrideWithValue(store),
      databaseProvider.overrideWithValue(db),
      streamCacheProvider.overrideWithValue(StreamCache(tempDir('fkm_jam_listen_'))),
      shareHubProvider.overrideWith(_Hub.new),
      jamProvider.overrideWith(_Jam.new),
      libraryQueriesProvider.overrideWithValue(LibraryQueries(db)),
      trackRepositoryProvider.overrideWithValue(TrackRepository(db)),
      audioHandlerProvider.overrideWithValue(handler),
      downloadIndexProvider.overrideWith((ref) async => DownloadIndex(File('${tempDir('fkm_jam_index_').path}/idx.json'))),
      jamCacheDirProvider.overrideWith((ref) => tempDir()),
      jamBackendFactoryProvider.overrideWithValue(() {
        final b = FakeBackend();
        jamBackends.add(b);
        return b;
      }),
    ]);
    addTearDown(c.dispose);
    c.read(jamProvider);
  });

  testWidgets('control: 40 s on the local player count one play', (tester) async {
    await tester.runAsync(() async {
      await handler.playQueue([QueueId(ids[0])], 0);
      backend.stateC.add(BackendState.playing);
      await pumpEventQueue();
      backend.posC.add(const Duration(seconds: 40));
      await waitUntil(() async => await plays(ids[0]) == 1, reason: 'the play is counted');
    });
  });

  testWidgets('in a Jam: 40 s on the Jam output count one play', (tester) async {
    await tester.runAsync(() async {
      final jam = c.read(jamProvider.notifier);
      final item = JamItem(id: 1, ownerDeviceId: 'h', title: 'Song 1', ext: 'mp3', ref: '${ids[1]}', durationMs: 190000);
      await jam.debugBegin(
        JamRole.host,
        JamState(version: 2, hostDeviceId: 'h', outputDeviceId: 'h', items: [item], currentIndex: 0, playing: true),
      );
      await pumpEventQueue();
      final b = jamBackends.single; // the Jam has its own player
      await waitUntil(() => b.loaded.isNotEmpty, reason: 'the Jam loaded its track');
      await pumpEventQueue();
      b.stateC.add(BackendState.playing);
      for (var s = 0; s <= 40; s += 2) {
        b.posC.add(Duration(seconds: s));
      }
      await waitUntil(() async => await plays(ids[1]) == 1, reason: 'the Jam listen is counted');
      expect(await plays(ids[0]), 0);
      await jam.debugFinish();
    });
  });
}
