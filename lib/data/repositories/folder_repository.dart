import 'package:drift/drift.dart';

import '../db/app_database.dart';

class FolderRepository {
  FolderRepository(this._db);

  final AppDatabase _db;

  /// A row hidden by «Rimuovi cartella» under [path] is back in the library at once (D-882); it stays
  /// missing until the scan finds its file, so a file deleted meanwhile shows in «non trovati».
  Future<Folder> add(String path) => _db.transaction(() async {
        await _db.into(_db.folders).insert(
              FoldersCompanion.insert(
                  path: path, addedAt: DateTime.now().millisecondsSinceEpoch),
              mode: InsertMode.insertOrIgnore,
            );
        await _db.adoptOrHideOrphanTracks(hide: false);
        return (_db.select(_db.folders)..where((f) => f.path.equals(path)))
            .getSingle();
      });

  /// «Rimuovi cartella» (D-882): the folder goes; each of its music rows goes to the longest registered folder
  /// still holding it (nested folders), the others are hidden (never deleted; plays, playlists and favourites
  /// stay) and come back when the folder is added again.
  Future<void> remove(int id) => _db.transaction(() async {
        await (_db.delete(_db.folders)..where((f) => f.id.equals(id))).go();
        await _db.adoptOrHideOrphanTracks(removedFolderId: id);
      });

  Stream<List<Folder>> watchAll() => _db.select(_db.folders).watch();

  Future<List<Folder>> getAll() => _db.select(_db.folders).get();

  /// Root path of every folder, by folder id.
  Future<Map<int, String>> pathsById() async => {
        for (final f in await getAll()) f.id: f.path,
      };
}
