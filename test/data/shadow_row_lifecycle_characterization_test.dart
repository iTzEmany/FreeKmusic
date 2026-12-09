import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/db/tables.dart' show TombstoneKind;
import 'package:codecore/data/repositories/folder_repository.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/sync_tombstone_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

/// 181.7 step 4: the life of a shadow row (kind 2) as one story: create it,
/// merge a download into it, «Libera spazio», restore, then re-key it when the
/// video vanishes. Unit cases per method are in track_repository_test.dart.
YtResult yt(String id, {String title = 'Song'}) =>
    YtResult(id: id, title: title, channel: 'Chan', duration: null, artists: const ['Art'], album: 'Alb');

void main() {
  late AppDatabase db;
  late TrackRepository repo;
  late StreamRowRepository streamRows;
  late TrackWriteRepository trackWrites;
  late PlaylistRepository playlists;
  late Directory tmp;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackRepository(db);
    streamRows = StreamRowRepository(db);
    trackWrites = TrackWriteRepository(db);
    playlists = PlaylistRepository(db);
    tmp = Directory.systemTemp.createTempSync('shadow');
  });
  tearDown(() async {
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  Future<int> fileRow(String path, {int? folderId}) async {
    await trackWrites.upsertBatch([
      TracksCompanion.insert(
          path: path, title: 'Song', albumKey: 'k', format: 'mp3', sizeBytes: 9, mtimeMs: 1, addedAt: 1, folderId: Value(folderId))
    ]);
    return (await repo.idForPath(path))!;
  }

  test('create: one row per key, kind 2, not saved, no file fields, its own album key', () async {
    final id = await streamRows.ensureStreamRow(yt('aaaaaaaaaaa'));
    expect(await streamRows.ensureStreamRow(yt('aaaaaaaaaaa')), id, reason: 'the same key never makes a second row');
    final t = (await repo.getById(id))!;
    expect((t.kind, t.saved, t.path, t.sizeBytes, t.format), (2, false, 'stream:youtube:aaaaaaaaaaa', 0, ''));
    expect(t.albumKey, 'stream|youtube:aaaaaaaaaaa');
    final cached = File('${tmp.path}/c.m4a')..writeAsBytesSync([1, 2, 3]);
    expect(await streamRows.upsertStreamRow('youtube:aaaaaaaaaaa', yt('aaaaaaaaaaa'), cached), id);
    final f = (await repo.getById(id))!;
    expect((f.sizeBytes, f.format), (3, 'm4a'), reason: 'the cache fills the file fields of the same row');
  });

  test('a download arrives: mergeStreamRow moves plays to the file row and deletes the shadow row', () async {
    final shadow = await streamRows.ensureStreamRow(yt('aaaaaaaaaaa'));
    await db.into(db.plays).insert(PlaysCompanion.insert(trackId: shadow, playedAt: 5));
    final file = await fileRow('/m/a.mp3');
    expect(await streamRows.mergeStreamRow('youtube:aaaaaaaaaaa', file), shadow);
    expect(await repo.getById(shadow), isNull);
    expect((await db.select(db.plays).get()).single.trackId, file);
    expect(await streamRows.mergeStreamRow('youtube:aaaaaaaaaaa', file), isNull, reason: 'nothing left to merge');
  });

  test('«Libera spazio» then restore: id, playlist place and plays stay both ways; the saved tombstone is not put back', () async {
    final folder = await FolderRepository(db).add('/m');
    final id = await fileRow('/m/a.mp3', folderId: folder.id);
    await db.into(db.plays).insert(PlaysCompanion.insert(trackId: id, playedAt: 5));
    final pl = await playlists.create('Mix');
    await playlists.addTracks(pl, [id]);

    final before = (await streamRows.demoteToStream(id, 'youtube:aaaaaaaaaaa'))!;
    var t = (await repo.getById(id))!;
    expect((t.kind, t.saved, t.path, t.folderId, t.sizeBytes), (2, true, 'stream:youtube:aaaaaaaaaaa', null, 0));

    await streamRows.restoreRow(before);
    t = (await repo.getById(id))!;
    expect((t.kind, t.saved, t.path, t.folderId, t.sizeBytes), (0, false, '/m/a.mp3', folder.id, 9));
    expect((await playlists.watchTracks(pl).first).map((x) => x.id), [id]);
    expect(await db.select(db.plays).get(), hasLength(1));
  });

  test('re-key after «Libera spazio»: the same row moves to the new key, the old saved key leaves a tombstone, the new one is cleared', () async {
    final id = await fileRow('/m/a.mp3');
    await streamRows.demoteToStream(id, 'youtube:aaaaaaaaaaa');
    final pl = await playlists.create('Mix');
    expect(await playlists.addTracks(pl, [id]), 0, reason: 'addTracks refuses a shadow row; addStreamTracks takes it');
    expect(await playlists.addStreamTracks(pl, [id]), 1);
    final tomb = SyncTombstoneRepository(db);
    await tomb.record(TombstoneKind.savedStream, 'youtube:bbbbbbbbbbb');

    expect(await streamRows.rekeyStream(id, 'youtube:bbbbbbbbbbb'), isTrue);
    final t = (await repo.getById(id))!;
    expect((t.path, t.kind, t.saved), ('stream:youtube:bbbbbbbbbbb', 2, true));
    expect(t.albumKey, 'stream|youtube:bbbbbbbbbbb', reason: 'the row\'s own album key follows the key');
    expect((await playlists.watchTracks(pl).first).map((x) => x.id), [id]);
    expect(await tomb.deletedAt(TombstoneKind.savedStream, 'youtube:aaaaaaaaaaa'), isNotNull);
    expect(await tomb.deletedAt(TombstoneKind.savedStream, 'youtube:bbbbbbbbbbb'), isNull);
  });

  test('re-key onto a key that already has a shadow row merges that one into the moving row', () async {
    final a = await streamRows.ensureStreamRow(yt('aaaaaaaaaaa'));
    final b = await streamRows.ensureStreamRow(yt('bbbbbbbbbbb'));
    await db.into(db.plays).insert(PlaysCompanion.insert(trackId: b, playedAt: 5));
    final merged = <(int, int)>[];
    expect(await streamRows.rekeyStream(a, 'youtube:bbbbbbbbbbb', onMerged: (g, k) => merged.add((g, k))), isTrue);
    expect(merged, [(b, a)]);
    expect(await repo.getById(b), isNull);
    expect((await db.select(db.plays).get()).single.trackId, a);
  });

  test('re-key refuses a file row, the same key, and a key held by an episode', () async {
    final file = await fileRow('/m/a.mp3');
    expect(await streamRows.rekeyStream(file, 'youtube:bbbbbbbbbbb'), isFalse);
    final a = await streamRows.ensureStreamRow(yt('aaaaaaaaaaa'));
    expect(await streamRows.rekeyStream(a, 'youtube:aaaaaaaaaaa'), isFalse);
    await db.into(db.tracks).insert(TracksCompanion.insert(
        path: 'stream:youtube:ccccccccccc', title: 'Ep', albumKey: 'p', format: '', sizeBytes: 0, mtimeMs: 0, addedAt: 1, kind: const Value(1)));
    expect(await streamRows.rekeyStream(a, 'youtube:ccccccccccc'), isFalse);
  });

  test('«Libera spazio» on a row whose key was streamed before merges the old shadow row and reports it', () async {
    final shadow = await streamRows.ensureStreamRow(yt('aaaaaaaaaaa'));
    final id = await fileRow('/m/a.mp3');
    final merged = <(int, int)>[];
    await streamRows.demoteToStream(id, 'youtube:aaaaaaaaaaa', onMerged: (g, k) => merged.add((g, k)));
    expect(merged, [(shadow, id)]);
    expect((await db.select(db.tracks).get()).where((t) => t.kind == 2), hasLength(1));
  });
}
