import 'package:codecore/services/import/import_flags_store.dart';
import 'package:codecore/data/settings/key_value_store.dart';
import 'dart:async';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/import_repository.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/import/imported_playlist.dart';
import 'package:codecore/services/import/playlist_import_service.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'playlist_import_service_test.dart' show FakeYoutube, row, topic;
import 'package:codecore/data/repositories/track_write_repository.dart';

/// 181.7 step 1: what the import engine does today around restarts, user
/// actions, sync and failures (D-564). The Registro line (D-565) is pinned in
/// test/providers/activity_log_test.dart; here only its source of truth, the
/// per-import counters.
void main() {
  late AppDatabase db;
  late ImportRepository imports;
  late PlaylistRepository playlists;
  late TrackRepository tracks;
  late TrackWriteRepository trackWrites;
  late FakeYoutube yt;
  late StreamController<DownloadItem> settled;
  late List<(YtResult, String)> queued;
  late List<ImportEvent> events;
  late PlaylistImportService service;
  var cancelCalls = 0;

  PlaylistImportService build() {
    final s = PlaylistImportService(
      flags: ImportFlagsStore(SharedPreferencesStore.open),
      imports: imports,
      playlists: playlists,
      loadLibrary: tracks.liteEntries,
      youtube: yt,
      enqueue: (r, tag) => queued.add((r, tag)),
      cancelDownloads: (_) => cancelCalls++,
      settled: settled.stream,
      trackIdForPath: tracks.idForPath,
      pathForVideo: (_) async => null,
      applyTags: (_, _) async {},
      searchGap: Duration.zero,
      pollDelay: Duration.zero,
      networkBackoff: const [],
      rateLimitBackoff: const [],
    );
    s.events.listen(events.add);
    return s;
  }

  Future<void> idle() async {
    for (var i = 0; i < 200; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<int> cut(ImportStatus status, {String name = 'Mood'}) async {
    yt.songs['one'] = [topic('v1', 'One', 'Band', 200)];
    final id = await imports.create(
        playlistId: await playlists.create(name),
        sourceName: name,
        rows: [row(0, 'One', 'Band', 200)]);
    await imports.setStatus(id, status);
    return id;
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    imports = ImportRepository(db);
    playlists = PlaylistRepository(db);
    tracks = TrackRepository(db);
    trackWrites = TrackWriteRepository(db);
    yt = FakeYoutube();
    settled = StreamController<DownloadItem>.broadcast();
    queued = [];
    events = [];
    cancelCalls = 0;
    service = build();
  });
  tearDown(() async {
    service.dispose();
    await settled.close();
    await db.close();
  });

  test('recoverAfterRestart runs once: a block cut off later is not touched by a second call', () async {
    final first = await cut(ImportStatus.running);
    await service.recoverAfterRestart();
    await idle();
    expect(queued.map((q) => q.$2), [importTag(first, 0)]);

    final second = await cut(ImportStatus.running, name: 'Other');
    await service.recoverAfterRestart();
    await idle();
    expect((await imports.get(second))!.state, ImportStatus.running,
        reason: 'the second call returns at once: neither paused nor resumed');
    expect(queued, hasLength(1), reason: 'and the second block is not searched by it');
  });

  test('recovery leaves a paused import paused and puts queued rows back to pending', () async {
    final paused = await cut(ImportStatus.paused);
    final running = await cut(ImportStatus.running, name: 'Other');
    await imports.setItem(running, 0, status: ImportItemStatus.queued);
    await service.recoverAfterRestart();
    await idle();
    expect((await imports.get(paused))!.state, ImportStatus.paused);
    expect((await imports.item(paused, 0))!.state, ImportItemStatus.pending);
    expect(queued.single.$2, importTag(running, 0), reason: 'the cut block searched the row again');
  });

  test('pause stops the engine; resume goes on; pausing a paused import is a no-op', () async {
    yt.songs['one'] = [topic('v1', 'One', 'Band', 200)];
    final id = await imports.create(
        playlistId: await playlists.create('Mood'),
        sourceName: 'Mood',
        rows: [row(0, 'One', 'Band', 200)]);
    await imports.setStatus(id, ImportStatus.running);
    await service.pause(id);
    expect((await imports.get(id))!.state, ImportStatus.paused);
    await service.pause(id);
    expect((await imports.get(id))!.state, ImportStatus.paused);
    await service.resume(id);
    await idle();
    expect(queued.single.$2, importTag(id, 0));
    await service.resume(id);
    expect(queued, hasLength(1), reason: 'resuming a running import does nothing');
  });

  test('cancel marks the import cancelled, drops its queued downloads and keeps the rows', () async {
    final id = await cut(ImportStatus.running);
    await service.cancel(id);
    await idle();
    expect((await imports.get(id))!.state, ImportStatus.cancelled);
    expect(cancelCalls, 1);
    expect(queued, isEmpty);
    expect(await imports.item(id, 0), isNotNull);
    await service.resume(id);
    expect((await imports.get(id))!.state, ImportStatus.cancelled, reason: 'cancelled is final');
  });

  test('downloading one row of a cancelled import does not bring back the rows still waiting', () async {
    yt.songs['two'] = [topic('v2', 'Two', 'Band', 200)];
    final id = await imports.create(
        playlistId: await playlists.create('Mood'),
        sourceName: 'Mood',
        rows: [row(0, 'One', 'Band', 200), row(1, 'Two', 'Band', 200)]);
    await imports.setItem(id, 0, status: ImportItemStatus.review);
    await service.cancel(id);
    await service.download(id, 0, topic('v1', 'One', 'Band', 200));
    await service.recoverAfterRestart();
    await idle();
    expect(queued.map((q) => q.$2), contains(importTag(id, 0)));
    expect(queued.map((q) => q.$2), isNot(contains(importTag(id, 1))));
    expect((await imports.item(id, 1))!.state, ImportItemStatus.skipped);
  });

  test('skip marks one row skipped and clears its candidates, never searched afterwards', () async {
    yt.songs['one'] = [topic('v1', 'One', 'Band', 200)];
    final id = await imports.create(
        playlistId: await playlists.create('Mood'),
        sourceName: 'Mood',
        rows: [row(0, 'One', 'Band', 200), row(1, 'Two', 'Band', 200)]);
    await service.skip(id, 0);
    await imports.setStatus(id, ImportStatus.running);
    await service.resume(id);
    await service.retry(id);
    await idle();
    expect((await imports.item(id, 0))!.state, ImportItemStatus.skipped);
    expect(yt.queries.where((q) => q.contains('one')), isEmpty);
  });

  test('a failed download is marked failed, retry searches it again and queues it once more', () async {
    yt.songs['one'] = [topic('v1', 'One', 'Band', 200)];
    final id = await cut(ImportStatus.running);
    await service.resume(id);
    await service.retry(id);
    await idle();
    settled.add(DownloadItem(
        id: 1,
        result: queued.single.$1,
        status: DownloadStatus.failed,
        error: YtErrorKind.network,
        tag: importTag(id, 0)));
    await idle();
    expect((await imports.item(id, 0))!.state, ImportItemStatus.failed);
    await service.retry(id);
    await idle();
    expect(queued, hasLength(2));
    expect(queued.last.$2, importTag(id, 0));
  });

  test('sync with songs gone from the source marks them removed, leaves the library alone', () async {
    for (final t in ['A', 'B']) {
      await trackWrites.upsertBatch([
        TracksCompanion.insert(
            path: '/m/$t.mp3', title: t, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1)
      ]);
    }
    ImportRow song(int i, String t) =>
        ImportRow(index: i, title: t, artists: const ['Band'], durationMs: 200000, isrc: 'I-$t');
    // Own artists are 'Band': set them so the matcher links by ISRC/title.
    await db.customStatement("UPDATE tracks SET artist = 'Band', duration_ms = 200000");
    final first = await service.start(ImportedPlaylist(name: 'Mood', rows: [song(0, 'A'), song(1, 'B')]));
    await idle();
    final pid = (await imports.get(first))!.playlistId;
    final id = await service.sync(ImportedPlaylist(name: 'Mood', rows: [song(0, 'A')]), pid);
    await idle();
    expect((await playlists.watchTracks(pid).first).map((t) => t.title), ['A']);
    expect(await tracks.countAll(), 2);
    expect((await imports.get(id))!.state, ImportStatus.finished);
  });

  test('the progress counters behind the single Registro line (D-565) follow the saved rows', () async {
    yt.songs['one'] = [topic('v1', 'One', 'Band', 200)];
    final id = await cut(ImportStatus.running);
    await service.resume(id);
    expect((await imports.counts(id))[ImportItemStatus.queued], isNull, reason: 'nothing queued yet');
    await service.retry(id);
    await idle();
    expect((await imports.counts(id))[ImportItemStatus.queued], 1);
  });
}
