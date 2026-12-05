import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_kinds.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

TracksCompanion _row({int? kind, String albumKey = 'x'}) => TracksCompanion.insert(
  path: '/dl/a.mp3',
  title: 'a',
  albumKey: albumKey,
  format: 'mp3',
  sizeBytes: 1,
  mtimeMs: 1,
  addedAt: 1,
  kind: kind == null ? const Value.absent() : Value(kind),
);

void main() {
  test('a scan of an «Apri con» row makes it a library track, without a second row', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = TrackRepository(db);
    await repo.upsertBatch([_row(kind: kEpisodeKind, albumKey: 'external|/dl')]);
    await repo.upsertBatch([_row()]);
    expect((await db.select(db.tracks).get()).single.kind, kMusicKind);
  });

  test('a scan leaves a real episode row as it is', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = TrackRepository(db);
    await repo.upsertBatch([_row(kind: kEpisodeKind, albumKey: 'podcast|1')]);
    await repo.upsertBatch([_row()]);
    expect((await db.select(db.tracks).get()).single.kind, kEpisodeKind);
  });
}
