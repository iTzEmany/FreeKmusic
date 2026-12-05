import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/folder_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

// F-304 (flipped in phase 188.3): «Rimuovi cartella» hides the folder's tracks; see folder_remove_test.dart.
void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('removing a folder hides its tracks: no orphan folder_id, none deleted, out of the library count', () async {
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
    expect(rows.length, 3, reason: 'no track row is deleted');
    expect({for (final t in rows) t.title: (t.folderId, t.hiddenByFolder)}, {'k1': (keep.id, false), 'g1': (null, true), 'g2': (null, true)});
    final orphans = await db.customSelect('SELECT t.id FROM tracks t LEFT JOIN folders f ON f.id = t.folder_id WHERE t.folder_id IS NOT NULL AND f.id IS NULL').get();
    expect(orphans, isEmpty);
    expect(await TrackRepository(db).watchCount().first, 1, reason: 'the removed folder\'s tracks leave the library');
  });
}
