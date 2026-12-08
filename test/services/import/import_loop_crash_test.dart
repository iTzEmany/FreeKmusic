import 'package:codecore/services/import/import_flags_store.dart';
import 'package:codecore/data/settings/key_value_store.dart';
import 'dart:async';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/import_repository.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/import/import_crash.dart';
import 'package:codecore/services/import/playlist_import_service.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'playlist_import_service_test.dart' show FakeYoutube, row;

/// F-1103: a crash of the import loop must not leave imports «in corso» for ever.
void main() {
  test('a crashing loop pauses the running imports and emits «failing»', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final imports = ImportRepository(db);
    final playlists = PlaylistRepository(db);
    final settled = StreamController<DownloadItem>.broadcast();
    addTearDown(settled.close);
    final events = <ImportEvent>[];
    final service = PlaylistImportService(
      flags: ImportFlagsStore(SharedPreferencesStore.open),
      imports: imports,
      playlists: playlists,
      loadLibrary: () async => throw StateError('db gone'),
      youtube: FakeYoutube(),
      enqueue: (r, tag) {},
      cancelDownloads: (_) {},
      settled: settled.stream,
      trackIdForPath: TrackRepository(db).idForPath,
      pathForVideo: (_) async => null,
      applyTags: (_, _) async {},
      searchGap: Duration.zero,
      pollDelay: Duration.zero,
      networkBackoff: const [],
      rateLimitBackoff: const [],
    );
    addTearDown(service.dispose);
    service.events.listen(events.add);
    final id = await imports.create(
      playlistId: await playlists.create('Mood'),
      sourceName: 'Mood',
      rows: [row(0, 'One', 'Band', 200)],
    );
    await imports.setStatus(id, ImportStatus.paused);
    await service.resume(id); // wakes the loop, which crashes on the library load
    for (var i = 0; i < 200; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect((await imports.get(id))!.state, ImportStatus.paused);
    expect(events.map((e) => e.kind), contains(ImportEventKind.failing));
  });

  test('one import that cannot be paused does not leave the others running', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = _FailingFirst(db);
    PlaylistImport imp(int id) => PlaylistImport(
          id: id, playlistId: 1, sourceName: 'S', status: ImportStatus.running.index, createdAt: 0,
          sourceKind: 'exportify', folderPath: null, numberFiles: false, linkOnly: false, planFirst: false, fetchCovers: false,
        );
    final told = <int>[];
    await pauseAfterCrash(StateError('x'), StackTrace.empty, () async => [imp(1), imp(2), imp(3)], repo, told.add);
    expect(repo.paused, [2, 3]);
    expect(told, [2, 3]);
  });
}

class _FailingFirst extends ImportRepository {
  _FailingFirst(super.db);
  final paused = <int>[];

  @override
  Future<void> setStatus(int importId, ImportStatus status) async {
    if (importId == 1) throw StateError('db busy');
    paused.add(importId);
  }
}
