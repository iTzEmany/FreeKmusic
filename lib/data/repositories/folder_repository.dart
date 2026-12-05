import 'package:drift/drift.dart';

import '../db/app_database.dart';

class FolderRepository {
  FolderRepository(this._db);

  final AppDatabase _db;

  Future<Folder> add(String path) async {
    await _db.into(_db.folders).insert(
          FoldersCompanion.insert(
              path: path, addedAt: DateTime.now().millisecondsSinceEpoch),
          mode: InsertMode.insertOrIgnore,
        );
    return (_db.select(_db.folders)..where((f) => f.path.equals(path)))
        .getSingle();
  }

  /// «Rimuovi cartella» (D-882): the folder goes, its music rows are hidden (never deleted; plays,
  /// playlists and favourites stay) and come back when the folder is added and scanned again.
  Future<void> remove(int id) => _db.transaction(() async {
        await (_db.delete(_db.folders)..where((f) => f.id.equals(id))).go();
        await _db.customUpdate(
          'UPDATE tracks SET hidden_by_folder = 1, missing = 1, folder_id = NULL WHERE kind = 0 AND folder_id = ?',
          variables: [Variable<int>(id)],
          updates: {_db.tracks},
        );
      });

  Stream<List<Folder>> watchAll() => _db.select(_db.folders).watch();

  Future<List<Folder>> getAll() => _db.select(_db.folders).get();

  /// Root path of every folder, by folder id.
  Future<Map<int, String>> pathsById() async => {
        for (final f in await getAll()) f.id: f.path,
      };
}
