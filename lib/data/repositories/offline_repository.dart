import 'package:drift/drift.dart';

import '../../core/clock.dart';
import '../db/app_database.dart';

/// Rows of `offline_files` (v27): the streamed tracks whose file sits in the Offline area.
class OfflineRepository {
  OfflineRepository(this._db);

  final AppDatabase _db;

  Future<List<OfflineFile>> all() => _db.select(_db.offlineFiles).get();

  Future<OfflineFile?> byKey(String key) =>
      (_db.select(_db.offlineFiles)..where((t) => t.streamKey.equals(key))).getSingleOrNull();

  Future<void> upsert(String key, {required String fileName, required int bytes, required int source}) =>
      _db.into(_db.offlineFiles).insertOnConflictUpdate(OfflineFilesCompanion.insert(
            streamKey: key,
            fileName: fileName,
            bytes: bytes,
            source: source,
            addedAt: nowMs(),
          ));

  Future<void> delete(String key) => (_db.delete(_db.offlineFiles)..where((t) => t.streamKey.equals(key))).go();

  Future<void> deleteAll() => _db.delete(_db.offlineFiles).go();

  Future<int> totalBytes() async {
    final sum = _db.offlineFiles.bytes.sum();
    return (await (_db.selectOnly(_db.offlineFiles)..addColumns([sum])).map((r) => r.read(sum)).getSingle()) ?? 0;
  }
}
