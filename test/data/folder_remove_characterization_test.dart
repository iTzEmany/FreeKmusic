import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/folder_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

// Characterization (phase 181.5, F-304): «Rimuovi cartella» deletes only the `folders` row.
void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('removing a folder leaves its tracks with an orphan folder_id, still in the library', () async {
    // CHAR-DEFECT F-304: flips on purpose in phase 188
    final repo = FolderRepository(db);
    final keep = await repo.add('/music/keep');
    final gone = await repo.add('/music/gone');
    for (final (folder, name) in [(keep, 'k1'), (gone, 'g1'), (gone, 'g2')]) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '${folder.path}/$name.mp3', title: name, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
        folderId: Value(folder.id),
      ));
    }

    await repo.remove(gone.id);

    expect((await repo.getAll()).map((f) => f.path), ['/music/keep']);
    final rows = await db.select(db.tracks).get();
    expect(rows.length, 3, reason: 'no track row is deleted or hidden');
    expect({for (final t in rows) t.title: t.folderId}, {'k1': keep.id, 'g1': gone.id, 'g2': gone.id});
    final orphans = await db.customSelect('SELECT t.id FROM tracks t LEFT JOIN folders f ON f.id = t.folder_id WHERE t.folder_id IS NOT NULL AND f.id IS NULL').get();
    expect(orphans.length, 2);
    expect(await TrackRepository(db).watchCount().first, 3, reason: 'the library still counts the removed folder\'s tracks');
  });
}
