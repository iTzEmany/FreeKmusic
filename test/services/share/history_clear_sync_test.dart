// Flipped by F-1687 (fase 268): «Svuota cronologia» marks its date, so the next sync does not bring them back.
import 'dart:convert';

import 'package:codecore/core/clock.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/data/repositories/playlist_sync_repository.dart';
import 'package:codecore/data/sync/collection_sync.dart';
import 'package:codecore/data/sync/tables_sync.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/temp_dir.dart';

/// A device with one track, the same one on both under another root.
class _Dev {
  _Dev(this.root) : db = track(AppDatabase(NativeDatabase.memory()));

  final String root;
  final AppDatabase db;
  late final sync = PlaylistSyncRepository(db);
  late final history = PlayHistoryRepository(db);

  Future<int> seed() async {
    final folder = await db.into(db.folders).insert(FoldersCompanion.insert(path: root, addedAt: 1));
    return db.into(db.tracks).insert(TracksCompanion.insert(
        path: '$root/a.mp3', title: 'a', artist: const Value('Art'), albumKey: 'k', format: 'mp3', sizeBytes: 1,
        mtimeMs: 1, addedAt: 1, durationMs: const Value(180000), folderId: Value(folder)));
  }

  Future<List<int>> listens() async => [for (final p in await db.select(db.plays).get()) p.playedAt]..sort();

  /// One sync from [other], everything confirmed, with the listens through JSON as the routes send them.
  Future<void> pull(_Dev other) async {
    final sent = [
      for (final x in await other.sync.plays()) ?PlayEntry.tryParse(jsonDecode(jsonEncode(x.toJson()))),
    ];
    final plan = await sync.plan(await sync.export(), SyncSide(tables: TablesBundle(plays: sent)),
        resolver: await sync.resolver(), settings: const {}, mine: true, history: true);
    await sync.apply(plan, applyCollections: true, resolver: await sync.resolver());
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('listens cleared on A stay cleared after syncing with B, which keeps them', () async {
    nowMsOverride = () => 1000000;
    addTearDown(() => nowMsOverride = null);
    final a = _Dev('/a'), b = _Dev('/b');
    final id = await a.seed();
    await b.seed();
    await a.history.start(id, 1000);
    await a.history.start(id, 2000);
    await b.pull(a);
    expect(await b.listens(), [1000, 2000]);

    await a.history.clear();
    expect(await a.listens(), isEmpty);
    await a.pull(b);
    expect(await a.listens(), isEmpty);
    await b.pull(a);
    expect(await b.listens(), [1000, 2000]);
  });
}
